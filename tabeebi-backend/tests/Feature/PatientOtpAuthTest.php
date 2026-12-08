<?php

namespace Tests\Feature;

use App\Models\Patient;
use App\Models\PhoneOtp;
use App\Services\WhatsAppOtpService;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\Facades\Schema;
use RuntimeException;
use Tests\TestCase;

class PatientOtpAuthTest extends TestCase
{
    private array $sentOtps = [];

    protected function setUp(): void
    {
        parent::setUp();

        Schema::create('phone_otps', function (Blueprint $table) {
            $table->string('phone')->primary();
            $table->string('otp');
            $table->dateTime('expires_at');
            $table->dateTime('created_at');
        });

        Schema::create('patients', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->string('phone')->unique();
            $table->string('name');
            $table->string('first_name')->nullable();
            $table->string('last_name')->nullable();
            $table->unsignedSmallInteger('age')->nullable();
            $table->integer('avatar_hue')->default(175);
            $table->boolean('is_registered')->default(false);
            $table->string('patient_code')->nullable();
            $table->timestamps();
        });

        Schema::create('personal_access_tokens', function (Blueprint $table) {
            $table->id();
            $table->morphs('tokenable');
            $table->string('name');
            $table->string('token', 64)->unique();
            $table->text('abilities')->nullable();
            $table->dateTime('last_used_at')->nullable();
            $table->dateTime('expires_at')->nullable();
            $table->timestamps();
        });

        $this->sentOtps = [];
        $sent =& $this->sentOtps;
        $this->app->instance(WhatsAppOtpService::class, new class($sent) extends WhatsAppOtpService {
            public function __construct(private array &$sent) {}

            public function sendOtp(string $normalizedPhone, string $code, string $label = 'Tabeebi+'): void
            {
                $this->sent[] = ['phone' => $normalizedPhone, 'code' => $code, 'label' => $label];
            }
        });
    }

    public function test_unregistered_phone_cannot_request_login_otp(): void
    {
        $this->postJson('/api/auth/login', ['phone' => '0750 123 4567'])
            ->assertStatus(404);

        $this->postJson('/api/auth/send-otp', [
            'phone' => '07501234567',
            'purpose' => 'login',
        ])->assertStatus(404);

        $this->assertCount(0, $this->sentOtps);
        $this->assertDatabaseMissing('phone_otps', ['phone' => '9647501234567']);
    }

    public function test_full_real_otp_registration_and_login_flow(): void
    {
        $phone = '0750 111 2233';
        $normalized = '9647501112233';

        // 1. Register sends real WhatsApp OTP without leaking test_otp or creating an unverified patient
        $regRes = $this->postJson('/api/auth/register', ['phone' => $phone])
            ->assertOk()
            ->assertJsonMissingPath('test_otp');

        $this->assertCount(1, $this->sentOtps);
        $realCode = $this->sentOtps[0]['code'];
        $this->assertMatchesRegularExpression('/^\d{4}$/', $realCode);
        $this->assertDatabaseMissing('patients', ['phone' => $normalized]);

        // 2. Wrong OTP fails and does not create patient
        $wrongCode = $realCode === '9999' ? '1111' : '9999';
        $this->postJson('/api/auth/verify-otp', [
            'phone' => $phone,
            'code' => $wrongCode,
        ])->assertStatus(400);
        $this->assertDatabaseMissing('patients', ['phone' => $normalized]);

        // 3. Correct OTP verifies, creates registered patient, returns token + needs_profile: true, deletes OTP
        $verifyRes = $this->postJson('/api/auth/verify-otp', [
            'phone' => $phone,
            'code' => $realCode,
        ])->assertOk()
            ->assertJsonPath('needs_profile', true)
            ->assertJsonStructure(['patient' => ['id', 'phone', 'name'], 'token']);

        $token = $verifyRes->json('token');

        // 3b. Complete profile (first_name, last_name, age)
        $this->withToken($token)->putJson('/api/patient/profile', [
            'first_name' => 'Efekan',
            'last_name' => 'Celik',
            'age' => 21,
        ])->assertOk()
            ->assertJsonPath('patient.first_name', 'Efekan')
            ->assertJsonPath('patient.last_name', 'Celik')
            ->assertJsonPath('patient.name', 'Efekan Celik')
            ->assertJsonPath('patient.age', 21);

        $this->assertDatabaseHas('patients', [
            'phone' => $normalized,
            'first_name' => 'Efekan',
            'last_name' => 'Celik',
            'name' => 'Efekan Celik',
            'age' => 21,
            'is_registered' => 1,
        ]);
        $this->assertDatabaseMissing('phone_otps', ['phone' => $normalized]);

        // 4. Replaying the same OTP fails
        $this->postJson('/api/auth/verify-otp', [
            'phone' => $phone,
            'code' => $realCode,
        ])->assertStatus(400);

        // 5. Already-registered phone cannot re-register (409, no Twilio call)
        $this->postJson('/api/auth/register', ['phone' => $phone])
            ->assertStatus(409);
        $this->assertCount(1, $this->sentOtps);

        // 6. Registered phone can log in with fresh OTP (after throttle window)
        $this->travel(65)->seconds();
        $this->postJson('/api/auth/login', ['phone' => $phone])
            ->assertOk()
            ->assertJsonMissingPath('test_otp');
        $this->assertCount(2, $this->sentOtps);

        $loginCode = $this->sentOtps[1]['code'];
        $this->postJson('/api/auth/verify-otp', [
            'phone' => $phone,
            'code' => $loginCode,
            'purpose' => 'login',
        ])->assertOk()
            ->assertJsonPath('needs_profile', false)
            ->assertJsonStructure(['patient', 'token']);
    }

    public function test_expired_otp_is_rejected_and_cleaned_up(): void
    {
        $normalized = '9647502223344';
        PhoneOtp::create([
            'phone' => $normalized,
            'otp' => '4821',
            'expires_at' => now()->subMinute(),
            'created_at' => now()->subMinutes(11),
        ]);

        $this->postJson('/api/auth/verify-otp', [
            'phone' => $normalized,
            'code' => '4821',
        ])->assertStatus(400);

        $this->assertDatabaseMissing('phone_otps', ['phone' => $normalized]);
        $this->assertDatabaseMissing('patients', ['phone' => $normalized]);
    }

    public function test_twilio_failure_returns_502_and_does_not_store_otp(): void
    {
        $this->app->instance(WhatsAppOtpService::class, new class extends WhatsAppOtpService {
            public function sendOtp(string $normalizedPhone, string $code, string $label = 'Tabeebi+'): void
            {
                throw new RuntimeException('WhatsApp code could not be sent. Please try again.', 502);
            }
        });

        $this->postJson('/api/auth/register', ['phone' => '7509998877'])
            ->assertStatus(502);

        $this->assertDatabaseMissing('phone_otps', ['phone' => '9647509998877']);
    }
}
