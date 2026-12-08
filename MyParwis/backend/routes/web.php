<?php

use Illuminate\Support\Facades\Route;

Route::get('/', function () {
    return view('welcome');
});

Route::get('/payment/finish', function () {
    return response(
        '<!doctype html><html lang="id"><head><meta charset="utf-8">'
        .'<meta name="viewport" content="width=device-width, initial-scale=1">'
        .'<title>Pembayaran MyParwis</title></head>'
        .'<body style="margin:0;background:#08060f;color:#f5f3ff;font-family:system-ui,sans-serif;'
        .'display:flex;min-height:100vh;align-items:center;justify-content:center;text-align:center">'
        .'<main style="padding:32px;max-width:420px">'
        .'<h1 style="font-size:22px;margin:0 0 10px">Pembayaran selesai</h1>'
        .'<p style="color:#b8b1cc;line-height:1.6;margin:0 0 22px">'
        .'Status pembayaran akan diperbarui otomatis. Silakan kembali ke aplikasi '
        .'MyParwis dan tekan tombol muat ulang.</p>'
        .'<a href="/" style="display:inline-block;background:#7c3aed;color:#fff;'
        .'text-decoration:none;padding:12px 22px;border-radius:12px;font-weight:600">'
        .'Kembali</a></main></body></html>',
        200,
        ['Content-Type' => 'text/html; charset=UTF-8'],
    );
});
