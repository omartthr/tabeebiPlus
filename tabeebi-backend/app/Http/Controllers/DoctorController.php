<?php

namespace App\Http\Controllers;

use App\Models\Doctor;
use Illuminate\Http\Request;

class DoctorController extends Controller
{
    /**
     * Tum onayli doktorlari listeler.
     * specialties=Ortodonti,Laboratuvar ile kategori bazli onerili siralama yapar.
     */
    public function index(Request $request)
    {
        $doctors = $this->buildRecommendedQuery($request)->get();
        return response()->json($doctors);
    }

    /**
     * Tekil doktor detayini getirir
     */
    public function show($id)
    {
        $doctor = Doctor::find($id);
        if (!$doctor) {
            return response()->json(['error' => 'Doctor not found'], 404);
        }
        return response()->json($doctor);
    }

    /**
     * Doktorun calisma saatlerini (JSON formatinda) getirir
     */
    public function schedule($id)
    {
        $doctor = Doctor::find($id);
        
        if (!$doctor) {
            return response()->json(['error' => 'Doctor not found'], 404);
        }

        return response()->json($doctor->schedule ?? []);
    }

    /**
     * Onerilen doktorlari getirir. Kategori verilirse once o kategorinin en iyileri gelir.
     */
    public function recommended(Request $request)
    {
        $doctors = $this->buildRecommendedQuery($request)
            ->take(5)
            ->get();
            
        return response()->json($doctors);
    }

    private function buildRecommendedQuery(Request $request)
    {
        $specialties = $this->specialtiesFromRequest($request);

        return Doctor::where('is_active', true)
            ->when(!empty($specialties), function ($query) use ($specialties) {
                $query->whereIn('specialty', $specialties);
            })
            ->orderByRaw('rating IS NULL')
            ->orderByDesc('rating')
            ->orderByDesc('reviews')
            ->orderByDesc('today')
            ->orderBy('name');
    }

    private function specialtiesFromRequest(Request $request): array
    {
        $raw = $request->query('specialties', $request->query('specialty'));

        $list = [];
        if (is_array($raw)) {
            $list = array_values(array_filter($raw));
        } elseif (is_string($raw) && trim($raw) !== '') {
            $list = array_values(array_filter(array_map('trim', explode(',', $raw))));
        }

        if (empty($list)) {
            return [];
        }

        // Türkçe karakterli / ASCII eşleştirme (örn. Genel Dis Hekimligi <-> Genel Diş Hekimliği)
        $aliases = [
            'Genel Dis Hekimligi'        => 'Genel Diş Hekimliği',
            'Genel Diş Hekimliği'        => 'Genel Dis Hekimligi',
            'Cerrahi Dis Hekimligi'      => 'Cerrahi Diş Hekimliği',
            'Cerrahi Diş Hekimliği'      => 'Cerrahi Dis Hekimligi',
            'Ic Hastaliklari (Dahiliye)' => 'İç Hastalıkları (Dahiliye)',
            'İç Hastalıkları (Dahiliye)' => 'Ic Hastaliklari (Dahiliye)',
            'Acil Tip'                   => 'Acil Tıp',
            'Acil Tıp'                   => 'Acil Tip',
            'Tibbi Laboratuvar'          => 'Tıbbi Laboratuvar',
            'Tıbbi Laboratuvar'          => 'Tibbi Laboratuvar',
            'Tibbi Analiz'               => 'Tıbbi Analiz',
            'Tıbbi Analiz'               => 'Tibbi Analiz',
        ];

        $expanded = [];
        foreach ($list as $item) {
            $expanded[] = $item;
            if (isset($aliases[$item])) {
                $expanded[] = $aliases[$item];
            }
        }

        return array_values(array_unique($expanded));
    }
}
