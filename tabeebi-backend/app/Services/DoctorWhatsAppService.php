<?php

namespace App\Services;

use Illuminate\Support\Facades\Log;

class DoctorWhatsAppService
{
    public function sendRegistrationNotification(string $phone, string $name, string $type): bool
    {
        try {
            $sid   = env('TWILIO_SID');
            $token = env('TWILIO_AUTH_TOKEN');
            $from  = env('TWILIO_WHATSAPP_NUMBER');

            if (!$sid || !$token || !$from) {
                return false;
            }

            $normalized = preg_replace('/\s+/', '', ltrim($phone, '+0 '));
            if (!str_starts_with($normalized, '964') && !str_starts_with($normalized, '90')) {
                $normalized = '964' . $normalized;
            }

            $messages = [
                'received' => "Merhaba Dr. {$name},\n\nTabeebi+ doktor başvurunuz alındı. Ekibimiz bilgilerinizi incelediğinde size WhatsApp üzerinden bildirim göndereceğiz.\n\n— Tabeebi+ Ekibi",
                'approved' => "Tebrikler Dr. {$name}!\n\nTabeebi+ doktor başvurunuz onaylanmıştır. Artık doktor paneline telefon numaranızla giriş yapabilirsiniz.\n\n— Tabeebi+ Ekibi",
            ];

            $twilio = new \Twilio\Rest\Client($sid, $token);
            $twilio->messages->create("whatsapp:+{$normalized}", [
                'from' => $from,
                'body' => $messages[$type] ?? 'Tabeebi+ başvurunuz güncellendi.',
            ]);

            return true;
        } catch (\Throwable $e) {
            Log::error('Doctor Registration WhatsApp Error: ' . $e->getMessage());
            return false;
        }
    }
}
