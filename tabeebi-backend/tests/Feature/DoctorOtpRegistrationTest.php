<?php

namespace Tests\Feature;

use App\Models\Doctor;
use App\Models\DoctorRegistration;
use App\Models\PhoneOtp;
use App\Services\DoctorWhatsAppService;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
use Tests\TestCase;

class DoctorOtpRegistrationTest extends TestCase
{
    protected function setUp(): void
    {
        parent::setUp();

        Schema::create('phone_otps', function (Blueprint $table) {
            $table->string('phone')->primary();
            $table->string('otp');
            $table->dateTime('expires_at');
            $table->dateTime('created_at');
        });
        Schema::create('doctors', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->string('name');
            $table->string('specialty');
            $table->string('initials')->nullable();
            $table->integer('hue')->default(180);
            $table->string('price')->default('0');
            $table->string('loc')->nullable();
            $table->string('exp')->nullable();
            $table->boolean('today')->default(false);
            $table->boolean('is_active')->default(true);
            $table->uuid('registration_id')->nullable();
            $table->string('location_address')->nullable();
            $table->double('location_lat')->nullable();
            $table->double('location_lng')->nullable();
            $table->json('schedule')->nullable();
            $table->timestamps();
        });
        Schema::create('doctor_schedules', function (Blueprint $table) {
            $table->uuid('doctor_registration_id')->primary();
            $table->json('schedule')->nullable();
            $table->dateTime('updated_at')->nullable();
        });
        Schema::create('doctor_registrations', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->string('phone')->unique();
            $table->string('name');
            $table->string('surname');
            $table->string('specialty');
            $table->string('status');
            $table->uuid('doctors_id')->nullable();
            $table->string('clinic_name')->nullable();
            $table->date('birth_date')->nullable();
            $table->string('location_address')->nullable();
            $table->double('location_lat')->nullable();
            $table->double('location_lng')->nullable();
            $table->dateTime('created_at')->nullable();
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
    }

    public function test_registration_requires_a_verified_phone(): void
    {
        $phone = '9647501234567';
        PhoneOtp::create([
            'phone' => $phone,
            'otp' => '5831',
            'expires_at' => now()->addMinutes(10),
            'created_at' => now(),
        ]);

        $this->postJson('/api/doctor-panel/auth/verify-otp', [
            'phone' => $phone,
            'code' => '1234',
        ])->assertStatus(400);

        $verification = $this->postJson('/api/doctor-panel/auth/verify-otp', [
            'phone' => $phone,
            'code' => '5831',
        ])->assertOk()->assertJsonPath('valid', true);

        $this->postJson('/api/doctor-panel/auth/verify-otp', [
            'phone' => $phone,
            'code' => '5831',
        ])->assertStatus(400);

        $registration = [
            'phone' => $phone,
            'name' => 'Test',
            'surname' => 'Doctor',
            'specialty' => 'Dental',
        ];

        $this->postJson('/api/doctor-panel/auth/register', $registration)->assertStatus(422);

        $this->postJson('/api/doctor-panel/auth/register', [
            ...$registration,
            'phone' => '9647509999999',
            'registration_token' => $verification->json('registration_token'),
        ])->assertStatus(403);

        $this->postJson('/api/doctor-panel/auth/register', [
            ...$registration,
            'registration_token' => $verification->json('registration_token'),
        ])->assertCreated()->assertJsonStructure(['id', 'token']);

        $this->assertDatabaseHas('doctor_registrations', ['phone' => $phone]);
    }

    public function test_login_otp_rejects_unregistered_and_orphaned_doctors(): void
    {
        $unregisteredPhone = '905378569440';

        // 1. Hiç kaydı olmayan numara: hem /check hem /send-otp (login) 404 dönmeli, OTP oluşmamalı
        $this->getJson('/api/doctor-panel/auth/check?phone=' . $unregisteredPhone)
            ->assertStatus(404);

        $this->postJson('/api/doctor-panel/auth/send-otp', [
            'phone' => $unregisteredPhone,
            'purpose' => 'login',
        ])->assertStatus(404);

        $this->assertDatabaseMissing('phone_otps', ['phone' => $unregisteredPhone]);

        // 2. Onaylı görünse de doctors tablosundan silinmiş doktor: yine 404 dönmeli
        $orphanedPhone = '905378569441';
        $reg = DoctorRegistration::create([
            'phone' => $orphanedPhone,
            'name' => 'Deleted',
            'surname' => 'Doctor',
            'specialty' => 'Dental',
            'status' => 'pending',
        ]);
        DoctorRegistration::where('id', $reg->id)->update([
            'status' => 'approved',
            'doctors_id' => '00000000-0000-0000-0000-000000000001',
        ]);

        $this->getJson('/api/doctor-panel/auth/check?phone=' . $orphanedPhone)
            ->assertStatus(404);

        $this->postJson('/api/doctor-panel/auth/send-otp', [
            'phone' => $orphanedPhone,
            'purpose' => 'login',
        ])->assertStatus(404);

        // 3. DB'den manuel approved yapılmış (doctors_id null) doktor: profili otomatik oluşturup 200 dönmeli
        $manualApprovedPhone = '905378569443';
        $manualReg = DoctorRegistration::create([
            'phone' => $manualApprovedPhone,
            'name' => 'Manual',
            'surname' => 'Approved',
            'specialty' => 'Dental',
            'status' => 'pending',
        ]);
        DoctorRegistration::where('id', $manualReg->id)->update([
            'status' => 'approved',
            'doctors_id' => null,
        ]);

        $this->getJson('/api/doctor-panel/auth/check?phone=' . $manualApprovedPhone)
            ->assertOk()
            ->assertJsonPath('status', 'approved');

        $manualReg->refresh();
        $this->assertNotNull($manualReg->doctors_id);
        $this->assertDatabaseHas('doctors', ['id' => $manualReg->doctors_id]);

        // 4. Kayıtlı doktor /send-otp (register) çağırırsa 409 dönmeli
        $activePhone = '905378569442';
        DoctorRegistration::create([
            'phone' => $activePhone,
            'name' => 'Active',
            'surname' => 'Doctor',
            'specialty' => 'Dental',
            'status' => 'pending',
        ]);

        $this->postJson('/api/doctor-panel/auth/send-otp', [
            'phone' => $activePhone,
            'purpose' => 'register',
        ])->assertStatus(409);
    }

    public function test_approval_sends_whatsapp_notification_once(): void
    {
        $sent = [];
        $this->app->instance(DoctorWhatsAppService::class, new class($sent) extends DoctorWhatsAppService {
            public function __construct(private array &$sent) {}

            public function sendRegistrationNotification(string $phone, string $name, string $type): bool
            {
                $this->sent[] = ['phone' => $phone, 'name' => $name, 'type' => $type];
                return true;
            }
        });

        // 1. DB'de manuel approved yapılan doktor için sync-approved komutu 1 kez mesaj göndermeli
        $reg = DoctorRegistration::create([
            'phone' => '905378569450',
            'name' => 'Efekan',
            'surname' => 'Celik',
            'specialty' => 'Genel Diş Hekimliği',
            'status' => 'pending',
        ]);
        DoctorRegistration::where('id', $reg->id)->update(['status' => 'approved', 'doctors_id' => null]);

        $this->artisan('doctors:sync-approved')->assertSuccessful();
        $this->artisan('doctors:sync-approved')->assertSuccessful(); // 2. kez çalıştırınca tekrar mesaj atmamalı

        $reg->refresh();
        $this->assertNotNull($reg->doctors_id);
        $this->assertCount(1, $sent);
        $this->assertSame('905378569450', $sent[0]['phone']);
        $this->assertSame('approved', $sent[0]['type']);

        // 2. doctors:approve {phone} komutu ile onaylama da 1 kez mesaj göndermeli
        $reg2 = DoctorRegistration::create([
            'phone' => '905378569451',
            'name' => 'Ahmet',
            'surname' => 'Yilmaz',
            'specialty' => 'Ortodonti',
            'status' => 'pending',
        ]);

        $this->artisan('doctors:approve', ['phone' => '+905378569451'])->assertSuccessful();

        $reg2->refresh();
        $this->assertSame('approved', $reg2->status);
        $this->assertNotNull($reg2->doctors_id);
        $this->assertCount(2, $sent);
        $this->assertSame('905378569451', $sent[1]['phone']);
        $this->assertSame('approved', $sent[1]['type']);
    }
}
