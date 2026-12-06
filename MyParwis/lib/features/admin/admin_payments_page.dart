import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/admin.dart';
import '../../state/app_state.dart';
import 'widgets/admin_widgets.dart';

class AdminPaymentsTab extends StatefulWidget {
  const AdminPaymentsTab({
    super.key,
    required this.refresh,
    required this.onChanged,
  });

  final Listenable refresh;
  final VoidCallback onChanged;

  @override
  State<AdminPaymentsTab> createState() => _AdminPaymentsTabState();
}

class _AdminPaymentsTabState extends State<AdminPaymentsTab> {
  static const _filters = <AdminFilter>[
    AdminFilter(label: 'Menunggu', value: 'unverified'),
    AdminFilter(label: 'Disetujui', value: 'approved'),
    AdminFilter(label: 'Ditolak', value: 'rejected'),
    AdminFilter(label: 'Semua', value: 'all'),
  ];

  final TextEditingController _searchController = TextEditingController();

  List<AdminPayment> _payments = const [];
  bool _loading = true;
  String? _error;
  String _filter = 'unverified';
  String _query = '';

  @override
  void initState() {
    super.initState();
    widget.refresh.addListener(_onRefresh);
    _load();
  }

  @override
  void dispose() {
    widget.refresh.removeListener(_onRefresh);
    _searchController.dispose();
    super.dispose();
  }

  void _onRefresh() {
    if (mounted) {
      _load(silent: true);
    }
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final payments =
          await context.read<AppState>().adminService.fetchPayments();
      if (!mounted) {
        return;
      }
      setState(() {
        _payments = payments;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      if (silent && _payments.isNotEmpty) {
        return;
      }
      setState(() {
        _loading = false;
        _error = error is ApiException
            ? error.message
            : 'Daftar pembayaran gagal dimuat.';
      });
    }
  }

  List<AdminPayment> get _visiblePayments {
    final query = _query.trim().toLowerCase();

    return _payments.where((payment) {
      final matchesFilter = _filter == 'all' || payment.status == _filter;
      if (!matchesFilter) {
        return false;
      }

      if (query.isEmpty) {
        return true;
      }

      final haystack = [
        payment.booking?.code ?? '',
        payment.booking?.customer?.name ?? '',
        payment.typeLabel,
        payment.statusLabel,
      ].join(' ').toLowerCase();

      return haystack.contains(query);
    }).toList();
  }

  int _countFor(String status) {
    if (status == 'all') {
      return _payments.length;
    }
    return _payments.where((payment) => payment.status == status).length;
  }

  Future<void> _openDetail(AdminPayment payment) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.card,
      builder: (context) => AdminPaymentSheet(
        payment: payment,
        onChanged: widget.onChanged,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _payments.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null && _payments.isEmpty) {
      return AdminErrorPanel(message: _error!, onRetry: () => _load());
    }

    final visible = _visiblePayments;
    final waiting = _countFor('unverified');

    return RefreshIndicator(
      onRefresh: () => _load(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 128),
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Verifikasi Pembayaran',
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${_payments.length} pembayaran terdaftar',
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 10.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _PaymentSummary(
                  icon: Icons.hourglass_top_rounded,
                  label: 'Menunggu',
                  value: '$waiting',
                  color: AppColors.warning,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _PaymentSummary(
                  icon: Icons.verified_rounded,
                  label: 'Disetujui',
                  value: '${_countFor('approved')}',
                  color: AppColors.success,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _PaymentSummary(
                  icon: Icons.cancel_rounded,
                  label: 'Ditolak',
                  value: '${_countFor('rejected')}',
                  color: AppColors.danger,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          AdminSearchField(
            controller: _searchController,
            hint: 'Cari kode pesanan atau pelanggan',
            onChanged: (value) => setState(() => _query = value),
            onClear: () {
              _searchController.clear();
              setState(() => _query = '');
            },
          ),
          const SizedBox(height: 12),
          AdminFilterBar(
            filters: _filters,
            selected: _filter,
            onSelected: (value) => setState(() => _filter = value),
          ),
          const SizedBox(height: 14),
          AdminSectionTitle(
            title: '${visible.length} pembayaran',
            caption: 'Ketuk untuk memeriksa bukti dan memverifikasi',
          ),
          const SizedBox(height: 10),
          if (visible.isEmpty)
            const AdminEmptyPanel(
              icon: Icons.account_balance_wallet_outlined,
              title: 'Tidak ada pembayaran',
              message:
                  'Belum ada pembayaran yang cocok dengan pencarian atau filter ini.',
            )
          else
            ...visible.asMap().entries.map(
                  (entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: AdminReveal(
                      delay: (entry.key * 45).clamp(0, 270),
                      offset: 10,
                      child: _AdminPaymentCard(
                        payment: entry.value,
                        onTap: () => _openDetail(entry.value),
                      ),
                    ),
                  ),
                ),
        ],
      ),
    );
  }
}

class _PaymentSummary extends StatelessWidget {
  const _PaymentSummary({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 9.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminPaymentCard extends StatelessWidget {
  const _AdminPaymentCard({required this.payment, required this.onTap});

  final AdminPayment payment;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final statusColor = switch (payment.status) {
      'approved' => AppColors.success,
      'rejected' => AppColors.danger,
      _ => AppColors.warning,
    };

    return AdminGlassCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  payment.type == 'dp'
                      ? Icons.payments_rounded
                      : Icons.account_balance_wallet_rounded,
                  size: 19,
                  color: statusColor,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      payment.booking?.customer?.name ?? 'Pelanggan',
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${payment.booking?.code ?? '-'} • ${payment.typeLabel}',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
              AdminStatusPill(
                status: payment.status,
                label: payment.statusLabel,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                formatCurrency(payment.amount),
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              if (payment.createdAt != null)
                Text(
                  formatShortDate(payment.createdAt!),
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 10.5,
                  ),
                ),
              const SizedBox(width: 8),
              AdminPillAction(
                label: payment.isUnverified ? 'Periksa' : 'Lihat',
                color: statusColor,
                onTap: onTap,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class AdminPaymentSheet extends StatefulWidget {
  const AdminPaymentSheet({
    super.key,
    required this.payment,
    required this.onChanged,
  });

  final AdminPayment payment;
  final VoidCallback onChanged;

  @override
  State<AdminPaymentSheet> createState() => _AdminPaymentSheetState();
}

class _AdminPaymentSheetState extends State<AdminPaymentSheet> {
  late AdminPayment _payment = widget.payment;
  bool _busy = false;

  Future<void> _approve() async {
    final ok = await confirmAdminAction(
      context,
      title: 'Setujui pembayaran',
      message:
          'Pembayaran ${_payment.typeLabel} sebesar ${formatCurrency(_payment.amount)} akan disetujui. Status pesanan akan diperbarui otomatis.',
      confirmLabel: 'Setujui',
    );
    if (!ok || !mounted) {
      return;
    }

    await _process(
      () => context.read<AppState>().adminService.approvePayment(_payment.id),
      'Pembayaran disetujui.',
    );
  }

  Future<void> _reject() async {
    final note = await showDialog<String>(
      context: context,
      builder: (context) => const _RejectPaymentDialog(),
    );
    if (note == null || note.trim().isEmpty || !mounted) {
      return;
    }

    await _process(
      () => context
          .read<AppState>()
          .adminService
          .rejectPayment(_payment.id, note.trim()),
      'Pembayaran ditolak.',
    );
  }

  Future<void> _process(
    Future<AdminPayment> Function() action,
    String success,
  ) async {
    setState(() => _busy = true);
    try {
      final updated = await action();
      if (!mounted) {
        return;
      }
      setState(() {
        _payment = updated;
        _busy = false;
      });
      widget.onChanged();
      showAdminMessage(context, success);
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _busy = false);
      showAdminMessage(
        context,
        error is ApiException ? error.message : 'Aksi gagal diproses.',
        isError: true,
      );
    }
  }

  void _previewProof() {
    final url = _payment.proofUrl;
    if (url == null || url.isEmpty) {
      return;
    }

    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(12),
        child: Stack(
          children: [
            InteractiveViewer(
              minScale: 1,
              maxScale: 4,
              child: CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.contain,
                placeholder: (context, url) => const SizedBox(
                  height: 240,
                  child: Center(child: CircularProgressIndicator()),
                ),
                errorWidget: (context, url, error) => const SizedBox(
                  height: 240,
                  child: Center(
                    child: Text(
                      'Bukti pembayaran tidak dapat dimuat.',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 4,
              right: 4,
              child: IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final proofUrl = _payment.proofUrl;

    return FractionallySizedBox(
      heightFactor: 0.92,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 12, 6),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_payment.typeLabel} • ${_payment.booking?.code ?? '-'}',
                        style: const TextStyle(
                          color: AppColors.text,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _payment.booking?.customer?.name ?? 'Pelanggan',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                AdminStatusPill(
                  status: _payment.status,
                  label: _payment.statusLabel,
                ),
                IconButton(
                  tooltip: 'Tutup',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              children: [
                GestureDetector(
                  onTap: proofUrl == null || proofUrl.isEmpty
                      ? null
                      : _previewProof,
                  child: Container(
                    height: 250,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppColors.black,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: proofUrl == null || proofUrl.isEmpty
                        ? const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.receipt_long_outlined,
                                size: 36,
                                color: AppColors.muted,
                              ),
                              SizedBox(height: 8),
                              Text(
                                'Bukti pembayaran tidak tersedia',
                                style: TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          )
                        : CachedNetworkImage(
                            imageUrl: proofUrl,
                            fit: BoxFit.contain,
                            placeholder: (context, url) => const Center(
                              child: CircularProgressIndicator(),
                            ),
                            errorWidget: (context, url, error) => const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.broken_image_outlined,
                                  size: 36,
                                  color: AppColors.muted,
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'Bukti pembayaran gagal dimuat',
                                  style: TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ),
                ),
                if (proofUrl != null && proofUrl.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  const Text(
                    'Ketuk gambar untuk memperbesar.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted, fontSize: 10),
                  ),
                ],
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.cardAlt,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      AdminInfoRow(
                        label: 'Jumlah',
                        value: formatCurrency(_payment.amount),
                      ),
                      AdminInfoRow(
                        label: 'Jenis',
                        value: _payment.typeLabel,
                      ),
                      AdminInfoRow(
                        label: 'Total pesanan',
                        value: formatCurrency(
                          _payment.booking?.totalPrice ?? 0,
                        ),
                      ),
                      AdminInfoRow(
                        label: 'Armada',
                        value: _payment.booking?.busName ?? '-',
                      ),
                      AdminInfoRow(
                        label: 'Status pesanan',
                        value: _payment.booking?.statusLabel ?? '-',
                      ),
                      if (_payment.createdAt != null)
                        AdminInfoRow(
                          label: 'Diunggah',
                          value: formatShortDate(_payment.createdAt!),
                        ),
                      if (_payment.verifiedAt != null)
                        AdminInfoRow(
                          label: 'Diverifikasi',
                          value: formatShortDate(_payment.verifiedAt!),
                        ),
                    ],
                  ),
                ),
                if ((_payment.note ?? '').isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: (_payment.isRejected
                              ? AppColors.danger
                              : AppColors.warning)
                          .withOpacity(0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: (_payment.isRejected
                                ? AppColors.danger
                                : AppColors.warning)
                            .withOpacity(0.25),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _payment.isRejected
                              ? 'Catatan penolakan'
                              : 'Catatan pembayaran',
                          style: TextStyle(
                            color: _payment.isRejected
                                ? AppColors.danger
                                : AppColors.warning,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _payment.note!,
                          style: const TextStyle(
                            color: AppColors.text,
                            fontSize: 12,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (_payment.isUnverified) ...[
            const Divider(),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
                child: _busy
                    ? const SizedBox(
                        height: 48,
                        child: Center(child: CircularProgressIndicator()),
                      )
                    : Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _reject,
                              icon: const Icon(Icons.close_rounded, size: 18),
                              label: const Text('Tolak'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.danger,
                                side: BorderSide(
                                  color: AppColors.danger.withOpacity(0.5),
                                ),
                                minimumSize: const Size(0, 48),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: FilledButton.icon(
                              onPressed: _approve,
                              icon:
                                  const Icon(Icons.verified_rounded, size: 18),
                              label: const Text('Setujui pembayaran'),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.success,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RejectPaymentDialog extends StatefulWidget {
  const _RejectPaymentDialog();

  @override
  State<_RejectPaymentDialog> createState() => _RejectPaymentDialogState();
}

class _RejectPaymentDialogState extends State<_RejectPaymentDialog> {
  final TextEditingController _noteController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _submit() {
    final note = _noteController.text.trim();
    if (note.isEmpty) {
      setState(() => _error = 'Alasan penolakan wajib diisi.');
      return;
    }
    Navigator.of(context).pop(note);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tolak pembayaran'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Pelanggan akan melihat alasan penolakan ini dan dapat mengunggah ulang bukti pembayaran.',
            style: TextStyle(color: AppColors.muted, fontSize: 12),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _noteController,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'Contoh: nominal transfer tidak sesuai',
              errorText: _error,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Kembali'),
        ),
        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
          child: const Text('Tolak pembayaran'),
        ),
      ],
    );
  }
}
