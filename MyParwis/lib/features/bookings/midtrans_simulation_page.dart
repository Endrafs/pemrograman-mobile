import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/network/api_exception.dart';
import '../../core/utils/formatters.dart';
import '../../models/booking.dart';
import '../../models/midtrans_simulation.dart';

/// Halaman tiruan Midtrans Snap untuk mode simulasi.
///
/// Tampil seperti halaman pembayaran Midtrans: ringkasan pesanan, pilihan
/// metode (QRIS, BCA Virtual Account, GoPay), QR/VA yang bisa disalin, dan
/// countdown. Tombol bayar benar-benar memanggil endpoint simulasi backend,
/// sehingga status pesanan berubah seperti pembayaran sungguhan.
class MidtransSimulationPage extends StatefulWidget {
  const MidtransSimulationPage({
    super.key,
    required this.snap,
    required this.bookingCode,
    required this.paymentLabel,
    required this.onSimulate,
  });

  final SnapPayment snap;
  final String bookingCode;
  final String paymentLabel;
  final Future<void> Function(int paymentId, String method) onSimulate;

  @override
  State<MidtransSimulationPage> createState() => _MidtransSimulationPageState();
}

class _MidtransSimulationPageState extends State<MidtransSimulationPage> {
  static const Color _blue = Color(0xFF0B5ED7);
  static const Color _ink = Color(0xFF0F172A);
  static const Color _muted = Color(0xFF64748B);
  static const Color _line = Color(0xFFE2E8F0);
  static const Color _surface = Color(0xFFF1F5F9);

  late final MidtransSimulation? _simulation;
  late final BookingPayment? _payment;
  MidtransSimMethod? _selected;
  Timer? _timer;
  Duration _remaining = Duration.zero;
  bool _processing = false;
  bool _paid = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _simulation = widget.snap.simulation;
    _payment = widget.snap.payment;

    final methods = _simulation?.methods ?? const <MidtransSimMethod>[];
    if (methods.isNotEmpty) {
      _selected = methods.first;
    }

    final expiresAt =
        _simulation?.expiresAt ?? DateTime.now().add(const Duration(hours: 24));
    _remaining = expiresAt.difference(DateTime.now());
    if (_remaining.isNegative) {
      _remaining = Duration.zero;
    }

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) {
        return;
      }
      final left = expiresAt.difference(DateTime.now());
      setState(() {
        _remaining = left.isNegative ? Duration.zero : left;
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _countdown {
    if (_remaining.inSeconds <= 0) {
      return 'Kedaluwarsa';
    }
    final hours = _remaining.inHours.toString().padLeft(2, '0');
    final minutes = _remaining.inMinutes
        .remainder(60)
        .toString()
        .padLeft(2, '0');
    final seconds = _remaining.inSeconds
        .remainder(60)
        .toString()
        .padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  Future<void> _copy(String value, String label) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('$label disalin.'),
        ),
      );
  }

  Future<void> _simulate() async {
    final payment = _payment;
    final method = _selected;

    if (payment == null ||
        method == null ||
        _processing ||
        _remaining.inSeconds <= 0) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text(
          'Konfirmasi pembayaran',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Pembayaran ${_simulation?.grossAmountLabel ?? ''} dengan '
          '${method.label} akan ditandai berhasil.\n\n'
          'Ini mode simulasi, jadi tidak ada dana yang benar-benar ditagih.',
          style: const TextStyle(color: _muted, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('simulation_confirm_pay'),
            style: FilledButton.styleFrom(backgroundColor: _blue),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Ya, Bayar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) {
      return;
    }

    setState(() {
      _processing = true;
      _error = null;
    });

    try {
      await widget.onSimulate(payment.id, method.id);
      if (!mounted) {
        return;
      }
      setState(() {
        _processing = false;
        _paid = true;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _processing = false;
        _error = error is ApiException
            ? error.message
            : 'Simulasi pembayaran gagal diproses. Silakan coba lagi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final simulation = _simulation;
    final payment = _payment;

    return Theme(
      data: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: ColorScheme.fromSeed(seedColor: _blue),
        scaffoldBackgroundColor: _surface,
        fontFamily: 'Plus Jakarta Sans',
      ),
      child: simulation == null || payment == null
          ? _invalidScreen()
          : _paid
          ? _successScreen(simulation)
          : _paymentScreen(simulation, payment),
    );
  }

  Widget _invalidScreen() {
    return Scaffold(
      appBar: _appBar(),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.receipt_long_outlined, size: 46, color: _muted),
              const SizedBox(height: 12),
              const Text(
                'Detail simulasi tidak tersedia.',
                style: TextStyle(
                  color: _ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Tutup halaman ini lalu buka kembali pembayaran online.',
                textAlign: TextAlign.center,
                style: TextStyle(color: _muted, height: 1.5),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Kembali'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _paymentScreen(MidtransSimulation simulation, BookingPayment payment) {
    final selected = _selected;

    return Scaffold(
      appBar: _appBar(),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                _amountCard(simulation, payment),
                const SizedBox(height: 16),
                const Text(
                  'Pilih metode pembayaran',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                for (final method in simulation.methods) _methodTile(method),
                if (selected != null) ...[
                  const SizedBox(height: 14),
                  _detailCard(selected, simulation),
                  const SizedBox(height: 14),
                  _instructionsCard(selected),
                ],
                const SizedBox(height: 14),
                _disclaimer(),
              ],
            ),
          ),
          _bottomBar(simulation),
        ],
      ),
    );
  }

  PreferredSizeWidget _appBar() {
    return AppBar(
      backgroundColor: Colors.white,
      foregroundColor: _ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.white,
      titleSpacing: 0,
      title: Row(
        children: [
          const Text(
            'midtrans',
            style: TextStyle(
              color: _blue,
              fontSize: 21,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.7,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7E6),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFFFDE68A)),
            ),
            child: const Text(
              'SIMULASI',
              style: TextStyle(
                color: Color(0xFFB45309),
                fontSize: 8.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
              ),
            ),
          ),
        ],
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(height: 1, color: _line),
      ),
    );
  }

  Widget _amountCard(MidtransSimulation simulation, BookingPayment payment) {
    final amountLabel = simulation.grossAmountLabel.isNotEmpty
        ? simulation.grossAmountLabel
        : formatCurrency(payment.amount);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _blue.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.directions_bus_filled_rounded,
                  color: _blue,
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      simulation.merchantName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      widget.paymentLabel,
                      style: const TextStyle(color: _muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Menunggu Pembayaran',
                  style: TextStyle(
                    color: Color(0xFFB45309),
                    fontSize: 8.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Total pembayaran',
            style: TextStyle(color: _muted, fontSize: 11),
          ),
          const SizedBox(height: 2),
          Text(
            amountLabel,
            style: const TextStyle(
              color: _ink,
              fontSize: 29,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.9,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.schedule_rounded, size: 14, color: _muted),
              const SizedBox(width: 5),
              Text(
                'Selesaikan dalam $_countdown',
                style: const TextStyle(
                  color: _muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              const Icon(Icons.lock_outline_rounded, size: 13, color: _muted),
              const SizedBox(width: 3),
              const Text(
                'Aman',
                style: TextStyle(color: _muted, fontSize: 10.5),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Order ID: ${simulation.orderId}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _muted,
              fontSize: 10,
              fontFamily: 'monospace',
            ),
          ),
        ],
      ),
    );
  }

  Widget _methodTile(MidtransSimMethod method) {
    final selected = method.id == _selected?.id;
    final color = _methodColor(method);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: selected ? _blue : _line,
          width: selected ? 1.6 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: _processing || _paid
            ? null
            : () => setState(() => _selected = method),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(_methodIcon(method), color: color, size: 20),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            method.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _ink,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (method.badge != null) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.10),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              method.badge!,
                              style: TextStyle(
                                color: color,
                                fontSize: 8,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      method.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 10.5,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected ? _blue : const Color(0xFFCBD5E1),
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailCard(MidtransSimMethod method, MidtransSimulation simulation) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Detail pembayaran',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  method.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    color: _methodColor(method),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (method.hasQr) ...[
            Center(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _line),
                ),
                child: CustomPaint(
                  size: const Size.square(178),
                  painter: _FakeQrPainter(method.qrString!),
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Center(
              child: Text(
                'Scan QR dengan aplikasi pembayaran apa pun',
                textAlign: TextAlign.center,
                style: TextStyle(color: _muted, fontSize: 10.5, height: 1.4),
              ),
            ),
          ] else if (method.hasVa) ...[
            Text(
              '${method.bank ?? 'Bank'} Virtual Account',
              style: const TextStyle(color: _muted, fontSize: 11),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
              decoration: BoxDecoration(
                color: _surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _line),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      method.vaNumber!,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.6,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                  IconButton(
                    key: const Key('simulation_copy_va'),
                    tooltip: 'Salin nomor VA',
                    onPressed: () => _copy(method.vaNumber!, 'Nomor VA'),
                    icon: const Icon(
                      Icons.copy_rounded,
                      color: _blue,
                      size: 19,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'a.n. ${simulation.merchantName}',
              style: const TextStyle(color: _muted, fontSize: 10.5),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.receipt_long_outlined, size: 13, color: _muted),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  'Order ID: ${simulation.orderId}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 9.5,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _instructionsCard(MidtransSimMethod method) {
    final steps = method.hasVa
        ? const [
            'Buka aplikasi m-banking dan pilih Transfer.',
            'Pilih menu Virtual Account lalu masukkan nomor VA.',
            'Masukkan nominal tepat sesuai total pembayaran.',
            'Pembayaran otomatis terverifikasi setelah dikonfirmasi.',
          ]
        : const [
            'Buka aplikasi e-wallet atau m-banking.',
            'Pilih menu Scan QR dan arahkan ke kode di atas.',
            'Periksa nama merchant dan nominal pembayaran.',
            'Konfirmasi pembayaran, status akan diperbarui otomatis.',
          ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Cara pembayaran',
            style: TextStyle(
              color: _ink,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          for (var index = 0; index < steps.length; index++) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 20,
                  height: 20,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: Color(0xFFEFF6FF),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${index + 1}',
                    style: const TextStyle(
                      color: _blue,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    steps[index],
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 10.5,
                      height: 1.55,
                    ),
                  ),
                ),
              ],
            ),
            if (index != steps.length - 1) const SizedBox(height: 9),
          ],
        ],
      ),
    );
  }

  Widget _disclaimer() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 16, color: Color(0xFFB45309)),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Mode simulasi Midtrans: tidak ada dana yang ditagih. '
              'Isi MIDTRANS_SERVER_KEY dan MIDTRANS_CLIENT_KEY di backend/.env '
              'untuk memakai Snap sandbox yang sebenarnya.',
              style: TextStyle(
                color: Color(0xFF92400E),
                fontSize: 10,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bottomBar(MidtransSimulation simulation) {
    final expired = _remaining.inSeconds <= 0;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: _line)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_error != null) ...[
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFECACA)),
                  ),
                  child: Text(
                    _error!,
                    style: const TextStyle(
                      color: Color(0xFFB91C1C),
                      fontSize: 10.5,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  key: const Key('simulation_pay_button'),
                  style: FilledButton.styleFrom(
                    backgroundColor: _blue,
                    disabledBackgroundColor: const Color(0xFFCBD5E1),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  onPressed: _processing || expired ? null : _simulate,
                  child: _processing
                      ? const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(width: 10),
                            Text(
                              'Memproses pembayaran...',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        )
                      : Text(
                          expired
                              ? 'Transaksi Kedaluwarsa'
                              : 'Simulasikan Pembayaran • ${simulation.grossAmountLabel}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 7),
              const Text(
                'Klik tombol di atas untuk menandai pembayaran berhasil.',
                textAlign: TextAlign.center,
                style: TextStyle(color: _muted, fontSize: 9.5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _successScreen(MidtransSimulation simulation) {
    final method = _selected?.label ?? 'Midtrans';

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 86,
                  height: 86,
                  decoration: const BoxDecoration(
                    color: Color(0xFFDCFCE7),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: Color(0xFF16A34A),
                    size: 50,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Pembayaran Berhasil',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${simulation.grossAmountLabel} telah dibayar melalui $method.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Order ID: ${simulation.orderId}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 10,
                    fontFamily: 'monospace',
                  ),
                ),
                const SizedBox(height: 26),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: FilledButton(
                    key: const Key('simulation_back_button'),
                    style: FilledButton.styleFrom(
                      backgroundColor: _blue,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => Navigator.of(context).pop(true),
                    child: const Text(
                      'Kembali ke Pesanan',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color _methodColor(MidtransSimMethod method) {
    switch (method.id) {
      case 'qris':
        return const Color(0xFF0B5ED7);
      case 'bca_va':
        return const Color(0xFF1E40AF);
      case 'gopay':
        return const Color(0xFF00AA13);
      default:
        return const Color(0xFF0B5ED7);
    }
  }

  IconData _methodIcon(MidtransSimMethod method) {
    switch (method.id) {
      case 'qris':
        return Icons.qr_code_2_rounded;
      case 'bca_va':
        return Icons.account_balance_rounded;
      case 'gopay':
        return Icons.account_balance_wallet_rounded;
      default:
        return Icons.payments_rounded;
    }
  }
}

/// QR dekoratif deterministik. Bukan QR pembayaran valid; hanya untuk
/// menampilkan halaman simulasi yang terlihat seperti Snap asli.
class _FakeQrPainter extends CustomPainter {
  _FakeQrPainter(this.data);

  final String data;

  static const int _modules = 25;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / _modules;
    final paint = Paint()..color = const Color(0xFF0F172A);
    final seed = _hash(data);

    for (var y = 0; y < _modules; y++) {
      for (var x = 0; x < _modules; x++) {
        final dark = _isInFinder(x, y)
            ? _finderIsDark(x, y)
            : (x == 6 || y == 6)
            ? (x + y) % 2 == 0
            : ((seed ^ (x * 0x9E3779B1) ^ (y * 0x85EBCA77)) & 1) == 0;

        if (!dark) {
          continue;
        }

        canvas.drawRect(
          Rect.fromLTWH(x * cell, y * cell, cell + 0.4, cell + 0.4),
          paint,
        );
      }
    }
  }

  bool _isInFinder(int x, int y) {
    return (x < 7 && y < 7) ||
        (x >= _modules - 7 && y < 7) ||
        (x < 7 && y >= _modules - 7);
  }

  bool _finderIsDark(int x, int y) {
    final lx = x < 7 ? x : x - (_modules - 7);
    final ly = y < 7 ? y : y - (_modules - 7);
    final border = lx == 0 || lx == 6 || ly == 0 || ly == 6;
    final center = lx >= 2 && lx <= 4 && ly >= 2 && ly <= 4;
    return border || center;
  }

  int _hash(String value) {
    var hash = 0x811C9DC5;
    for (final code in value.codeUnits) {
      hash ^= code;
      hash = (hash * 0x01000193) & 0x7FFFFFFF;
    }
    return hash;
  }

  @override
  bool shouldRepaint(_FakeQrPainter oldDelegate) => oldDelegate.data != data;
}
