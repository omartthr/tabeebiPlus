<?php

namespace App\Http\Controllers;

use App\Models\Appointment;
use App\Models\Notification;
use App\Models\Result;
use Illuminate\Http\Request;

class PatientController extends Controller
{
    /**
     * Dashboard için hasta istatistiklerini getirir
     */
    public function counts(Request $request)
    {
        $patientId = $request->user()->id;
        
        $upcomingAppointments = Appointment::where('patient_id', $patientId)
            ->where('date', '>=', date('Y-m-d'))
            ->where('status', '!=', 'cancelled')
            ->count();
            
        $unreadResults = Result::where('patient_id', $patientId)
            ->where('unread', true)
            ->count();
            
        $unreadNotifications = Notification::where('patient_id', $patientId)
            ->where('unread', true)
            ->count();
            
        return response()->json([
            'upcoming_appointments' => $upcomingAppointments,
            'unread_results' => $unreadResults,
            'unread_notifications' => $unreadNotifications
        ]);
    }

    /**
     * Hasta profil bilgilerini (ad, soyad, yaş) günceller
     */
    public function updateProfile(Request $request)
    {
        $validated = $request->validate([
            'first_name' => 'required|string|max:60',
            'last_name'  => 'required|string|max:60',
            'age'        => 'required|integer|min:1|max:120',
        ]);

        $firstName = trim($validated['first_name']);
        $lastName  = trim($validated['last_name']);
        $fullName  = trim($firstName . ' ' . $lastName);

        $patient = $request->user();
        $patient->update([
            'first_name'    => $firstName,
            'last_name'     => $lastName,
            'name'          => $fullName,
            'age'           => (int) $validated['age'],
            'is_registered' => true,
        ]);

        return response()->json([
            'patient' => $patient->fresh(),
        ]);
    }

    /**
     * Kullanıcı hesabını siler
     */
    public function destroy(Request $request)
    {
        $patient = $request->user();
        
        // Sanctum tokenları sil
        $patient->tokens()->delete();
        
        // Kullanıcıyı sil (Cascade silme veritabanı seviyesinde yapıldıysa ilişkili veriler de silinir)
        $patient->delete();
        
        return response()->json(['message' => 'Account deleted successfully']);
    }
}
