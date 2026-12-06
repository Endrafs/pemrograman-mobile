import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/glassmorphism.dart';
import '../../models/bus.dart';
import '../../shared/widgets/bus_photo_view.dart';
import '../../state/app_state.dart';
import '../bookings/booking_form_page.dart';

class BusDetailPage extends StatelessWidget {
  const BusDetailPage({super.key, required this.bus});

  final Bus bus;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final settings = context.watch<AppState>().settings;

    return Scaffold(
      backgroundColor: AppColors.black,
      body: AuroraBackground(
        accent: accent,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              expandedHeight: 280,
              backgroundColor: AppColors.black,
              surfaceTintColor: Colors.transparent,
              leading: Padding(
                padding: const EdgeInsets.all(8),
                child: Material(
                  color: Colors.black.withOpacity(0.45),
                  shape: const CircleBorder(),
                  child: IconButton(
                    tooltip: 'Kembali',
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                ),
              ),
              title: Text(
                bus.name,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              flexibleSpace: FlexibleSpaceBar(
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    BusPhotoView(
                      url: bus.primaryPhotoUrl,
                      height: 280,
                      borderRadius: BorderRadius.zero,
                      iconSize: 80,
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            AppColors.black,
                          ],
                          stops: [0.45, 1],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            bus.name,
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(
                                  color: AppColors.text,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.6,
                                ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: accent.withOpacity(0.14),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: accent.withOpacity(0.3)),
                          ),
                          child: Text(
                            bus.categoryLabel,
                            style: TextStyle(
                              color: accent,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 14,
                      runSpacing: 8,
                      children: [
                        _MetaItem(
                          icon: Icons.event_seat_outlined,
                          label: '${bus.capacity} kursi',
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    LiquidGlass(
                      borderRadius: 20,
                      blur: 18,
                      opacity: 0.09,
                      tint: Color.lerp(AppColors.card, accent, 0.18) ??
                          AppColors.card,
                      glowColor: accent,
                      glowOpacity: 0.18,
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Tarif sewa',
                                  style: TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 11.5,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  bus.priceLabel,
                                  style: TextStyle(
                                    color: accent,
                                    fontSize: 24,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.6,
                                  ),
                                ),
                                const Text(
                                  'per hari, belum termasuk tujuan',
                                  style: TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 10.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.payments_outlined,
                            size: 34,
                            color: accent.withOpacity(0.7),
                          ),
                        ],
                      ),
                    ),
                    if (bus.facilities.isNotEmpty) ...[
                      const SizedBox(height: 28),
                      const _SectionTitle(title: 'Fasilitas'),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: bus.facilities
                            .map(
                              (facility) => LiquidGlass(
                                borderRadius: 12,
                                blur: 12,
                                opacity: 0.06,
                                shadow: false,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.check_circle_outline_rounded,
                                      size: 14,
                                      color: accent,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      facility,
                                      style: const TextStyle(
                                        color: AppColors.text,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                    if (bus.description != null &&
                        bus.description!.isNotEmpty) ...[
                      const SizedBox(height: 28),
                      const _SectionTitle(title: 'Tentang armada'),
                      const SizedBox(height: 10),
                      Text(
                        bus.description!,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                    const SizedBox(height: 28),
                    const _SectionTitle(title: 'Ketentuan pembayaran'),
                    const SizedBox(height: 12),
                    LiquidGlass(
                      borderRadius: 18,
                      blur: 16,
                      opacity: 0.06,
                      shadow: false,
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          _PaymentRow(
                            icon: Icons.savings_outlined,
                            title: 'DP ${settings.dpPercentage}%',
                            subtitle:
                                'Dibayar saat booking untuk mengunci jadwal.',
                          ),
                          const SizedBox(height: 14),
                          const _PaymentRow(
                            icon: Icons.account_balance_wallet_outlined,
                            title: 'Pelunasan',
                            subtitle:
                                'Dibayar sebelum keberangkatan dan diverifikasi admin.',
                          ),
                          const SizedBox(height: 14),
                          const _PaymentRow(
                            icon: Icons.verified_outlined,
                            title: 'Verifikasi manual',
                            subtitle:
                                'Bukti transfer diperiksa admin maksimal 1x24 jam.',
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
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: LiquidGlass(
          borderRadius: 24,
          blur: 26,
          opacity: 0.10,
          glowColor: accent,
          glowOpacity: 0.18,
          padding: const EdgeInsets.fromLTRB(18, 12, 12, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total per hari',
                      style: TextStyle(color: AppColors.muted, fontSize: 11),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      bus.priceLabel,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 50,
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => BookingFormPage(bus: bus),
                      ),
                    );
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  icon: const Icon(Icons.calendar_month_outlined, size: 18),
                  label: const Text(
                    'Pesan Sekarang',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        color: AppColors.text,
        fontSize: 15,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: AppColors.muted),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(color: AppColors.muted, fontSize: 12),
        ),
      ],
    );
  }
}

class _PaymentRow extends StatelessWidget {
  const _PaymentRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: accent.withOpacity(0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 17, color: accent),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 11.5,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
