<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Laravel\Sanctum\HasApiTokens;
use Illuminate\Database\Eloquent\Concerns\HasUuids;

class Patient extends Authenticatable
{
    use HasApiTokens, HasFactory, Notifiable, HasUuids;

    const UPDATED_AT = null;

    protected $fillable = [
        'phone',
        'name',
        'first_name',
        'last_name',
        'age',
        'avatar_hue',
        'patient_code',
        'is_registered',
        'push_token',
    ];

    protected $casts = [
        'age'           => 'integer',
        'avatar_hue'    => 'integer',
        'is_registered' => 'boolean',
    ];

    protected $hidden = [
        'push_token',
    ];
}
