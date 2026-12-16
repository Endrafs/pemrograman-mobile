import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/glassmorphism.dart';
import '../../core/utils/formatters.dart';
import '../../models/booking.dart';
import '../../shared/widgets/glass_back_button.dart';
import '../../state/app_state.dart';
import 'midtrans_simulation_page.dart';
import 'midtrans_snap_page.dart';
import 'invoice_page.dart';
import 'widgets/booking_status_badge.dart';

class BookingDetailPage extends StatefulWidget {
  const BookingDetailPage({
    super.key,
    required this.bookingCode,
    this.initialBooking,
  });

  final String bookingCode;
  final Booking? initialBooking;

  @override
  State<BookingDetailPage> createState() => _BookingDetailPageState();
}

class _BookingDetailPageState extends State<BookingDetailPage> {
  Booking? _booking;
  bool _loading = true;
  bool _processingOnline = false;
  String? _error;

  BookingPayment? get _pendingMidtrans {
    final booking = _booking;
    final type = booking?.nextPaymentType;
    if (booking == null || type == null) {
      return null;
    }
    for (final payment in booking.payments) {
      if (payment.isMidtrans && payment.isUnverified && payment.type == type) {
        return payment;
      }
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _booking = widget.initialBooking;
    _loading = widget.initialBooking == null;
    _load(silent: widget.initialBooking != null);
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final booking = await context
          .read<AppState>()
          .bookingService
          .fetchBooking(widget.bookingCode);
      if (!mounted) {
        return;
      }
      setState(() {
        _booking = booking;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      if (silent && _booking != null) {
        return;
      }
      setState(() {
        _error = error is ApiException
            ? error.message
            : 'Pesanan gagal dimuat.';
        _loading = false;
      });
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickAndUploadProof() async {
    final booking = _booking;
    final type = booking?.nextPaymentType;
    if (booking == null || type == null) {
      return;
    }

    XFile? picked;

    try {
      picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 72,
      );
    } catch (_) {
      if (mounted) {
        _showMessage('Galeri tidak dapat dibuka. Periksa izin penyimpanan.');
      }
      return;
    }

    if (picked == null) {
      return;
    }

    final bytes = await picked.readAsBytes();

    if (bytes.isEmpty) {
      if (mounted) {
        _showMessage('Gagal membaca berkas gambar. Silakan coba lagi.');
      }
      return;
    }

    if (bytes.length > 8 * 1024 * 1024) {
      if (mounted) {
        _showMessage('Ukuran foto masih di atas 8 MB. Pilih foto lain.');
      }
      return;
    }

    if (!mounted) {
      return;
    }

    final fileName = picked.name.isEmpty ? 'bukti-pembayaran.jpg' : picked.name;

    final appState = context.read<AppState>();
    final uploaded = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (_) => _UploadProofSheet(
        fileName: fileName,
        typeLabel: booking.nextPaymentLabel ?? 'Pembayaran',
        amountLabel: formatCurrency(booking.nextPaymentAmount),
        onSubmit: (note) {
          return appState.bookingService.uploadPaymentProof(
            code: booking.code,
            type: type,
            fileName: fileName,
            bytes: bytes,
            note: note,
          );
        },
      ),
    );

    if (uploaded == true && mounted) {
      appState.markBookingChanged();
      _showMessage('Bukti pembayaran terkirim. Menunggu verifikasi admin.');
      await _load(silent: true);
    }
  }

  Future<void> _payOnline() async {
    final booking = _booking;
    final type = booking?.nextPaymentType;
    if (booking == null || type == null || _processingOnline) {
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _processingOnline = true);

    final appState = context.read<AppState>();
    SnapPayment snap;

    try {
      snap = await appState.bookingService.createSnapPayment(
        code: booking.code,
        type: type,
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _processingOnline = false);
      _showMessage(
        error is ApiException
            ? error.message
            : 'Pembayaran online gagal dimulai. Silakan coba lagi.',
      );
      return;
    }

    if (!mounted) {
      return;
    }

    setState(() => _processingOnline = false);
    appState.markBookingChanged();

    if (snap.isSimulation ||
        snap.redirectUrl == null ||
        snap.redirectUrl!.isEmpty) {
      await _openSimulation(snap);
      return;
    }

    // Di Android/iOS halaman Snap dibuka langsung di dalam aplikasi. Di web
    // dan desktop, tautan dibuka di browser karena WebView tidak tersedia.
    final payment = snap.payment;
    final supportsInAppWebView =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);

    if (supportsInAppWebView && payment != null) {
      final result = await Navigator.of(context).push<Booking>(
        MaterialPageRoute(
          builder: (_) => MidtransSnapPage(
            redirectUrl: snap.redirectUrl!,
            paymentLabel: booking.nextPaymentLabel ?? 'Pembayaran',
            onSync: () => appState.bookingService.syncSnapPayment(
              code: booking.code,
              paymentId: payment.id,
            ),
          ),
        ),
      );

      if (!mounted) {
        return;
      }

      appState.markBookingChanged();
      await _load(silent: true);

      if (!mounted) {
        return;
      }

      if (result == null) {
        _showMessage(
          'Pembayaran belum selesai. Transaksi tersimpan dan bisa dilanjutkan nanti.',
        );
      } else if (result.status == 'pending' || result.status == 'cancelled') {
        _showMessage('Status pembayaran: ${result.statusLabel}.');
      } else {
        _showMessage('Pembayaran berhasil dikonfirmasi.');
      }
      return;
    }

    final uri = Uri.tryParse(snap.redirectUrl!);
    if (uri == null) {
      _showMessage('Tautan pembayaran Midtrans tidak valid.');
      return;
    }

    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!mounted) {
      return;
    }

    if (!opened) {
      _showMessage('Tautan pembayaran tidak dapat dibuka di browser.');
      return;
    }

    _showMessage(
      'Selesaikan pembayaran di browser, lalu tekan muat ulang pada halaman ini.',
    );
    await _load(silent: true);
  }

  Future<void> _openSimulation(SnapPayment snap) async {
    final booking = _booking;
    final payment = snap.payment;

    if (booking == null) {
      return;
    }

    if (payment == null || snap.simulation == null) {
      _showMessage('Detail simulasi Midtrans tidak tersedia.');
      return;
    }

    final appState = context.read<AppState>();
    final paid = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => MidtransSimulationPage(
          snap: snap,
          bookingCode: booking.code,
          paymentLabel: booking.nextPaymentLabel ?? 'Pembayaran',
          onSimulate: (paymentId, method) async {
            await appState.bookingService.simulateSnapPayment(
              code: booking.code,
              paymentId: paymentId,
              method: method,
            );
          },
        ),
      ),
    );

    if (!mounted) {
      return;
    }

    if (paid == true) {
      appState.markBookingChanged();
      await _load(silent: true);
      if (mounted) {
        _showMessage('Pembayaran Midtrans simulasi berhasil.');
      }
    }
  }

  Future<void> _cancelBooking() async {
    final booking = _booking;
    if (booking == null) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.card,
        title: const Text(
          'Batalkan pesanan?',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Pesanan yang dibatalkan tidak dapat dikembalikan. Anda perlu membuat pesanan baru untuk tanggal tersebut.',
          style: TextStyle(color: AppColors.muted, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Kembali'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Batalkan Pesanan'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) {
      return;
    }

    final appState = context.read<AppState>();

    try {
      await appState.bookingService.cancelBooking(booking.code);
      appState.markBookingChanged();
      if (mounted) {
        _showMessage('Pesanan dibatalkan.');
        await _load(silent: true);
      }
    } catch (error) {
      if (mounted) {
        _showMessage(
          error is ApiException ? error.message : 'Pesanan gagal dibatalkan.',
        );
      }
    }
  }

  /// Membuka pratinjau invoice untuk pembayaran yang sudah disetujui.
  Future<void> _openInvoice(BookingPayment payment) async {
    final booking = _booking;
    if (booking == null) {
      return;
    }

    final settings = context.read<AppState>().settings;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            InvoicePage(settings: settings, booking: booking, payment: payment),
      ),
    );
  }

  void _showProof(String url) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(20),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: InteractiveViewer(
            child: CachedNetworkImage(
              imageUrl: url,
              fit: BoxFit.contain,
              errorWidget: (context, value, error) => const Padding(
                padding: EdgeInsets.all(32),
                child: Icon(Icons.broken_image_outlined),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final booking = _booking;
    final accent = Theme.of(context).colorScheme.primary;

    return Scaffold(
      backgroundColor: AppColors.black,
      appBar: AppBar(
        titleSpacing: 8,
        leading: const Center(child: GlassBackButton()),
        title: const Text(
          'Detail Pesanan',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () => _load(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: AuroraBackground(accent: accent, child: _buildBody(booking)),
      bottomNavigationBar: booking?.nextPaymentType == null
          ? null
          : _buildUploadBar(context, booking!),
    );
  }

  Widget _buildBody(Booking? booking) {
    if (_loading && booking == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null && booking == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_rounded, size: 44, color: AppColors.muted),
              const SizedBox(height: 14),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => _load(),
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (booking == null) {
      return const SizedBox.shrink();
    }

    return RefreshIndicator(
      onRefresh: () => _load(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          _StatusHeader(booking: booking),
          const SizedBox(height: 18),
          _TripCard(booking: booking),
          const SizedBox(height: 18),
          _SectionCard(
            title: 'Rincian Biaya',
            children: [
              _InfoRow(
                label: 'Tarif per hari',
                value: formatCurrency(booking.unitPrice),
              ),
              _InfoRow(label: 'Durasi', value: '${booking.days} hari'),
              _InfoRow(
                label: 'Biaya tujuan',
                value: formatCurrency(booking.destinationFee),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Divider(),
              ),
              _InfoRow(
                label: 'Total',
                value: formatCurrency(booking.totalPrice),
                emphasize: true,
              ),
              _InfoRow(
                label: 'DP ${booking.dpPercentage}%',
                value: formatCurrency(booking.dpAmount),
              ),
              _InfoRow(
                label: 'Sisa pelunasan',
                value: formatCurrency(booking.remainingAmount),
              ),
              _InfoRow(
                label: 'Sudah dibayar',
                value: formatCurrency(booking.paidAmount),
              ),
            ],
          ),
          if (booking.isFullyPaid)
            Padding(
              padding: EdgeInsets.only(top: 14),
              child: _Banner(
                icon: Icons.verified_rounded,
                color: AppColors.success,
                text: 'Pembayaran lunas. Terima kasih!',
              ),
            ),
          if (booking.approvedPayments.isNotEmpty) ...[
            const SizedBox(height: 18),
            _SectionCard(
              title: 'Invoice',
              children: booking.approvedPayments
                  .map(
                    (payment) => _InvoiceRow(
                      payment: payment,
                      onOpen: () => _openInvoice(payment),
                    ),
                  )
                  .toList(),
            ),
          ],
          if (booking.nextPaymentType != null) ...[
            const SizedBox(height: 18),
            _PaymentInstructionsCard(
              booking: booking,
              pendingMidtrans: _pendingMidtrans,
              processingOnline: _processingOnline,
              onPayOnline: _payOnline,
              onCopy: (value) {
                Clipboard.setData(ClipboardData(text: value));
                _showMessage('Nomor rekening disalin.');
              },
            ),
          ],
          const SizedBox(height: 18),
          _SectionCard(
            title: 'Riwayat Pembayaran',
            children: booking.payments.isEmpty
                ? [
                    Text(
                      'Belum ada bukti pembayaran yang diunggah.',
                      style: TextStyle(color: AppColors.muted, fontSize: 12.5),
                    ),
                  ]
                : booking.payments
                      .map(
                        (payment) => _PaymentRow(
                          payment: payment,
                          onOpenProof: _showProof,
                        ),
                      )
                      .toList(),
          ),
          const SizedBox(height: 18),
          _SectionCard(
            title: 'Riwayat Status',
            children: booking.statusHistories
                .map((history) => _TimelineRow(history: history))
                .toList(),
          ),
          if (booking.canBeCancelled) ...[
            const SizedBox(height: 22),
            OutlinedButton.icon(
              onPressed: _cancelBooking,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.danger,
                side: BorderSide(color: AppColors.danger.withOpacity(0.5)),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.close_rounded, size: 18),
              label: const Text(
                'Batalkan Pesanan',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildUploadBar(BuildContext context, Booking booking) {
    final accent = Theme.of(context).colorScheme.primary;
    final label = booking.nextPaymentLabel ?? 'Pembayaran';

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: LiquidGlass(
        borderRadius: 24,
        blur: 26,
        opacity: 0.10,
        glowColor: accent,
        glowOpacity: 0.18,
        padding: const EdgeInsets.all(10),
        child: SizedBox(
          height: 50,
          child: FilledButton.icon(
            onPressed: _pickAndUploadProof,
            style: FilledButton.styleFrom(
              backgroundColor: accent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
            icon: const Icon(Icons.upload_file_rounded, size: 19),
            label: Text(
              'Unggah Bukti $label • ${formatCurrency(booking.nextPaymentAmount)}',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusHeader extends StatelessWidget {
  const _StatusHeader({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return LiquidGlass(
      borderRadius: 22,
      blur: 20,
      opacity: 0.10,
      tint: Color.lerp(AppColors.card, accent, 0.22) ?? AppColors.card,
      glowColor: accent,
      glowOpacity: 0.20,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  booking.code,
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              BookingStatusBadge(
                status: booking.status,
                label: booking.statusLabel,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Text(
                formatCurrency(booking.totalPrice),
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.6,
                ),
              ),
              const Spacer(),
              Text(
                '${booking.days} hari • ${formatShortDate(booking.startDate)}',
                style: TextStyle(color: AppColors.muted, fontSize: 11.5),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TripCard extends StatelessWidget {
  const _TripCard({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final bus = booking.bus;

    return LiquidGlass(
      borderRadius: 20,
      blur: 16,
      opacity: 0.07,
      shadow: false,
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  width: 86,
                  height: 68,
                  child:
                      (bus?.primaryPhotoUrl == null ||
                          bus!.primaryPhotoUrl!.isEmpty)
                      ? Container(
                          color: AppColors.cardAlt,
                          child: Icon(
                            Icons.directions_bus_filled_rounded,
                            color: AppColors.muted,
                          ),
                        )
                      : CachedNetworkImage(
                          imageUrl: bus.primaryPhotoUrl!,
                          fit: BoxFit.cover,
                        ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bus?.name ?? 'PO Bus',
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      booking.destination?.name ?? 'Tanpa tujuan tambahan',
                      style: TextStyle(color: AppColors.muted, fontSize: 11.5),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${formatLongDate(booking.startDate)} — ${formatLongDate(booking.endDate)}',
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(),
          ),
          _InfoRow(label: 'Titik jemput', value: booking.pickupPoint),
          if (booking.notes != null && booking.notes!.isNotEmpty) ...[
            const SizedBox(height: 8),
            _InfoRow(label: 'Catatan', value: booking.notes!),
          ],
        ],
      ),
    );
  }
}

class _PaymentInstructionsCard extends StatelessWidget {
  const _PaymentInstructionsCard({
    required this.booking,
    required this.pendingMidtrans,
    required this.processingOnline,
    required this.onPayOnline,
    required this.onCopy,
  });

  final Booking booking;
  final BookingPayment? pendingMidtrans;
  final bool processingOnline;
  final VoidCallback onPayOnline;
  final ValueChanged<String> onCopy;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final instructions = booking.paymentInstructions;
    final label = booking.nextPaymentLabel ?? 'Pembayaran';
    final accountNumber = instructions.bank.accountNumber;

    return LiquidGlass(
      borderRadius: 20,
      blur: 18,
      opacity: 0.07,
      tint: Color.lerp(AppColors.card, accent, 0.10) ?? AppColors.card,
      glowColor: accent,
      glowOpacity: 0.12,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.account_balance_rounded, size: 18, color: accent),
              const SizedBox(width: 8),
              Text(
                'Instruksi Pembayaran $label',
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            formatCurrency(booking.nextPaymentAmount),
            style: TextStyle(
              color: accent,
              fontSize: 26,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 12),
          _InstructionRow(label: 'Bank', value: instructions.bank.name ?? '-'),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _InstructionRow(
                  label: 'Nomor rekening',
                  value: accountNumber ?? '-',
                ),
              ),
              if (accountNumber != null && accountNumber.isNotEmpty)
                IconButton(
                  tooltip: 'Salin nomor rekening',
                  onPressed: () => onCopy(accountNumber),
                  icon: Icon(
                    Icons.copy_rounded,
                    size: 16,
                    color: AppColors.muted,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          _InstructionRow(
            label: 'Atas nama',
            value: instructions.bank.accountName ?? '-',
          ),
          const SizedBox(height: 14),
          Text(
            booking.nextPaymentType == 'dp'
                ? 'Transfer sesuai nominal DP, lalu unggah bukti transfer. Pesanan diproses setelah admin memverifikasi.'
                : 'Transfer sisa pelunasan, lalu unggah bukti transfer. Pastikan pesanan sudah dikonfirmasi admin.',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 11.5,
              height: 1.5,
            ),
          ),
          if (pendingMidtrans != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: accent.withOpacity(0.10),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: accent.withOpacity(0.28)),
              ),
              child: Row(
                children: [
                  Icon(Icons.schedule_rounded, size: 16, color: accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Transaksi online ${pendingMidtrans!.amountLabel} sedang '
                      'menunggu pembayaran. Lanjutkan transaksi atau unggah '
                      'bukti transfer manual.',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              onPressed: processingOnline ? null : onPayOnline,
              style: OutlinedButton.styleFrom(
                foregroundColor: accent,
                side: BorderSide(color: accent.withOpacity(0.55)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: processingOnline
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.credit_card_rounded, size: 19),
              label: Text(
                pendingMidtrans == null
                    ? 'Bayar Online • Midtrans Sandbox'
                    : 'Lanjutkan Pembayaran Online',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Pembayaran otomatis terverifikasi setelah Midtrans mengirim notifikasi.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted, fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class _InstructionRow extends StatelessWidget {
  const _InstructionRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: AppColors.muted, fontSize: 10.5)),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: AppColors.text,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _InvoiceRow extends StatelessWidget {
  const _InvoiceRow({required this.payment, required this.onOpen});

  final BookingPayment payment;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final isSettlement = payment.isSettlement;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: accent.withOpacity(0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isSettlement
                  ? Icons.task_alt_rounded
                  : Icons.receipt_long_rounded,
              size: 20,
              color: accent,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isSettlement ? 'Invoice Pelunasan' : 'Invoice DP',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${payment.amountLabel} • ${payment.statusLabel}',
                  style: TextStyle(color: AppColors.muted, fontSize: 10.5),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: onOpen,
            style: OutlinedButton.styleFrom(
              foregroundColor: accent,
              side: BorderSide(color: accent.withOpacity(0.5)),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: const Icon(Icons.print_rounded, size: 16),
            label: const Text(
              'Cetak',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentRow extends StatelessWidget {
  const _PaymentRow({required this.payment, required this.onOpenProof});

  final BookingPayment payment;
  final ValueChanged<String> onOpenProof;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (payment.proofUrl != null)
            GestureDetector(
              onTap: () => onOpenProof(payment.proofUrl!),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 56,
                  height: 56,
                  child: CachedNetworkImage(
                    imageUrl: payment.proofUrl!,
                    fit: BoxFit.cover,
                    errorWidget: (context, value, error) => Container(
                      color: AppColors.cardAlt,
                      child: Icon(
                        Icons.broken_image_outlined,
                        size: 20,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                ),
              ),
            )
          else
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.cardAlt,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                payment.isMidtrans
                    ? Icons.credit_card_rounded
                    : Icons.receipt_long_outlined,
                size: 20,
                color: payment.isMidtrans
                    ? Theme.of(context).colorScheme.primary
                    : AppColors.muted,
              ),
            ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${payment.typeLabel} • ${payment.amountLabel}',
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    BookingStatusBadge(
                      status: payment.status,
                      label: payment.statusLabel,
                      compact: true,
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  payment.isMidtrans
                      ? 'Midtrans • ${payment.statusLabel}'
                      : 'Transfer manual',
                  style: TextStyle(
                    color: payment.isMidtrans
                        ? Theme.of(context).colorScheme.primary
                        : AppColors.muted,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (payment.note != null && payment.note!.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    payment.note!,
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 11,
                      height: 1.4,
                    ),
                  ),
                ],
                if (payment.createdAt != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    formatShortDate(payment.createdAt!),
                    style: TextStyle(color: AppColors.muted, fontSize: 10.5),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.history});

  final BookingStatusEntry history;

  @override
  Widget build(BuildContext context) {
    final color = BookingStatusBadge.colorFor(history.status);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: color.withOpacity(0.4), blurRadius: 6),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  history.statusLabel,
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (history.note != null && history.note!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    history.note!,
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 11,
                      height: 1.45,
                    ),
                  ),
                ],
                if (history.createdAt != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    formatShortDate(history.createdAt!),
                    style: TextStyle(color: AppColors.muted, fontSize: 10.5),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LiquidGlass(
      borderRadius: 20,
      blur: 14,
      opacity: 0.06,
      shadow: false,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: AppColors.text,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 118,
            child: Text(
              label,
              style: TextStyle(color: AppColors.muted, fontSize: 11.5),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: AppColors.text,
                fontSize: emphasize ? 13.5 : 11.5,
                fontWeight: emphasize ? FontWeight.w700 : FontWeight.w600,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.icon, required this.color, required this.text});

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _UploadProofSheet extends StatefulWidget {
  const _UploadProofSheet({
    required this.fileName,
    required this.typeLabel,
    required this.amountLabel,
    required this.onSubmit,
  });

  final String fileName;
  final String typeLabel;
  final String amountLabel;
  final Future<Booking> Function(String note) onSubmit;

  @override
  State<_UploadProofSheet> createState() => _UploadProofSheetState();
}

class _UploadProofSheetState extends State<_UploadProofSheet> {
  final _noteController = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      await widget.onSubmit(_noteController.text);
      if (mounted) {
        setState(() => _submitting = false);
        Navigator.of(context).pop(true);
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _error = error is ApiException
              ? error.message
              : 'Bukti gagal diunggah.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        20,
        24,
        24 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Unggah Bukti ${widget.typeLabel}',
            style: TextStyle(
              color: AppColors.text,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Nominal ${widget.amountLabel}',
            style: TextStyle(
              color: accent,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.cardAlt,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Icon(Icons.image_outlined, size: 18, color: accent),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.fileName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: AppColors.text, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _noteController,
            maxLines: 2,
            maxLength: 500,
            decoration: const InputDecoration(
              labelText: 'Catatan (opsional)',
              hintText: 'Contoh: transfer dari BCA a.n. Rian',
              counterText: '',
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: TextStyle(
                color: AppColors.danger,
                fontSize: 11.5,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              onPressed: _submitting ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _submitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Kirim Bukti',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
