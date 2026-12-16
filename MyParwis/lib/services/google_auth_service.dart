import 'dart:async';

import 'package:google_sign_in/google_sign_in.dart';

import '../core/config/app_config.dart';

/// Hasil login Google yang dibutuhkan backend.
class GoogleAuthIdentity {
  const GoogleAuthIdentity({required this.idToken, this.photoUrl});

  /// ID token yang sudah ditandatangani Google; dikirim ke `/auth/google`.
  final String idToken;

  /// Foto profil Google. Backend biasanya sudah menyimpannya sebagai avatar,
  /// tetapi URL ini dipakai sebagai fallback bila server lama belum mengirim
  /// `avatar_url`.
  final String? photoUrl;
}

class GoogleAuthException implements Exception {
  const GoogleAuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Pembungkus tipis `google_sign_in` agar UI tidak bergantung pada detail
/// plugin dan inisialisasi hanya terjadi sekali.
class GoogleAuthService {
  GoogleAuthService._();

  static final GoogleAuthService instance = GoogleAuthService._();

  Future<void>? _initialization;

  bool get isConfigured => AppConfig.isGoogleSignInConfigured;

  Future<void> _ensureInitialized() {
    return _initialization ??= GoogleSignIn.instance.initialize(
      clientId: AppConfig.googleClientId,
      serverClientId: AppConfig.googleServerClientId,
    );
  }

  /// Buka pemilih akun Google.
  ///
  /// Mengembalikan `null` bila pengguna menutup dialog (bukan error). Melempar
  /// [GoogleAuthException] dengan pesan ramah bila konfigurasi salah atau
  /// Google tidak mengembalikan ID token.
  Future<GoogleAuthIdentity?> signIn() async {
    if (!isConfigured) {
      throw const GoogleAuthException(
        'Login Google belum dikonfigurasi pada build ini. '
        'Hubungi admin aplikasi.',
      );
    }

    try {
      await _ensureInitialized();
      final google = GoogleSignIn.instance;

      if (!google.supportsAuthenticate()) {
        throw const GoogleAuthException(
          'Login Google belum didukung di perangkat ini.',
        );
      }

      final account = await google.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const GoogleAuthException(
          'Google tidak mengirim ID token. Periksa konfigurasi OAuth.',
        );
      }

      return GoogleAuthIdentity(idToken: idToken, photoUrl: account.photoUrl);
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        return null;
      }
      if (error.code == GoogleSignInExceptionCode.clientConfigurationError) {
        throw const GoogleAuthException(
          'Konfigurasi login Google belum benar. '
          'Periksa client ID dan SHA aplikasi.',
        );
      }
      final description = error.description?.trim();
      throw GoogleAuthException(
        description != null && description.isNotEmpty
            ? 'Login Google gagal: $description'
            : 'Login Google gagal. Silakan coba lagi.',
      );
    } on TimeoutException {
      throw const GoogleAuthException(
        'Login Google terlalu lama. Periksa koneksi internet.',
      );
    }
  }
}
