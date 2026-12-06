import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/admin.dart';
import '../../../models/booking.dart';
import '../../../state/app_state.dart';
import 'widgets/admin_widgets.dart';

class AdminOverviewTab extends StatefulWidget {
  const AdminOverviewTab({
    super.key,
    required this.refresh,
    required this.onSelectTab,
    required this.onAddBus,
  });

  final Listenable refresh;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onAddBus;

  @override
  State<AdminOverviewTab> createState() => _AdminOverviewTabState();
}

class _AdminOverviewTabState extends State<AdminOverviewTab> {
  AdminDashboard? _dashboard;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    widget.refresh.addListener(_onRefresh);
    _load();
  }

  @override
  void dispose() {
    widget.refresh.removeListener(_onRefresh);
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
      final dashboard =
          await context.read<AppState>().adminService.fetchDashboard();
      if (!mounted) {
        return;
      }
      setState(() {
        _dashboard = dashboard;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      if (silent && _dashboard != null) {
        return;
      }
      setState(() {
        _loading = false;
        _error = error is ApiException
            ? error.message
            : 'Ringkasan admin gagal dimuat.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _dashboard == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null && _dashboard == null) {
      return AdminErrorPanel(message: _error!, onRetry: () => _load());
    }

    final dashboard = _dashboard!;
    final stats = dashboard.stats;
    final accent = Theme.of(context).colorScheme.primary;
    final user = context.watch<AppState>().user;
    final totalBuses = stats.totalBuses;

    return RefreshIndicator(
      onRefresh: () => _load(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 128),
        children: [
          AdminReveal(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Halo, ${user?.firstName ?? 'Admin'}',
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.9,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Panel Administrator MyParwis • ${formatLongDateWithDay(DateTime.now())}',
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 10.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          AdminReveal(
            delay: 60,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AdminSectionTitle(
                  title: 'Ringkasan operasional',
                  caption: 'Data diperbarui dari server',
                ),
                const SizedBox(height: 10),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: AdminStatCard(
                          icon: Icons.directions_bus_filled_rounded,
                          label: 'Total armada',
                          value: '${stats.totalBuses}',
                          unit: 'Unit',
                          caption: '${stats.activeBuses} aktif',
                          color: accent,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: AdminStatCard(
                          icon: Icons.receipt_long_rounded,
                          label: 'Total pesanan',
                          value: '${stats.totalBookings}',
                          unit: 'pesanan',
                          caption: '${stats.activeBookings} aktif',
                          color: AppColors.ambientBlue,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: AdminStatCard(
                          icon: Icons.fact_check_rounded,
                          label: 'Menunggu verifikasi',
                          value: '${stats.pendingPayments}',
                          unit: 'bayar',
                          caption: 'perlu dicek',
                          color: AppColors.warning,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: AdminStatCard(
                          icon: Icons.account_balance_wallet_rounded,
                          label: 'Pendapatan',
                          value: formatCompactCurrency(stats.revenue),
                          caption: 'terverifikasi',
                          color: AppColors.success,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          AdminReveal(
            delay: 120,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AdminSectionTitle(
                  title: 'Menu cepat',
                  caption: 'Akses tindakan yang sering dipakai',
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: AdminQuickAction(
                          icon: Icons.directions_bus_filled_rounded,
                          label: 'Kelola Armada',
                          color: accent,
                          onTap: () => widget.onSelectTab(1),
                        ),
                      ),
                      Expanded(
                        child: AdminQuickAction(
                          icon: Icons.verified_rounded,
                          label: 'Verifikasi Pembayaran',
                          color: AppColors.warning,
                          onTap: () => widget.onSelectTab(3),
                        ),
                      ),
                      Expanded(
                        child: AdminQuickAction(
                          icon: Icons.receipt_long_rounded,
                          label: 'Supervisi Pesanan',
                          color: AppColors.ambientBlue,
                          onTap: () => widget.onSelectTab(2),
                        ),
                      ),
                      Expanded(
                        child: AdminQuickAction(
                          icon: Icons.add_circle_outline_rounded,
                          label: 'Tambah Armada',
                          color: AppColors.success,
                          onTap: widget.onAddBus,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          AdminReveal(
            delay: 180,
            child: _OperationalCard(stats: stats, totalBuses: totalBuses),
          ),
          const SizedBox(height: 22),
          AdminReveal(
            delay: 240,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AdminSectionTitle(
                  title: 'Perlu verifikasi',
                  caption: dashboard.pendingPayments.isEmpty
                      ? 'Semua pembayaran sudah diproses'
                      : '${dashboard.pendingPayments.length} pembayaran menunggu',
                  actionLabel:
                      dashboard.pendingPayments.isEmpty ? null : 'Lihat semua',
                  onAction: () => widget.onSelectTab(3),
                ),
                const SizedBox(height: 10),
                if (dashboard.pendingPayments.isEmpty)
                  const AdminEmptyPanel(
                    icon: Icons.verified_rounded,
                    title: 'Tidak ada pembayaran tertunda',
                    message: 'Semua bukti pembayaran sudah diverifikasi admin.',
                  )
                else
                  ...dashboard.pendingPayments.take(3).map(
                        (payment) => Padding(
                          padding: const EdgeInsets.only(bottom: 9),
                          child: _VerificationCard(
                            payment: payment,
                            accent: accent,
                            onTap: () => widget.onSelectTab(3),
                          ),
                        ),
                      ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AdminReveal(
            delay: 300,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AdminSectionTitle(
                  title: 'Pesanan terbaru',
                  caption: 'Aktivitas pemesanan terakhir',
                  actionLabel: 'Kelola',
                  onAction: () => widget.onSelectTab(2),
                ),
                const SizedBox(height: 10),
                if (dashboard.recentBookings.isEmpty)
                  const AdminEmptyPanel(
                    icon: Icons.receipt_long_outlined,
                    title: 'Belum ada pesanan',
                    message: 'Pesanan pelanggan akan muncul di sini.',
                  )
                else
                  ...dashboard.recentBookings.map(
                    (booking) => Padding(
                      padding: const EdgeInsets.only(bottom: 9),
                      child: _RecentBookingCard(
                        booking: booking,
                        onTap: () => widget.onSelectTab(2),
                      ),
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

class _OperationalCard extends StatelessWidget {
  const _OperationalCard({required this.stats, required this.totalBuses});

  final AdminStats stats;
  final int totalBuses;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.monitor_heart_outlined,
                size: 16,
                color: AppColors.muted,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Status Operasional Armada',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '$totalBuses unit',
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 9.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AdminSegmentedBar(
            active: stats.activeBuses,
            maintenance: stats.maintenanceBuses,
            inactive: stats.inactiveBuses,
          ),
          const SizedBox(height: 11),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              _LegendDot(
                color: AppColors.success,
                label: 'Aktif ${stats.activeBuses}',
              ),
              _LegendDot(
                color: AppColors.warning,
                label: 'Perawatan ${stats.maintenanceBuses}',
              ),
              _LegendDot(
                color: AppColors.danger,
                label: 'Non-aktif ${stats.inactiveBuses}',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(color: AppColors.muted, fontSize: 9.5),
        ),
      ],
    );
  }
}

class _VerificationCard extends StatelessWidget {
  const _VerificationCard({
    required this.payment,
    required this.accent,
    required this.onTap,
  });

  final AdminPayment payment;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = payment.booking?.customer?.name ?? 'Pelanggan';

    return AdminGlassCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          _InitialAvatar(name: name, accent: accent),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${payment.booking?.code ?? 'Pembayaran #${payment.id}'} • ${formatCurrency(payment.amount)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          AdminPillAction(
            label: 'Periksa',
            color: accent,
            onTap: onTap,
          ),
        ],
      ),
    );
  }
}

class _InitialAvatar extends StatelessWidget {
  const _InitialAvatar({required this.name, required this.accent});

  final String name;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    final initial = trimmed.isEmpty ? '?' : trimmed[0].toUpperCase();

    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent,
            Color.lerp(accent, Colors.white, 0.2) ?? accent,
          ],
        ),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: accent.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Center(
        child: Text(
          initial,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _RecentBookingCard extends StatelessWidget {
  const _RecentBookingCard({required this.booking, required this.onTap});

  final Booking booking;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AdminGlassCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  booking.customer?.name ?? 'Pelanggan',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              AdminStatusPill(
                status: booking.status,
                label: booking.statusLabel,
              ),
            ],
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              const Icon(
                Icons.event_rounded,
                size: 12,
                color: AppColors.muted,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  '${booking.code} • ${formatShortDate(booking.startDate)} — ${formatShortDate(booking.endDate)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              Text(
                formatCurrency(booking.totalPrice),
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              AdminPillAction(
                label: 'Detail',
                onTap: onTap,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
