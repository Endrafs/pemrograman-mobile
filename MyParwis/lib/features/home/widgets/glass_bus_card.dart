import 'package:flutter/material.dart';

import '../../../models/bus.dart';
import '../../../shared/widgets/bus_logo_view.dart';
import '../../../shared/widgets/bus_photo_view.dart';

/// PO Bus card for the home carousel: a full-bleed bus photo with a
/// translucent information panel floating over its lower edge.
///
/// The panel is a lightweight scrim instead of a liquid glass layer. A
/// carousel shows several cards at once, and each independent glass layer
/// would copy the backdrop again while scrolling.
class GlassBusCard extends StatelessWidget {
  const GlassBusCard({
    super.key,
    required this.bus,
    required this.onTap,
    this.width,
    this.height = 304,
  });

  final Bus bus;
  final VoidCallback onTap;
  final double? width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final category = bus.categoryLabel.isEmpty
        ? (bus.isBigBus ? 'Big Bus' : 'Medium Bus')
        : bus.categoryLabel;

    return Semantics(
      button: true,
      label: bus.name,
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: width,
          height: height,
          child: Stack(
            // The photo stays inside a rounded clip, while the glass panel is
            // a sibling above it. Keeping the panel outside the ClipRRect is
            // what lets its backdrop sample the whole photo instead of the
            // clipped card bounds.
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(30),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      BusPhotoView(
                        url: bus.primaryPhotoUrl,
                        height: height,
                        borderRadius: BorderRadius.zero,
                        iconSize: 58,
                      ),
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: 112,
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  scheme.shadow.withValues(alpha: 0.42),
                                  scheme.shadow.withValues(alpha: 0),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 12,
                        left: 12,
                        child: _CategoryBadge(label: category),
                      ),
                      if (bus.hasVideo)
                        Positioned(
                          top: 12,
                          right: 12,
                          child: _VideoBadge(color: scheme.onSurface),
                        ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 10,
                right: 10,
                bottom: 10,
                // Panel informasi sengaja bukan glass layer: satu kartu PO Bus
                // per item akan menambah satu backdrop copy per kartu saat
                // carousel di-scroll. Scrim translusen ini memberi keterbacaan
                // yang sama dengan biaya render jauh lebih kecil.
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        scheme.surface.withValues(alpha: 0.93),
                        scheme.surface.withValues(alpha: 0.78),
                      ],
                    ),
                    border: Border.all(
                      color: scheme.onSurface.withValues(alpha: 0.08),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: scheme.shadow.withValues(alpha: 0.14),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            BusLogoView(
                              name: bus.name,
                              url: bus.logoUrl,
                              size: 46,
                              radius: 14,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                bus.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: scheme.onSurface,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 9),
                        Row(
                          children: [
                            Expanded(
                              child: _Meta(
                                icon: Icons.event_seat_outlined,
                                label: '${bus.seatCount} kursi',
                              ),
                            ),
                            Expanded(
                              child: _Meta(
                                icon: Icons.inventory_2_outlined,
                                label: '${bus.unitCount} unit',
                              ),
                            ),
                            Expanded(
                              child: _Meta(
                                icon: Icons.checklist_rounded,
                                label: '${bus.facilities.length} fasilitas',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(
                              Icons.payments_outlined,
                              size: 13,
                              color: scheme.primary,
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                '${bus.priceLabel} / hari',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: scheme.primary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.arrow_outward_rounded,
                              size: 15,
                              color: scheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ],
                    ),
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

class _CategoryBadge extends StatelessWidget {
  const _CategoryBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: scheme.onPrimary.withValues(alpha: 0.22)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: scheme.onPrimary,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _VideoBadge extends StatelessWidget {
  const _VideoBadge({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: 0.72),
        shape: BoxShape.circle,
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Icon(Icons.play_arrow_rounded, color: color, size: 16),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        Icon(icon, size: 12, color: scheme.onSurfaceVariant),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 9.5),
          ),
        ),
      ],
    );
  }
}
