import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../core/theme/app_colors.dart';
import '../../models/app_settings.dart';
import '../../models/booking.dart';
import '../../shared/widgets/glass_back_button.dart';
import 'invoice_document.dart';

/// Halaman pratinjau invoice dengan tombol cetak dan bagikan bawaan
/// `PdfPreview`.
///
/// Dipakai setelah pembayaran DP atau pelunasan disetujui, baik lewat
/// verifikasi transfer manual maupun pembayaran Midtrans.
class InvoicePage extends StatelessWidget {
  const InvoicePage({
    super.key,
    required this.settings,
    required this.booking,
    required this.payment,
  });

  final AppSettings settings;
  final Booking booking;
  final BookingPayment payment;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final number = invoiceNumber(booking, payment);

    return Scaffold(
      backgroundColor: AppColors.black,
      appBar: AppBar(
        titleSpacing: 8,
        leading: const Center(child: GlassBackButton()),
        title: Text(
          payment.type == 'settlement' ? 'Invoice Pelunasan' : 'Invoice DP',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ),
      body: PdfPreview(
        build: (format) => _buildPdf(),
        canChangePageFormat: false,
        canChangeOrientation: false,
        canDebug: false,
        allowPrinting: true,
        allowSharing: true,
        pdfFileName: '$number.pdf',
        loadingWidget: const Center(child: CircularProgressIndicator()),
        previewPageMargin: const EdgeInsets.all(12),
        padding: const EdgeInsets.all(12),
        useActions: true,
        onPrinted: (context) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(content: Text('Invoice $number dikirim ke printer.')),
            );
        },
        onShared: (context) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(content: Text('Invoice $number dibagikan.')),
            );
        },
        onPrintError: (context, error) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(content: Text('Gagal mencetak invoice: $error')),
            );
        },
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: FilledButton.icon(
            onPressed: () => Navigator.of(context).pop(),
            style: FilledButton.styleFrom(
              backgroundColor: accent,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.check_rounded, size: 18),
            label: const Text(
              'Selesai',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ),
    );
  }

  Future<Uint8List> _buildPdf() async {
    // Pakai font aplikasi agar hasil cetak konsisten dan mendukung karakter
    // non-ASCII. Bila aset tidak tersedia, PDF tetap dibuat dengan font bawaan.
    pw.Font? regular;
    pw.Font? bold;
    try {
      regular = pw.Font.ttf(
        await rootBundle.load('assets/fonts/PlusJakartaSans-Regular.ttf'),
      );
      bold = pw.Font.ttf(
        await rootBundle.load('assets/fonts/PlusJakartaSans-Bold.ttf'),
      );
    } catch (_) {
      regular = null;
      bold = null;
    }

    return buildInvoicePdf(
      settings: settings,
      booking: booking,
      payment: payment,
      regularFont: regular,
      boldFont: bold,
    );
  }
}
