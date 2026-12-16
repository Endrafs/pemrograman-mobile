import 'package:flutter/material.dart';

import 'package:myparwis/core/theme/app_colors.dart';
import 'package:myparwis/core/theme/glassmorphism.dart';
import 'package:myparwis/models/bus.dart';
import 'package:myparwis/shared/widgets/bus_logo_view.dart';
import 'package:myparwis/shared/widgets/bus_photo_view.dart';

class BusCard extends StatelessWidget {
  const BusCard({
    super.key,
    required this.bus,
    required this.onTap,
    this.photoHeight = 150,
  });

  final Bus bus;
  final VoidCallback onTap;
  final double photoHeight;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return LiquidGlass(
      borderRadius: 22,
      blur: 16,
      opacity: 0.07,
      shadow: false,
      padding: EdgeInsets.zero,
      child: Material(
        color: Colors.transparent,
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  BusPhotoView(
                    url: bus.primaryPhotoUrl,
                    height: photoHeight,
                    borderRadius: BorderRadius.zero,
                    iconSize: 44,
                  ),
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withOpacity(0.85),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        bus.categoryLabel.isEmpty
                            ? (bus.isBigBus ? 'Big Bus' : 'Medium Bus')
                            : bus.categoryLabel,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  if (bus.hasVideo)
                    Positioned(
                      top: 12,
                      right: 12,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.black.withOpacity(0.6),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 15,
                        ),
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        BusLogoView(
                          name: bus.name,
                          url: bus.logoUrl,
                          size: 44,
                          radius: 13,
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Text(
                            bus.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.text,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        _CardMeta(
                          icon: Icons.event_seat_outlined,
                          label: '${bus.seatCount} kursi',
                        ),
                        _CardMeta(
                          icon: Icons.inventory_2_outlined,
                          label: '${bus.unitCount} unit',
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Icon(
                          Icons.monetization_on_outlined,
                          size: 12,
                          color: accent,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${bus.priceLabel} / hari',
                          style: TextStyle(
                            color: accent,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Divider(),
                    Row(
                      children: [
                        Icon(
                          Icons.checklist_rounded,
                          size: 12,
                          color: AppColors.muted,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${bus.facilities.length} fasilitas',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CardMeta extends StatelessWidget {
  const _CardMeta({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: AppColors.muted),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(color: AppColors.muted, fontSize: 11)),
      ],
    );
  }
}
