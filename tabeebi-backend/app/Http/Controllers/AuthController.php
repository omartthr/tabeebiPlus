<?php

namespace App\Http\Controllers;

use App\Models\Patient;
use App\Models\PhoneOtp;
use App\Services\WhatsAppOtpService;
use Illuminate\Http\Request;
use RuntimeException;

class AuthController extends Controller
{
    private function normalizePhone(string $phone): string
    {
        $digits = preg_replace('/\D+/', '', $phone) ?? '';
        if (str_starts_with($digits, '00')) {
            $digits = substr($digits, 2);
        }
        $digits = ltrim($digits, '0');
        if (!str_starts_with($digits, '964') && !str_starts_with($digits, '90')) {
            $digits = '964' . $digits;
        }
        return $digits;
    }

    /**
     * Hastayı telefon numarasıyla getirir
     */
    public function getPatient($phone)
    {
        $normalized = $this->normalizePhone($phone);
        $patient = Patient::where('phone', $normalized)->first();
        if (!$patient) {
            return response()->json(['error' => 'Account not found. Please register first.'], 404);
        }
        return response()->json($patient);
    }

    /**
     * Mevcut hasta girişi için OTP gönderir (kayıtsız numaraya izin vermez)
     */
    public function login(Request $request)
    {
        $request->merge(['purpose' => 'login']);
        return $this->sendOtp($request);
    }

    /**
     * Yeni hasta kaydı için OTP gönderir (zaten kayıtlıysa 409 döner; OTP doğrulanmadan DB kaydı açmaz)
     */
    public function register(Request $request)
    {
        $request->merge(['purpose' => 'register']);
        return $this->sendOtp($request);
    }

    /**
     * Giriş veya kayıt için gerçek WhatsApp OTP gönderir
     */
    public function sendOtp(Request $request)
    {
        $request->validate([
            'phone'   => 'required|string',
            'purpose' => 'sometimes|in:login,register',
        ]);

        $phone   = $this->normalizePhone($request->phone);
        $purpose = $request->input('purpose', 'register');
        $exists  = Patient::where('phone', $phone)->exists();

        if ($purpose === 'login' && !$exists) {
            return response()->json([
                'error' => 'Account not found. Please register first.',
            ], 404);
        }

        if ($purpose === 'register' && $exists) {
            return response()->json([
                'error' => 'An account with this phone number already exists. Please log in.',
            ], 409);
        }

        $code = (string) random_int(1000, 9999);

        try {
            app(WhatsAppOtpService::class)->sendOtp($phone, $code, 'Tabeebi+');
        } catch (RuntimeException $e) {
            $status = in_array($e->getCode(), [502, 503], true) ? $e->getCode() : 502;
            return response()->json(['error' => $e->getMessage()], $status);
        }

        PhoneOtp::updateOrCreate(
            ['phone' => $phone],
            [
                'otp'        => $code,
                'expires_at' => now()->addMinutes(10),
                'created_at' => now(),
            ]
        );

        return response()->json([
            'message'    => 'Verification code sent via WhatsApp.',
            'expires_in' => '10 minutes',
        ]);
    }

    /**
     * OTP doğrular ve Token üretir
     */
    public function verifyOtp(Request $request)
    {
        $request->validate([
            'phone'   => 'required|string',
            'code'    => 'required|string',
            'purpose' => 'sometimes|in:login,register',
            'name'    => 'sometimes|nullable|string|max:120',
        ]);

        $phone     = $this->normalizePhone($request->phone);
        $purpose   = $request->input('purpose');
        $otpRecord = PhoneOtp::where('phone', $phone)->first();

        if (!$otpRecord || $otpRecord->otp !== $request->code) {
            return response()->json(['error' => 'Invalid verification code.'], 400);
        }

        if (now()->isAfter($otpRecord->expires_at)) {
            $otpRecord->delete();
            return response()->json(['error' => 'Verification code has expired. Please request a new one.'], 400);
        }

        if ($purpose === 'login' && !Patient::where('phone', $phone)->exists()) {
            $otpRecord->delete();
            return response()->json(['error' => 'Account not found. Please register first.'], 404);
        }

        // Doğrulandı, kod tek kullanımlık olarak silinir
        $otpRecord->delete();

        $providedName = trim((string) $request->input('name', ''));
        $patient = Patient::firstOrCreate(
            ['phone' => $phone],
            [
                'name'          => $providedName !== '' ? $providedName : ('User ' . substr($phone, -4)),
                'avatar_hue'    => random_int(0, 360),
                'is_registered' => true,
            ]
        );

        if (!$patient->is_registered) {
            $patient->is_registered = true;
            $patient->save();
        }

        $token = $patient->createToken('auth_token')->plainTextToken;

        return response()->json([
            'patient'       => $patient,
            'token'         => $token,
            'needs_profile' => empty($patient->first_name) || empty($patient->last_name) || $patient->age === null,
        ]);
    }

    /**
     * Mevcut Kullanıcı Bilgilerini Getirir (me)
     */
    public function me(Request $request)
    {
        return response()->json($request->user());
    }
}
