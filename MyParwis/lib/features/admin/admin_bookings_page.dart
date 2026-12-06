import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/booking.dart';
import '../../state/app_state.dart';
import 'widgets/admin_widgets.dart';

class AdminBookingsTab extends StatefulWidget {
  const AdminBookingsTab({
    super.key,
    required this.refresh,
    required this.onChanged,
  });

  final Listenable refresh;
  final VoidCallback onChanged;

  @override
  State<AdminBookingsTab> createState() => _AdminBookingsTabState();
}

class _AdminBookingsTabState extends State<AdminBookingsTab> {
  final TextEditingController _searchController = TextEditingController();

  List<Booking> _bookings = const [];
  bool _loading = true;
  String? _error;
  String _filter = 'all';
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
      final bookings =
          await context.read<AppState>().adminService.fetchBookings();
      if (!mounted) {
        return;
      }
      setState(() {
        _bookings = bookings;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      if (silent && _bookings.isNotEmpty) {
        return;
      }
      setState(() {
        _loading = false;
        _error = error is ApiException
            ? error.message
            : 'Daftar pesanan gagal dimuat.';
      });
    }
  }

  List<Booking> get _visibleBookings {
    final query = _query.trim().toLowerCase();

    return _bookings.where((booking) {
      final matchesFilter = switch (_filter) {
        'waiting' => booking.status == 'pending' ||
            booking.status == 'waiting_verification',
        'active' =>
          booking.status == 'confirmed' || booking.status == 'on_trip',
        'done' => booking.status == 'completed',
        'cancelled' => booking.status == 'cancelled',
        _ => true,
      };

      if (!matchesFilter) {
        return false;
      }

      if (query.isEmpty) {
        return true;
      }

      final haystack = [
        booking.code,
        booking.customer?.name ?? '',
        booking.customer?.phone ?? '',
        booking.bus?.name ?? '',
        booking.pickupPoint,
      ].join(' ').toLowerCase();

      return haystack.contains(query);
    }).toList();
  }

  int _countFor(String filter) {
    return _bookings.where((booking) {
      return switch (filter) {
        'waiting' => booking.status == 'pending' ||
            booking.status == 'waiting_verification',
        'active' =>
          booking.status == 'confirmed' || booking.status == 'on_trip',
        'done' => booking.status == 'completed',
        'cancelled' => booking.status == 'cancelled',
        _ => true,
      };
    }).length;
  }

  List<AdminFilter> get _filters => [
        AdminFilter(label: 'Semua (${_countFor('all')})', value: 'all'),
        AdminFilter(
          label: 'Menunggu (${_countFor('waiting')})',
          value: 'waiting',
        ),
        AdminFilter(label: 'Aktif (${_countFor('active')})', value: 'active'),
        AdminFilter(label: 'Selesai (${_countFor('done')})', value: 'done'),
        AdminFilter(
          label: 'Dibatalkan (${_countFor('cancelled')})',
          value: 'cancelled',
        ),
      ];

  Future<void> _openDetail(Booking booking) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.card,
      builder: (context) => AdminBookingSheet(
        booking: booking,
        onChanged: widget.onChanged,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _bookings.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null && _bookings.isEmpty) {
      return AdminErrorPanel(message: _error!, onRetry: () => _load());
    }

    final visible = _visibleBookings;

    return RefreshIndicator(
      onRefresh: () => _load(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 128),
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Supervisi Pesanan',
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${_bookings.length} pesanan terdaftar',
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 10.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          AdminSearchField(
            controller: _searchController,
            hint: 'Cari kode, pelanggan, atau armada',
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
            title: '${visible.length} pesanan',
            caption: 'Ketuk pesanan untuk melihat detail dan mengubah status',
          ),
          const SizedBox(height: 10),
          if (visible.isEmpty)
            const AdminEmptyPanel(
              icon: Icons.receipt_long_outlined,
              title: 'Tidak ada pesanan',
              message:
                  'Belum ada pesanan yang cocok dengan pencarian atau filter ini.',
            )
          else
            ...visible.asMap().entries.map(
                  (entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: AdminReveal(
                      delay: (entry.key * 45).clamp(0, 270),
                      offset: 10,
                      child: _AdminBookingCard(
                        booking: entry.value,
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

class _AdminBookingCard extends StatelessWidget {
  const _AdminBookingCard({required this.booking, required this.onTap});

  final Booking booking;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    BookingPayment? pendingPayment;
    for (final payment in booking.payments) {
      if (payment.isUnverified) {
        pendingPayment = payment;
        break;
      }
    }

    return AdminGlassCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      booking.customer?.name ?? 'Pelanggan',
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      booking.code,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 10.5,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
              ),
              AdminStatusPill(
                status: booking.status,
                label: booking.statusLabel,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.directions_bus_filled_rounded,
                size: 14,
                color: AppColors.muted,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  booking.bus?.name ?? 'Armada',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 11,
                  ),
                ),
              ),
              Text(
                formatCurrency(booking.totalPrice),
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(
                Icons.calendar_today_rounded,
                size: 12,
                color: AppColors.muted,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  '${formatShortDate(booking.startDate)} — ${formatShortDate(booking.endDate)} • ${booking.days} hari',
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 10.5,
                  ),
                ),
              ),
              if (pendingPayment != null)
                const Text(
                  'Bukti menunggu',
                  style: TextStyle(
                    color: AppColors.warning,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.place_outlined,
                size: 12,
                color: AppColors.muted,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  booking.pickupPoint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 10.5,
                  ),
                ),
              ),
              AdminPillAction(
                label: 'Kelola',
                onTap: onTap,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class AdminBookingSheet extends StatefulWidget {
  const AdminBookingSheet({
    super.key,
    required this.booking,
    required this.onChanged,
  });

  final Booking booking;
  final VoidCallback onChanged;

  @override
  State<AdminBookingSheet> createState() => _AdminBookingSheetState();
}

class _AdminBookingSheetState extends State<AdminBookingSheet> {
  late Booking _booking = widget.booking;
  bool _busy = false;

  Future<void> _run(Future<Booking> Function() action, String success) async {
    setState(() => _busy = true);
    try {
      final updated = await action();
      if (!mounted) {
        return;
      }
      setState(() {
        _booking = updated;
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

  Future<void> _confirm() async {
    final ok = await confirmAdminAction(
      context,
      title: 'Konfirmasi pesanan',
      message:
          'Pesanan ${_booking.code} akan dikonfirmasi dan pelanggan dapat melanjutkan perjalanan.',
      confirmLabel: 'Konfirmasi',
    );
    if (!ok || !mounted) {
      return;
    }
    await _run(
      () => context.read<AppState>().adminService.confirmBooking(_booking.code),
      'Pesanan berhasil dikonfirmasi.',
    );
  }

  Future<void> _start() async {
    final ok = await confirmAdminAction(
      context,
      title: 'Mulai perjalanan',
      message:
          'Tandai pesanan ${_booking.code} sebagai sedang berjalan sekarang?',
      confirmLabel: 'Mulai',
    );
    if (!ok || !mounted) {
      return;
    }
    await _run(
      () => context.read<AppState>().adminService.startTrip(_booking.code),
      'Perjalanan dimulai.',
    );
  }

  Future<void> _complete() async {
    final ok = await confirmAdminAction(
      context,
      title: 'Selesaikan perjalanan',
      message:
          'Pesanan ${_booking.code} akan ditandai selesai. Tindakan ini tidak dapat dibatalkan.',
      confirmLabel: 'Selesai',
    );
    if (!ok || !mounted) {
      return;
    }
    await _run(
      () =>
          context.read<AppState>().adminService.completeBooking(_booking.code),
      'Perjalanan selesai.',
    );
  }

  Future<void> _cancel() async {
    final note = await showDialog<String>(
      context: context,
      builder: (context) => const _CancelBookingDialog(),
    );
    if (note == null || !mounted) {
      return;
    }
    await _run(
      () => context
          .read<AppState>()
          .adminService
          .cancelBooking(_booking.code, note: note),
      'Pesanan dibatalkan.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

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
                        _booking.code,
                        style: const TextStyle(
                          color: AppColors.text,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _booking.customer?.name ?? 'Pelanggan',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                AdminStatusPill(
                  status: _booking.status,
                  label: _booking.statusLabel,
                ),
                IconButton(
                  tooltip: 'Tutup',
                  onPressed: () => Navigator.of(context).pop(true),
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
                _InfoPanel(
                  children: [
                    AdminInfoRow(
                      icon: Icons.directions_bus_filled_rounded,
                      label: 'Armada',
                      value: _booking.bus?.name ?? '-',
                    ),
                    AdminInfoRow(
                      icon: Icons.event_rounded,
                      label: 'Tanggal',
                      value:
                          '${formatShortDate(_booking.startDate)} — ${formatShortDate(_booking.endDate)}',
                    ),
                    AdminInfoRow(
                      icon: Icons.timelapse_rounded,
                      label: 'Durasi',
                      value: '${_booking.days} hari',
                    ),
                    AdminInfoRow(
                      icon: Icons.place_outlined,
                      label: 'Penjemputan',
                      value: _booking.pickupPoint,
                    ),
                    if (_booking.destination != null)
                      AdminInfoRow(
                        icon: Icons.explore_outlined,
                        label: 'Destinasi',
                        value: _booking.destination!.name,
                      ),
                    AdminInfoRow(
                      icon: Icons.phone_outlined,
                      label: 'Kontak',
                      value: _booking.customer?.phone ??
                          _booking.customer?.email ??
                          '-',
                    ),
                  ],
                ),
                if ((_booking.notes ?? '').isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _InfoPanel(
                    children: [
                      const Text(
                        'Catatan pelanggan',
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _booking.notes!,
                        style: const TextStyle(
                          color: AppColors.text,
                          fontSize: 12,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                _InfoPanel(
                  children: [
                    AdminInfoRow(
                      label: 'Total',
                      value: formatCurrency(_booking.totalPrice),
                    ),
                    AdminInfoRow(
                      label: 'DP ${_booking.dpPercentage}%',
                      value: formatCurrency(_booking.dpAmount),
                    ),
                    AdminInfoRow(
                      label: 'Sisa',
                      value: formatCurrency(_booking.remainingAmount),
                    ),
                    AdminInfoRow(
                      label: 'Sudah dibayar',
                      value: formatCurrency(_booking.paidAmount),
                      valueColor: _booking.isFullyPaid
                          ? AppColors.success
                          : AppColors.text,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const Text(
                  'Riwayat pembayaran',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                if (_booking.payments.isEmpty)
                  const Text(
                    'Belum ada pembayaran diunggah.',
                    style: TextStyle(color: AppColors.muted, fontSize: 11.5),
                  )
                else
                  ..._booking.payments.map(
                    (payment) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: AppColors.cardAlt,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    payment.typeLabel,
                                    style: const TextStyle(
                                      color: AppColors.text,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  if (payment.note != null) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      payment.note!,
                                      style: const TextStyle(
                                        color: AppColors.muted,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            Text(
                              formatCurrency(payment.amount),
                              style: const TextStyle(
                                color: AppColors.text,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 8),
                            AdminStatusPill(
                              status: payment.status,
                              label: payment.statusLabel,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 18),
                const Text(
                  'Riwayat status',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                ..._booking.statusHistories.map(
                  (history) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(top: 3),
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: accent,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                history.statusLabel,
                                style: const TextStyle(
                                  color: AppColors.text,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if ((history.note ?? '').isNotEmpty)
                                Text(
                                  history.note!,
                                  style: const TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 10,
                                  ),
                                ),
                              if (history.createdAt != null)
                                Text(
                                  formatShortDate(history.createdAt!),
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
                  ),
                ),
              ],
            ),
          ),
          const Divider(),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
              child: _buildActions(accent),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActions(Color accent) {
    if (_busy) {
      return const SizedBox(
        height: 48,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final primary = switch (_booking.status) {
      'pending' || 'waiting_verification' => FilledButton.icon(
          onPressed: _confirm,
          icon: const Icon(Icons.verified_rounded, size: 18),
          label: const Text('Konfirmasi pesanan'),
        ),
      'confirmed' => FilledButton.icon(
          onPressed: _start,
          icon: const Icon(Icons.play_arrow_rounded, size: 18),
          label: const Text('Mulai perjalanan'),
        ),
      'on_trip' => FilledButton.icon(
          onPressed: _complete,
          icon: const Icon(Icons.flag_rounded, size: 18),
          label: const Text('Selesaikan perjalanan'),
        ),
      _ => const SizedBox.shrink(),
    };

    final canCancel = _booking.canBeCancelled;

    if (primary is SizedBox && !canCancel) {
      return const SizedBox(
        height: 40,
        child: Center(
          child: Text(
            'Tidak ada aksi tersedia untuk status ini.',
            style: TextStyle(color: AppColors.muted, fontSize: 11.5),
          ),
        ),
      );
    }

    return Row(
      children: [
        if (canCancel)
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _cancel,
              icon: const Icon(Icons.close_rounded, size: 18),
              label: const Text('Batalkan'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.danger,
                side: BorderSide(color: AppColors.danger.withOpacity(0.5)),
                minimumSize: const Size(0, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
        if (canCancel && primary is! SizedBox) const SizedBox(width: 10),
        if (primary is! SizedBox) Expanded(flex: 2, child: primary),
      ],
    );
  }
}

class _InfoPanel extends StatelessWidget {
  const _InfoPanel({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(children: children),
    );
  }
}

class _CancelBookingDialog extends StatefulWidget {
  const _CancelBookingDialog();

  @override
  State<_CancelBookingDialog> createState() => _CancelBookingDialogState();
}

class _CancelBookingDialogState extends State<_CancelBookingDialog> {
  final TextEditingController _noteController = TextEditingController();

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Batalkan pesanan'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Alasan pembatalan bersifat opsional dan akan tercatat pada riwayat pesanan.',
            style: TextStyle(color: AppColors.muted, fontSize: 12),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _noteController,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Contoh: jadwal armada bentrok',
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
          onPressed: () => Navigator.of(context).pop(_noteController.text),
          style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
          child: const Text('Batalkan pesanan'),
        ),
      ],
    );
  }
}
