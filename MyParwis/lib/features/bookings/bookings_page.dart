import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/glassmorphism.dart';
import '../../core/utils/formatters.dart';
import '../../models/booking.dart';
import '../../shared/widgets/empty_state.dart';
import '../../state/app_state.dart';
import 'booking_detail_page.dart';
import 'widgets/booking_status_badge.dart';

class BookingsPage extends StatefulWidget {
  const BookingsPage({super.key, this.onOpenBuses});

  final VoidCallback? onOpenBuses;

  @override
  State<BookingsPage> createState() => _BookingsPageState();
}

class _BookingsPageState extends State<BookingsPage> {
  static const _filters = <_BookingFilter>[
    _BookingFilter(label: 'Semua', value: 'all'),
    _BookingFilter(label: 'Aktif', value: 'active'),
    _BookingFilter(label: 'Selesai', value: 'done'),
  ];

  List<Booking> _bookings = const [];
  bool _loading = true;
  String? _error;
  String _filter = 'all';

  AppState? _appState;

  @override
  void initState() {
    super.initState();
    _appState = context.read<AppState>();
    _appState!.bookingChanges.addListener(_onBookingsChanged);
    _load();
  }

  @override
  void dispose() {
    _appState?.bookingChanges.removeListener(_onBookingsChanged);
    super.dispose();
  }

  void _onBookingsChanged() {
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
          await context.read<AppState>().bookingService.fetchBookings();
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
        _error =
            error is ApiException ? error.message : 'Pesanan gagal dimuat.';
      });
    }
  }

  List<Booking> get _visibleBookings {
    switch (_filter) {
      case 'active':
        return _bookings.where((booking) => booking.isActive).toList();
      case 'done':
        return _bookings.where((booking) => !booking.isActive).toList();
      default:
        return _bookings;
    }
  }

  Future<void> _openDetail(Booking booking) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BookingDetailPage(
          bookingCode: booking.code,
          initialBooking: booking,
        ),
      ),
    );
    if (mounted) {
      await _load(silent: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return Scaffold(
      backgroundColor: AppColors.black,
      appBar: AppBar(
        titleSpacing: 20,
        title: const Text(
          'Riwayat Pesanan',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _loading ? null : () => _load(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: AuroraBackground(
        accent: accent,
        child: _buildBody(context),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_loading && _bookings.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null && _bookings.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                size: 44,
                color: AppColors.muted,
              ),
              const SizedBox(height: 14),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted),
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

    if (_bookings.isEmpty) {
      return EmptyState(
        icon: Icons.receipt_long_outlined,
        title: 'Belum ada pesanan',
        message:
            'Pesanan yang Anda buat akan muncul di sini beserta status pembayarannya.',
        actionLabel: widget.onOpenBuses == null ? null : 'Cari armada',
        onAction: widget.onOpenBuses,
      );
    }

    final visible = _visibleBookings;

    return RefreshIndicator(
      onRefresh: () => _load(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 128),
        children: [
          SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _filters.length,
              separatorBuilder: (context, index) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final filter = _filters[index];
                final selected = filter.value == _filter;
                final accent = Theme.of(context).colorScheme.primary;

                return ChoiceChip(
                  label: Text(filter.label),
                  selected: selected,
                  onSelected: (_) => setState(() => _filter = filter.value),
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : AppColors.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  selectedColor: accent,
                  backgroundColor: AppColors.card,
                  side: BorderSide(
                    color: selected ? accent : AppColors.border,
                  ),
                  showCheckmark: false,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          if (visible.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 60),
              child: Center(
                child: Text(
                  'Tidak ada pesanan pada filter ini.',
                  style: TextStyle(color: AppColors.muted, fontSize: 12.5),
                ),
              ),
            )
          else
            ...visible.map(
              (booking) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _BookingCard(
                  booking: booking,
                  onTap: () => _openDetail(booking),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  const _BookingCard({required this.booking, required this.onTap});

  final Booking booking;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    BookingPayment? pendingPayment;
    for (final payment in booking.payments) {
      if (payment.isUnverified) {
        pendingPayment = payment;
        break;
      }
    }

    return LiquidGlass(
      borderRadius: 20,
      blur: 16,
      opacity: 0.07,
      shadow: false,
      padding: EdgeInsets.zero,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox(
                        width: 72,
                        height: 60,
                        child: (booking.bus?.primaryPhotoUrl == null ||
                                booking.bus!.primaryPhotoUrl!.isEmpty)
                            ? Container(
                                color: AppColors.cardAlt,
                                child: Icon(
                                  Icons.directions_bus_filled_rounded,
                                  color: accent.withOpacity(0.7),
                                ),
                              )
                            : CachedNetworkImage(
                                imageUrl: booking.bus!.primaryPhotoUrl!,
                                fit: BoxFit.cover,
                              ),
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
                                  booking.bus?.name ?? 'Armada',
                                  style: const TextStyle(
                                    color: AppColors.text,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              BookingStatusBadge(
                                status: booking.status,
                                label: booking.statusLabel,
                                compact: true,
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            booking.code,
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 10.5,
                              letterSpacing: 0.3,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '${formatShortDate(booking.startDate)} — ${formatShortDate(booking.endDate)} • ${booking.days} hari',
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Divider(),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Total',
                            style: TextStyle(
                              color: AppColors.muted,
                              fontSize: 10.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            formatCurrency(booking.totalPrice),
                            style: const TextStyle(
                              color: AppColors.text,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (booking.nextPaymentType != null)
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'Berikutnya: ${booking.nextPaymentLabel}',
                              style: TextStyle(
                                color: accent,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              formatCurrency(booking.nextPaymentAmount),
                              style: const TextStyle(
                                color: AppColors.text,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      )
                    else if (pendingPayment != null)
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'Menunggu verifikasi ${pendingPayment.typeLabel}',
                              style: const TextStyle(
                                color: AppColors.warning,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              formatCurrency(pendingPayment.amount),
                              style: const TextStyle(
                                color: AppColors.text,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Expanded(
                        flex: 2,
                        child: Text(
                          booking.isFullyPaid
                              ? 'Pembayaran lunas'
                              : 'Tidak ada tagihan aktif',
                          textAlign: TextAlign.end,
                          style: TextStyle(
                            color: booking.isFullyPaid
                                ? AppColors.success
                                : AppColors.muted,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: AppColors.muted,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BookingFilter {
  const _BookingFilter({required this.label, required this.value});

  final String label;
  final String value;
}
