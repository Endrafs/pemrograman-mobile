import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/utils/formatters.dart';
import '../../models/app_settings.dart';
import '../../models/booking.dart';

/// Membuat berkas PDF invoice untuk satu pembayaran yang sudah disetujui
/// (DP atau pelunasan).
///
/// Invoice dibuat di perangkat (offline) supaya bisa langsung dicetak atau
/// dibagikan setelah pembayaran berhasil, tanpa endpoint tambahan di server.
Future<Uint8List> buildInvoicePdf({
  required AppSettings settings,
  required Booking booking,
  required BookingPayment payment,
  pw.Font? regularFont,
  pw.Font? boldFont,
}) async {
  final theme = (regularFont != null || boldFont != null)
      ? pw.ThemeData.withFont(base: regularFont, bold: boldFont)
      : null;

  final document = pw.Document(
    theme: theme,
    title: invoiceNumber(booking, payment),
    author: settings.companyName,
    subject: 'Invoice ${payment.typeLabel} ${booking.code}',
  );

  final accent = _pdfColor(settings.accentHex);
  final approvedPayments = booking.payments
      .where((item) => item.isApproved)
      .toList(growable: false);
  final paidTotal = approvedPayments.fold<double>(
    0,
    (sum, item) => sum + item.amount,
  );

  document.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(40, 36, 40, 36),
      footer: (context) => pw.Container(
        margin: const pw.EdgeInsets.only(top: 12),
        padding: const pw.EdgeInsets.only(top: 8),
        decoration: pw.BoxDecoration(
          border: pw.Border(top: pw.BorderSide(color: PdfColors.grey400)),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              '${settings.companyName} - ${settings.tagline}',
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
            ),
            pw.Text(
              'Halaman ${context.pageNumber} dari ${context.pagesCount}',
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
            ),
          ],
        ),
      ),
      build: (context) => [
        _header(settings: settings, accent: accent),
        pw.SizedBox(height: 18),
        _titleRow(booking: booking, payment: payment, accent: accent),
        pw.SizedBox(height: 16),
        _partySection(booking: booking),
        pw.SizedBox(height: 16),
        _tripSection(booking: booking, accent: accent),
        pw.SizedBox(height: 16),
        _costSection(booking: booking, accent: accent),
        pw.SizedBox(height: 16),
        _paymentSection(
          payment: payment,
          paymentTotal: paidTotal,
          booking: booking,
          accent: accent,
        ),
        if (approvedPayments.length > 1) ...[
          pw.SizedBox(height: 16),
          _historySection(payments: approvedPayments, accent: accent),
        ],
        pw.SizedBox(height: 18),
        _bankSection(settings: settings, accent: accent),
        pw.SizedBox(height: 14),
        pw.Text(
          'Dokumen ini dibuat otomatis oleh aplikasi ${settings.companyName} '
          'dan sah tanpa tanda tangan basah.',
          style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
        ),
      ],
    ),
  );

  return document.save();
}

/// Nomor invoice unik per pembayaran, mis. `INV-BK20261214001-DP-12`.
String invoiceNumber(Booking booking, BookingPayment payment) {
  final code = booking.code.isEmpty ? 'BOOKING' : booking.code;
  final type = payment.type.isEmpty ? 'PAYMENT' : payment.type.toUpperCase();
  return 'INV-$code-$type-${payment.id}';
}

PdfColor _pdfColor(String hex) {
  final cleaned = hex.replaceAll('#', '').trim();
  final value = int.tryParse(cleaned, radix: 16);
  if (value == null || cleaned.length != 6) {
    return PdfColor.fromInt(0xFF7C3AED);
  }
  return PdfColor.fromInt(0xFF000000 | value);
}

pw.Widget _header({required AppSettings settings, required PdfColor accent}) {
  final contact = [
    if (settings.address != null && settings.address!.isNotEmpty)
      settings.address!,
    if (settings.whatsapp != null && settings.whatsapp!.isNotEmpty)
      'WhatsApp: ${settings.whatsapp}',
    if (settings.instagram != null && settings.instagram!.isNotEmpty)
      'Instagram: @${settings.instagram}',
  ].join('  |  ');

  return pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Container(
        width: 52,
        height: 52,
        alignment: pw.Alignment.center,
        decoration: pw.BoxDecoration(
          color: accent,
          borderRadius: pw.BorderRadius.circular(12),
        ),
        child: pw.Text(
          _initials(settings.companyName),
          style: pw.TextStyle(
            color: PdfColors.white,
            fontSize: 18,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      ),
      pw.SizedBox(width: 12),
      pw.Expanded(
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              settings.companyName,
              style: pw.TextStyle(
                fontSize: 20,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.grey900,
              ),
            ),
            pw.SizedBox(height: 2),
            pw.Text(
              settings.tagline,
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
            ),
            if (contact.isNotEmpty) ...[
              pw.SizedBox(height: 4),
              pw.Text(
                contact,
                style: const pw.TextStyle(
                  fontSize: 8,
                  color: PdfColors.grey600,
                ),
              ),
            ],
          ],
        ),
      ),
    ],
  );
}

String _initials(String name) {
  final words = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .toList();
  if (words.isEmpty) {
    return 'MP';
  }
  if (words.length == 1) {
    return words.first.substring(0, 1).toUpperCase();
  }
  return (words[0].substring(0, 1) + words[1].substring(0, 1)).toUpperCase();
}

pw.Widget _titleRow({
  required Booking booking,
  required BookingPayment payment,
  required PdfColor accent,
}) {
  final issued = payment.verifiedAt ?? payment.paidAt ?? DateTime.now();

  return pw.Container(
    padding: const pw.EdgeInsets.all(14),
    decoration: pw.BoxDecoration(
      color: PdfColors.grey100,
      borderRadius: pw.BorderRadius.circular(10),
    ),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                payment.type == 'settlement'
                    ? 'INVOICE PELUNASAN'
                    : 'INVOICE DP',
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                  color: accent,
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                invoiceNumber(booking, payment),
                style: const pw.TextStyle(
                  fontSize: 11,
                  color: PdfColors.grey800,
                ),
              ),
            ],
          ),
        ),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text(
              'Tanggal',
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
            ),
            pw.SizedBox(height: 2),
            pw.Text(
              formatLongDate(issued),
              style: const pw.TextStyle(fontSize: 10),
            ),
            pw.SizedBox(height: 6),
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 3,
              ),
              decoration: pw.BoxDecoration(
                color: accent,
                borderRadius: pw.BorderRadius.circular(20),
              ),
              child: pw.Text(
                'LUNAS',
                style: pw.TextStyle(
                  fontSize: 8,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white,
                  letterSpacing: 1,
                ),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

pw.Widget _partySection({required Booking booking}) {
  final customer = booking.customer;
  final lines = <String>[
    if (customer?.email != null && customer!.email!.isNotEmpty) customer.email!,
    if (customer?.phone != null && customer!.phone!.isNotEmpty) customer.phone!,
  ];

  return pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Expanded(
        child: _infoBox(
          title: 'DITAGIHKAN KEPADA',
          children: [
            pw.Text(
              customer?.name ?? 'Pelanggan MyParwis',
              style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
            ),
            ...lines.map(
              (line) => pw.Text(
                line,
                style: const pw.TextStyle(
                  fontSize: 9,
                  color: PdfColors.grey700,
                ),
              ),
            ),
          ],
        ),
      ),
      pw.SizedBox(width: 12),
      pw.Expanded(
        child: _infoBox(
          title: 'KODE PESANAN',
          children: [
            pw.Text(
              booking.code,
              style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
            ),
            pw.Text(
              'Status: ${booking.statusLabel}',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
            ),
            if (booking.createdAt != null)
              pw.Text(
                'Dibuat ${formatShortDate(booking.createdAt!)}',
                style: const pw.TextStyle(
                  fontSize: 9,
                  color: PdfColors.grey700,
                ),
              ),
          ],
        ),
      ),
    ],
  );
}

pw.Widget _infoBox({required String title, required List<pw.Widget> children}) {
  return pw.Container(
    padding: const pw.EdgeInsets.all(12),
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: PdfColors.grey300),
      borderRadius: pw.BorderRadius.circular(8),
    ),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          title,
          style: const pw.TextStyle(
            fontSize: 8,
            color: PdfColors.grey600,
            letterSpacing: 0.6,
          ),
        ),
        pw.SizedBox(height: 6),
        ...children,
      ],
    ),
  );
}

pw.Widget _tripSection({required Booking booking, required PdfColor accent}) {
  final rows = <List<String>>[
    ['Bus', booking.bus?.name ?? '-'],
    if (booking.bus != null)
      [
        'Kapasitas',
        '${booking.bus!.capacity} kursi${booking.bus!.categoryLabel.isEmpty ? '' : ' - ${booking.bus!.categoryLabel}'}',
      ],
    ['Tujuan', booking.destination?.name ?? 'Sesuai kesepakatan'],
    [
      'Tanggal perjalanan',
      '${formatLongDate(booking.startDate)} s.d. ${formatLongDate(booking.endDate)}',
    ],
    ['Durasi', '${booking.days} hari'],
    ['Titik jemput', booking.pickupPoint],
    if (booking.notes != null && booking.notes!.isNotEmpty)
      ['Catatan', booking.notes!],
  ];

  return _section(
    title: 'DETAIL PERJALANAN',
    accent: accent,
    child: pw.Column(
      children: rows
          .map(
            (row) => pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 5),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.SizedBox(
                    width: 110,
                    child: pw.Text(
                      row[0],
                      style: const pw.TextStyle(
                        fontSize: 9,
                        color: PdfColors.grey600,
                      ),
                    ),
                  ),
                  pw.Expanded(
                    child: pw.Text(
                      row[1],
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    ),
  );
}

pw.Widget _costSection({required Booking booking, required PdfColor accent}) {
  return _section(
    title: 'RINCIAN BIAYA',
    accent: accent,
    child: pw.Column(
      children: [
        _amountRow('Tarif bus per hari', formatCurrency(booking.unitPrice)),
        _amountRow('Durasi', '${booking.days} hari'),
        _amountRow(
          'Subtotal bus',
          formatCurrency(booking.unitPrice * booking.days),
        ),
        _amountRow('Biaya tujuan', formatCurrency(booking.destinationFee)),
        pw.Divider(color: PdfColors.grey400),
        _amountRow('Total pesanan', formatCurrency(booking.totalPrice)),
        _amountRow(
          'DP ${booking.dpPercentage}%',
          formatCurrency(booking.dpAmount),
        ),
        _amountRow('Sisa pelunasan', formatCurrency(booking.remainingAmount)),
        _amountRow(
          'Sudah dibayar',
          formatCurrency(booking.paidAmount),
          emphasize: true,
        ),
      ],
    ),
  );
}

pw.Widget _paymentSection({
  required Booking booking,
  required BookingPayment payment,
  required double paymentTotal,
  required PdfColor accent,
}) {
  final paidAt = payment.paidAt ?? payment.verifiedAt;
  final remaining = (booking.totalPrice - paymentTotal).clamp(
    0,
    double.infinity,
  );

  return _section(
    title: 'PEMBAYARAN',
    accent: accent,
    child: pw.Column(
      children: [
        _amountRow('Jenis pembayaran', payment.typeLabel),
        _amountRow('Metode', payment.providerLabel),
        _amountRow('Status', payment.statusLabel),
        if (paidAt != null) _amountRow('Tanggal bayar', formatLongDate(paidAt)),
        if (payment.note != null && payment.note!.isNotEmpty)
          _amountRow('Catatan', payment.note!),
        pw.Divider(color: PdfColors.grey400),
        _amountRow(
          'Jumlah dibayar',
          formatCurrency(payment.amount),
          emphasize: true,
        ),
        _amountRow('Total dibayar', formatCurrency(paymentTotal)),
        _amountRow(
          'Sisa tagihan',
          formatCurrency(remaining),
          emphasize: remaining > 0,
        ),
      ],
    ),
  );
}

pw.Widget _historySection({
  required List<BookingPayment> payments,
  required PdfColor accent,
}) {
  return _section(
    title: 'RIWAYAT PEMBAYARAN DISETUJUI',
    accent: accent,
    child: pw.Column(
      children: [
        pw.Row(
          children: [
            pw.Expanded(flex: 2, child: _tableHeader('Jenis')),
            pw.Expanded(flex: 3, child: _tableHeader('Metode')),
            pw.Expanded(
              flex: 3,
              child: _tableHeader('Tanggal', alignEnd: true),
            ),
            pw.Expanded(flex: 3, child: _tableHeader('Jumlah', alignEnd: true)),
          ],
        ),
        pw.SizedBox(height: 4),
        ...payments.map((item) {
          final date = item.paidAt ?? item.verifiedAt ?? item.createdAt;
          return pw.Padding(
            padding: const pw.EdgeInsets.symmetric(vertical: 3),
            child: pw.Row(
              children: [
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    item.typeLabel,
                    style: const pw.TextStyle(fontSize: 9),
                  ),
                ),
                pw.Expanded(
                  flex: 3,
                  child: pw.Text(
                    item.providerLabel,
                    style: const pw.TextStyle(fontSize: 9),
                  ),
                ),
                pw.Expanded(
                  flex: 3,
                  child: pw.Text(
                    date == null ? '-' : formatShortDate(date),
                    textAlign: pw.TextAlign.right,
                    style: const pw.TextStyle(fontSize: 9),
                  ),
                ),
                pw.Expanded(
                  flex: 3,
                  child: pw.Text(
                    formatCurrency(item.amount),
                    textAlign: pw.TextAlign.right,
                    style: const pw.TextStyle(fontSize: 9),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    ),
  );
}

pw.Widget _bankSection({
  required AppSettings settings,
  required PdfColor accent,
}) {
  final bank = settings.bank;
  if (bank.isEmpty) {
    return pw.SizedBox.shrink();
  }

  final lines = [
    if (bank.name != null && bank.name!.isNotEmpty) bank.name!,
    if (bank.accountNumber != null && bank.accountNumber!.isNotEmpty)
      'No. rekening: ${bank.accountNumber}',
    if (bank.accountName != null && bank.accountName!.isNotEmpty)
      'Atas nama: ${bank.accountName}',
  ];

  return pw.Container(
    padding: const pw.EdgeInsets.all(12),
    decoration: pw.BoxDecoration(
      color: PdfColor.fromInt(0xFFF5F3FF),
      border: pw.Border(left: pw.BorderSide(color: accent, width: 3)),
    ),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'PEMBAYARAN TRANSFER',
          style: pw.TextStyle(
            fontSize: 8,
            fontWeight: pw.FontWeight.bold,
            color: accent,
            letterSpacing: 0.6,
          ),
        ),
        pw.SizedBox(height: 4),
        ...lines.map(
          (line) => pw.Text(line, style: const pw.TextStyle(fontSize: 9)),
        ),
      ],
    ),
  );
}

pw.Widget _section({
  required String title,
  required PdfColor accent,
  required pw.Widget child,
}) {
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Row(
        children: [
          pw.Container(width: 3, height: 12, color: accent),
          pw.SizedBox(width: 6),
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 9,
              fontWeight: pw.FontWeight.bold,
              letterSpacing: 0.6,
              color: PdfColors.grey800,
            ),
          ),
        ],
      ),
      pw.SizedBox(height: 8),
      child,
    ],
  );
}

pw.Widget _amountRow(String label, String value, {bool emphasize = false}) {
  final style = pw.TextStyle(
    fontSize: emphasize ? 10 : 9,
    fontWeight: emphasize ? pw.FontWeight.bold : pw.FontWeight.normal,
  );

  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 2),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(
          label,
          style: emphasize
              ? style
              : const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
        ),
        pw.Text(value, style: style),
      ],
    ),
  );
}

pw.Widget _tableHeader(String text, {bool alignEnd = false}) {
  return pw.Text(
    text,
    textAlign: alignEnd ? pw.TextAlign.right : pw.TextAlign.left,
    style: const pw.TextStyle(
      fontSize: 8,
      color: PdfColors.grey600,
      fontWeight: pw.FontWeight.bold,
    ),
  );
}
