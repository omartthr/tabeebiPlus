<?php

namespace App\Http\Controllers;

use App\Models\Doctor;
use App\Models\DoctorRegistration;
use App\Models\PhoneOtp;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Crypt;
use Illuminate\Contracts\Encryption\DecryptException;

class DoctorAuthController extends Controller
{
    // ─── Yardımcı: telefon numarasını normalize et ────────────────────────────
    private function normalizePhone(string $phone): string
    {
        $phone = preg_replace('/\s+/', '', ltrim($phone, '+0 '));
        if (!str_starts_with($phone, '964') && !str_starts_with($phone, '90')) {
            $phone = '964' . $phone;
        }
        return $phone;
    }

    // ─── Yardımcı: aktif (bekleyen veya onaylı ve doctors tablosunda mevcut) doktor kaydı ───
    private function findRegisteredDoctor(string $phone): ?DoctorRegistration
    {
        $doctor = DoctorRegistration::where('phone', $phone)->first();
        if (!$doctor || $doctor->status === 'rejected') {
            return null;
        }
        if ($doctor->status === 'approved') {
            // DB'den manuel approved yapıldığında doctors_id boş kalır; ilk girişte profili otomatik oluştur
            if (!$doctor->doctors_id) {
                $doctor->save();
            } elseif (!Doctor::where('id', $doctor->doctors_id)->exists()) {
                return null;
            }
        }
        return $doctor;
    }

    // ─── POST /api/doctor-panel/auth/send-otp ────────────────────────────────
    public function sendOtp(Request $request)
    {
        $request->validate([
            'phone'   => 'required|string',
            'purpose' => 'sometimes|in:login,register',
        ]);

        $phone   = $this->normalizePhone($request->phone);
        $purpose = $request->input('purpose', 'login');
        $doctor  = $this->findRegisteredDoctor($phone);

        if ($purpose === 'login' && !$doctor) {
            return response()->json([
                'error' => 'Bu numaraya ait kayıtlı bir doktor bulunamadı. Lütfen önce kayıt olun.',
            ], 404);
        }

        if ($purpose === 'register' && $doctor) {
            return response()->json([
                'error' => 'Bu numara ile kayıtlı bir doktor zaten mevcut. Lütfen giriş yapın.',
            ], 409);
        }

        $code = (string) random_int(1000, 9999);

        $sid   = env('TWILIO_SID');
        $token = env('TWILIO_AUTH_TOKEN');
        $from  = env('TWILIO_WHATSAPP_NUMBER');

        if (!$sid || !$token || !$from) {
            return response()->json(['error' => 'WhatsApp doğrulaması şu anda kullanılamıyor.'], 503);
        }

        try {
            $twilio = new \Twilio\Rest\Client($sid, $token);
            $twilio->messages->create("whatsapp:+{$phone}", [
                'from' => $from,
                'body' => "Tabeebi+ Doktor Paneli doğrulama kodunuz: *{$code}*\n\nBu kod 10 dakika geçerlidir.",
            ]);
        } catch (\Exception $e) {
            \Log::error('Doctor OTP Twilio Error: ' . $e->getMessage());
            return response()->json(['error' => 'WhatsApp kodu gönderilemedi. Lütfen tekrar deneyin.'], 502);
        }

        PhoneOtp::updateOrCreate(
            ['phone' => $phone],
            ['otp' => $code, 'expires_at' => now()->addMinutes(10), 'created_at' => now()]
        );

        return response()->json([
            'message' => 'Doğrulama kodu WhatsApp üzerinden gönderildi.'
        ]);
    }

    // ─── POST /api/doctor-panel/auth/verify-otp ──────────────────────────────
    public function verifyOtp(Request $request)
    {
        $request->validate([
            'phone' => 'required|string',
            'code'  => 'required|string',
        ]);

        $phone     = $this->normalizePhone($request->phone);
        $otpRecord = PhoneOtp::where('phone', $phone)->first();

        if (!$otpRecord || $otpRecord->otp !== $request->code) {
            return response()->json(['error' => 'Kod hatalı veya bulunamadı'], 400);
        }

        if (now()->isAfter($otpRecord->expires_at)) {
            $otpRecord->delete();
            return response()->json(['error' => 'Kodun süresi dolmuş'], 400);
        }

        $otpRecord->delete();

        // Doktor daha önce kayıtlı mı?
        $doctor = $this->findRegisteredDoctor($phone);

        if ($doctor) {
            $token = $doctor->createToken('doctor_panel')->plainTextToken;

            return response()->json([
                'valid'  => true,
                'token'  => $token,
                'doctor' => [
                    'id'          => $doctor->id,
                    'name'        => $doctor->name,
                    'surname'     => $doctor->surname,
                    'specialty'   => $doctor->specialty,
                    'status'      => $doctor->status,
                    'doctors_id'  => $doctor->doctors_id,
                    'clinic_name' => $doctor->clinic_name,
                ],
            ]);
        }

        // Yeni doktor: kayıt formuna yönlendirilecek, token henüz yok
        return response()->json([
            'valid' => true,
            'doctor' => null,
            'registration_token' => Crypt::encryptString(json_encode([
                'phone' => $phone,
                'expires_at' => now()->addMinutes(30)->timestamp,
            ])),
        ]);
    }

    // ─── GET /api/doctor-panel/auth/check?phone= ─────────────────────────────
    public function checkDoctor(Request $request)
    {
        $request->validate(['phone' => 'required|string']);
        $phone  = $this->normalizePhone($request->phone);
        $doctor = $this->findRegisteredDoctor($phone);

        if (!$doctor) {
            return response()->json([
                'error' => 'Bu numaraya ait kayıtlı bir doktor bulunamadı. Lütfen önce kayıt olun.',
            ], 404);
        }

        return response()->json([
            'id'        => $doctor->id,
            'name'      => $doctor->name,
            'surname'   => $doctor->surname,
            'specialty' => $doctor->specialty,
            'status'    => $doctor->status,
        ]);
    }

    // ─── POST /api/doctor-panel/auth/register ────────────────────────────────
    public function register(Request $request)
    {
        $request->validate([
            'phone'     => 'required|string',
            'registration_token' => 'required|string',
            'name'      => 'required|string',
            'surname'   => 'required|string',
            'specialty' => 'required|string',
        ]);

        $phone = $this->normalizePhone($request->phone);

        try {
            $proof = json_decode(Crypt::decryptString($request->registration_token), true);
        } catch (DecryptException $e) {
            return response()->json(['error' => 'Telefon doğrulaması geçersiz.'], 403);
        }
        if (!is_array($proof) || ($proof['phone'] ?? null) !== $phone || ($proof['expires_at'] ?? 0) < now()->timestamp) {
            return response()->json(['error' => 'Telefon doğrulamasının süresi doldu.'], 403);
        }

        if ($this->findRegisteredDoctor($phone)) {
            return response()->json(['error' => 'Bu numara ile kayıtlı bir doktor zaten mevcut'], 409);
        }

        // Reddedilmiş veya doctors tablosundan silinmiş eski kayıt varsa temizle
        DoctorRegistration::where('phone', $phone)->delete();

        $doctor = DoctorRegistration::create([
            'phone'            => $phone,
            'name'             => $request->name,
            'surname'          => $request->surname,
            'specialty'        => $request->specialty,
            'clinic_name'      => $request->clinic_name,
            'birth_date'       => $request->birth_date,
            'location_address' => $request->location_address,
            'location_lat'     => $request->location_lat,
            'location_lng'     => $request->location_lng,
            'status'           => 'pending',
        ]);

        // Başvuru alındı WhatsApp bildirimi (arka planda)
        $this->sendRegistrationWhatsApp($phone, $request->name, 'received');

        $token = $doctor->createToken('doctor_panel')->plainTextToken;

        return response()->json([
            'id'    => $doctor->id,
            'token' => $token,
        ], 201);
    }

    // ─── Yardımcı: kayıt WhatsApp bildirimi ──────────────────────────────────
    private function sendRegistrationWhatsApp(string $phone, string $name, string $type): void
    {
        try {
            $sid   = env('TWILIO_SID');
            $token = env('TWILIO_AUTH_TOKEN');
            $from  = env('TWILIO_WHATSAPP_NUMBER');

            if (!$sid || !$token || !$from) return;

            $messages = [
                'received' => "Merhaba Dr. {$name}! 👨‍⚕️\n\nTabeebi+ doktor başvurunuz alındı. Ekibimiz bilgilerinizi incelediğinde size bildirim göndereceğiz.\n\n— Tabeebi+ Ekibi",
                'approved' => "Tebrikler Dr. {$name}! 🎉\n\nTabeebi+ doktor paneliniz onaylandı. Artık giriş yapabilirsiniz.",
            ];

            $twilio = new \Twilio\Rest\Client($sid, $token);
            $twilio->messages->create("whatsapp:+{$phone}", [
                'from' => $from,
                'body' => $messages[$type] ?? "Tabeebi+ başvurunuz güncellendi.",
            ]);
        } catch (\Exception $e) {
            \Log::error('Doctor Registration WhatsApp Error: ' . $e->getMessage());
        }
    }
}
