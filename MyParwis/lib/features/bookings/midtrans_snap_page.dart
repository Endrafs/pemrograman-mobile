import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../models/booking.dart';
import '../../shared/widgets/glass_back_button.dart';

/// Apakah URL navigasi adalah halaman `finish` yang dipanggil Midtrans
/// setelah pembayaran selesai. Halaman ini tidak perlu dimuat: aplikasi
/// langsung menyinkronkan status transaksi ke backend.
bool isMidtransFinishUrl(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null) {
    return false;
  }

  final path = uri.path.toLowerCase();
  if (path.contains('/payment/finish')) {
    return true;
  }

  final query = uri.queryParameters;
  final hasOrder = query.containsKey('order_id');
  final hasStatus =
      query.containsKey('status_code') ||
      query.containsKey('transaction_status');
  return hasOrder &&
      hasStatus &&
      (path.contains('finish') || uri.host.contains('midtrans'));
}

/// Menampilkan halaman pembayaran Midtrans Snap di dalam aplikasi.
///
/// Setelah Midtrans mengarahkan ke URL `finish`, status transaksi
/// disinkronkan lewat backend. Webhook tetap menjadi jalur utama, sedangkan
/// sinkronisasi ini menjaga status tetap akurat saat notifikasi tidak dapat
/// menjangkau server pengembangan.
class MidtransSnapPage extends StatefulWidget {
  const MidtransSnapPage({
    super.key,
    required this.redirectUrl,
    required this.paymentLabel,
    required this.onSync,
  });

  final String redirectUrl;
  final String paymentLabel;
  final Future<Booking> Function() onSync;

  @override
  State<MidtransSnapPage> createState() => _MidtransSnapPageState();
}

class _MidtransSnapPageState extends State<MidtransSnapPage> {
  late final WebViewController _controller;

  bool _loading = true;
  bool _syncing = false;
  double _progress = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(AppColors.black)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (progress) {
            if (!mounted) {
              return;
            }
            setState(() => _progress = progress / 100);
          },
          onPageStarted: (_) {
            if (!mounted) {
              return;
            }
            setState(() {
              _loading = true;
              _error = null;
            });
          },
          onPageFinished: (_) {
            if (!mounted) {
              return;
            }
            setState(() => _loading = false);
          },
          onNavigationRequest: _handleNavigation,
          onWebResourceError: (error) {
            if (!mounted || error.isForMainFrame == false) {
              return;
            }
            setState(() {
              _loading = false;
              _error = 'Halaman pembayaran gagal dimuat. Periksa koneksi internet lalu coba lagi.';
            });
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.redirectUrl));
  }

  NavigationDecision _handleNavigation(NavigationRequest request) {
    final url = request.url;

    if (isMidtransFinishUrl(url)) {
      _finish();
      return NavigationDecision.prevent;
    }

    // Metode seperti GoPay/ShopeePay dapat memakai deeplink. Buka aplikasi
    // terkait bila tersedia, jangan biarkan WebView menampilkan error.
    final uri = Uri.tryParse(url);
    if (uri != null &&
        uri.hasScheme &&
        uri.scheme != 'http' &&
        uri.scheme != 'https' &&
        uri.scheme != 'about') {
      launchUrl(uri, mode: LaunchMode.externalApplication);
      return NavigationDecision.prevent;
    }

    return NavigationDecision.navigate;
  }

  Future<void> _finish() async {
    if (_syncing) {
      return;
    }

    setState(() {
      _syncing = true;
      _error = null;
    });

    try {
      final booking = await widget.onSync();
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(booking);
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _syncing = false;
        _error = error is ApiException
            ? error.message
            : 'Status pembayaran belum dapat diperiksa. Coba lagi.';
      });
    }
  }

  Future<void> _checkStatus() async {
    if (_syncing) {
      return;
    }

    setState(() {
      _syncing = true;
      _error = null;
    });

    try {
      final booking = await widget.onSync();
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(booking);
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _syncing = false;
        _error = error is ApiException
            ? error.message
            : 'Status pembayaran belum dapat diperiksa. Coba lagi.';
      });
    }
  }

  Future<bool> _confirmClose() async {
    if (_syncing) {
      return false;
    }

    final close = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.card,
        title: const Text(
          'Tutup pembayaran?',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Transaksi tetap tersimpan. Anda dapat melanjutkan pembayaran '
          'kapan saja dari halaman pesanan.',
          style: TextStyle(color: AppColors.muted, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Lanjutkan'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );

    return close ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop || _syncing) {
          return;
        }
        final close = await _confirmClose();
        if (close && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.black,
        appBar: AppBar(
          leading: const Center(child: GlassBackButton()),
          title: Text('Midtrans • ${widget.paymentLabel}'),
          actions: [
            IconButton(
              tooltip: 'Cek status pembayaran',
              onPressed: _syncing ? null : _checkStatus,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        body: Stack(
          children: [
            Column(
              children: [
                if (_loading)
                  LinearProgressIndicator(
                    value: _progress > 0 && _progress < 1 ? _progress : null,
                    minHeight: 3,
                  ),
                Expanded(
                  child: _error != null && _loading == false
                      ? _ErrorState(
                          message: _error!,
                          onRetry: () {
                            setState(() {
                              _error = null;
                              _loading = true;
                            });
                            _controller.reload();
                          },
                          onCheckStatus: _checkStatus,
                        )
                      : WebViewWidget(controller: _controller),
                ),
              ],
            ),
            if (_syncing)
              Positioned.fill(
                child: ColoredBox(
                  color: Colors.black54,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 20,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 14),
                          Text('Memeriksa status pembayaran...'),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({
    required this.message,
    required this.onRetry,
    required this.onCheckStatus,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onCheckStatus;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_rounded, size: 46),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, height: 1.5),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Muat ulang'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: onCheckStatus,
              child: const Text('Saya sudah bayar'),
            ),
          ],
        ),
      ),
    );
  }
}
