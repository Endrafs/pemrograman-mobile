<?php

namespace App\Http\Requests\Api;

use App\Models\Payment;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StorePaymentRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'type' => ['required', Rule::in([Payment::TYPE_DP, Payment::TYPE_SETTLEMENT])],
            'proof' => ['required', 'file', 'image', 'mimes:jpg,jpeg,png,webp', 'max:8192'],
            'note' => ['nullable', 'string', 'max:500'],
        ];
    }

    public function messages(): array
    {
        return [
            'type.required' => 'Jenis pembayaran wajib dipilih.',
            'type.in' => 'Jenis pembayaran tidak valid.',
            'proof.required' => 'Bukti transfer wajib diunggah.',
            'proof.image' => 'Bukti transfer harus berupa gambar.',
            'proof.mimes' => 'Format gambar harus JPG, PNG, atau WEBP.',
            'proof.max' => 'Ukuran gambar maksimal 8 MB.',
            'proof.uploaded' => 'Foto gagal diunggah. Pastikan ukuran foto di bawah 8 MB lalu coba lagi.',
            'note.max' => 'Catatan maksimal 500 karakter.',
        ];
    }
}
