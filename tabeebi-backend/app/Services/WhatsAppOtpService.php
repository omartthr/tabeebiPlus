<?php

namespace App\Services;

use Illuminate\Support\Facades\Log;
use RuntimeException;

class WhatsAppOtpService
{
    public function isConfigured(): bool
    {
        return (bool) (env('TWILIO_SID') && env('TWILIO_AUTH_TOKEN') && env('TWILIO_WHATSAPP_NUMBER'));
    }

    /**
     * Send a 4-digit OTP code via Twilio WhatsApp.
     *
     * @throws RuntimeException when Twilio is misconfigured or rejects the message.
     */
    public function sendOtp(string $normalizedPhone, string $code, string $label = 'Tabeebi+'): void
    {
        $sid   = env('TWILIO_SID');
        $token = env('TWILIO_AUTH_TOKEN');
        $from  = env('TWILIO_WHATSAPP_NUMBER');

        if (!$sid || !$token || !$from) {
            throw new RuntimeException('WhatsApp verification is currently unavailable.', 503);
        }

        try {
            $twilio = new \Twilio\Rest\Client($sid, $token);
            $twilio->messages->create("whatsapp:+{$normalizedPhone}", [
                'from' => $from,
                'body' => "{$label} doğrulama kodunuz: *{$code}*\n\nBu kod 10 dakika geçerlidir.",
            ]);
        } catch (\Throwable $e) {
            Log::error("{$label} OTP Twilio Error: " . $e->getMessage());
            throw new RuntimeException('WhatsApp code could not be sent. Please try again.', 502);
        }
    }
}
