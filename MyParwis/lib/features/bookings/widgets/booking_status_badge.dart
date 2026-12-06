import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

class BookingStatusBadge extends StatelessWidget {
  const BookingStatusBadge({
    super.key,
    required this.status,
    required this.label,
    this.compact = false,
  });

  final String status;
  final String label;
  final bool compact;

  static Color colorFor(String status) {
    switch (status) {
      case 'confirmed':
      case 'approved':
        return AppColors.success;
      case 'on_trip':
        return const Color(0xFF38BDF8);
      case 'completed':
        return AppColors.muted;
      case 'cancelled':
      case 'rejected':
        return AppColors.danger;
      case 'waiting_verification':
      case 'unverified':
        return AppColors.warning;
      default:
        return AppColors.violetLight;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = colorFor(status);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: compact ? 10 : 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
