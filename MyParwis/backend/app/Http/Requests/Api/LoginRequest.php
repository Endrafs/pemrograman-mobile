<?php

namespace App\Http\Requests\Api;

use Illuminate\Foundation\Http\FormRequest;

class LoginRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * Terima `username` dari form OAuth2 (`/api/auth/login`) sebagai email,
     * supaya endpoint PATCH pertemuan 10 tetap kompatibel dengan Laravel.
     */
    protected function prepareForValidation(): void
    {
        if (! $this->filled('email') && $this->filled('username')) {
            $this->merge(['email' => $this->input('username')]);
        }
    }

    public function rules(): array
    {
        return [
            'email' => ['required', 'string', 'email'],
            'password' => ['required', 'string'],
            'device_name' => ['nullable', 'string', 'max:100'],
        ];
    }

    public function messages(): array
    {
        return [
            'email.required' => 'Email wajib diisi.',
            'email.email' => 'Format email tidak valid.',
            'password.required' => 'Password wajib diisi.',
        ];
    }
}
