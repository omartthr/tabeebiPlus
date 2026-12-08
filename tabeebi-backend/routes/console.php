<?php

use App\Models\DoctorRegistration;
use Illuminate\Foundation\Inspiring;
use Illuminate\Support\Facades\Artisan;

Artisan::command('inspire', function () {
    $this->comment(Inspiring::quote());
})->purpose('Display an inspiring quote');

Artisan::command('doctors:sync-approved', function () {
    $pendingSync = DoctorRegistration::where('status', 'approved')
        ->whereNull('doctors_id')
        ->get();

    if ($pendingSync->isEmpty()) {
        $this->info('Onay bildirimi bekleyen doktor bulunamadı.');
        return;
    }

    foreach ($pendingSync as $registration) {
        $registration->save();
        $this->info("Onaylandı ve WhatsApp bildirimi gönderildi: Dr. {$registration->name} ({$registration->phone})");
    }
})->purpose('DB üzerinden manuel approved yapılan doktorların profilini oluşturur ve WhatsApp onay mesajı gönderir');

Artisan::command('doctors:approve {phone}', function (string $phone) {
    $normalized = preg_replace('/\s+/', '', ltrim($phone, '+0 '));
    if (!str_starts_with($normalized, '964') && !str_starts_with($normalized, '90')) {
        $normalized = '964' . $normalized;
    }

    $registration = DoctorRegistration::where('phone', $normalized)->first();
    if (!$registration) {
        $this->error("Bu numara ile kayıtlı doktor bulunamadı: {$normalized}");
        return 1;
    }

    $registration->status = 'approved';
    $registration->save();

    $this->info("Dr. {$registration->name} ({$registration->phone}) onaylandı ve WhatsApp bildirimi gönderildi.");
    return 0;
})->purpose('Telefon numarasına göre doktoru onaylar, doctors profilini oluşturur ve WhatsApp onay mesajı gönderir');
