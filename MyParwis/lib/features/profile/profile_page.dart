import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/glassmorphism.dart';
import '../../shared/widgets/appearance_sheet.dart';
import '../../shared/widgets/brand_mark.dart';
import '../../state/app_state.dart';
import '../status/status_server_page.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.user;
    final settings = state.settings;
    final accent = Theme.of(context).colorScheme.primary;

    if (user == null) {
      return const SizedBox.shrink();
    }

    return Scaffold(
      backgroundColor: AppColors.black,
      appBar: AppBar(
        titleSpacing: 20,
        title: const Text(
          'Profil Saya',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
        ),
      ),
      body: AuroraBackground(
        accent: accent,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 128),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color.lerp(AppColors.card, accent, 0.35) ?? AppColors.card,
                    AppColors.card,
                  ],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: accent.withOpacity(0.25)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.12),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white.withOpacity(0.2)),
                    ),
                    child: Center(
                      child: Text(
                        user.initial,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.name,
                          style: TextStyle(
                            color: AppColors.text,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          user.email,
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            user.isAdmin ? 'Administrator' : 'Pelanggan',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const _SectionLabel(title: 'Informasi akun'),
            const SizedBox(height: 10),
            _Panel(
              children: [
                _InfoRow(
                  icon: Icons.phone_outlined,
                  label: 'Nomor WhatsApp',
                  value: user.phone?.isNotEmpty == true ? user.phone! : '-',
                ),
                const _PanelDivider(),
                _InfoRow(
                  icon: Icons.mail_outline_rounded,
                  label: 'Email',
                  value: user.email,
                ),
              ],
            ),
            const SizedBox(height: 22),
            const _SectionLabel(title: 'Preferensi & aplikasi'),
            const SizedBox(height: 10),
            _Panel(
              children: [
                _MenuRow(
                  icon: Icons.palette_outlined,
                  title: 'Tema & warna',
                  subtitle:
                      '${themeModeLabel(state.themeMode)} • ${state.accentHex}',
                  onTap: () => showAppearanceSheet(context),
                  trailing: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white.withOpacity(0.25)),
                    ),
                  ),
                ),
                const _PanelDivider(),
                _MenuRow(
                  icon: Icons.monitor_heart_outlined,
                  title: 'Status server',
                  subtitle: 'Cek koneksi API dan database',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const StatusServerPage(),
                    ),
                  ),
                ),
                const _PanelDivider(),
                _MenuRow(
                  icon: Icons.savings_outlined,
                  title: 'DP standar',
                  subtitle: 'Diatur oleh admin',
                  trailing: Text(
                    '${settings.dpPercentage}%',
                    style: TextStyle(
                      color: accent,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const _PanelDivider(),
                _MenuRow(
                  icon: Icons.support_agent_rounded,
                  title: 'Hubungi MyParwis',
                  subtitle: settings.whatsapp ?? 'Belum tersedia',
                  onTap: () => _showContact(context),
                ),
                const _PanelDivider(),
                _MenuRow(
                  icon: Icons.info_outline_rounded,
                  title: 'Tentang aplikasi',
                  subtitle: 'Versi 1.0.0',
                  onTap: () => _showAbout(context),
                ),
              ],
            ),
            const SizedBox(height: 26),
            SizedBox(
              height: 52,
              child: OutlinedButton.icon(
                onPressed: () => _confirmLogout(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.danger,
                  side: BorderSide(color: AppColors.danger.withOpacity(0.4)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: const Text('Keluar dari akun'),
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                'MyParwis • Bus pariwisata',
                style: TextStyle(color: AppColors.muted, fontSize: 10.5),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showContact(BuildContext context) {
    final settings = context.read<AppState>().settings;
    final accent = Theme.of(context).colorScheme.primary;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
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
            const SizedBox(height: 22),
            Text(
              'Hubungi MyParwis',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            _InfoRow(
              icon: Icons.chat_outlined,
              label: 'WhatsApp',
              value: settings.whatsapp ?? '-',
              valueColor: accent,
            ),
            const _PanelDivider(),
            _InfoRow(
              icon: Icons.camera_alt_outlined,
              label: 'Instagram',
              value: settings.instagram == null
                  ? '-'
                  : '@${settings.instagram}',
              valueColor: accent,
            ),
            const _PanelDivider(),
            _InfoRow(
              icon: Icons.place_outlined,
              label: 'Alamat',
              value: settings.address ?? '-',
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed: () => Navigator.of(sheetContext).pop(),
                child: const Text('Tutup'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAbout(BuildContext context) {
    final settings = context.read<AppState>().settings;

    showAboutDialog(
      context: context,
      applicationName: settings.companyName,
      applicationVersion: '1.0.0',
      applicationIcon: const BrandMark(size: 44),
      children: [
        const SizedBox(height: 12),
        Text(
          settings.description,
          style: TextStyle(color: AppColors.muted, fontSize: 12.5, height: 1.6),
        ),
      ],
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final state = context.read<AppState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(
          'Keluar dari akun?',
          style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Anda perlu masuk kembali untuk melihat riwayat pesanan.',
          style: TextStyle(color: AppColors.muted, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
            ),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await state.logout();
    }
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        color: AppColors.text,
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LiquidGlass(
      borderRadius: 20,
      blur: 14,
      opacity: 0.06,
      shadow: false,
      padding: EdgeInsets.zero,
      child: Column(children: children),
    );
  }
}

class _PanelDivider extends StatelessWidget {
  const _PanelDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(height: 1, indent: 16, endIndent: 16);
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Icon(icon, size: 19, color: AppColors.muted),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: AppColors.muted, fontSize: 12.5),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                color: valueColor ?? AppColors.text,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 19, color: AppColors.muted),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(color: AppColors.muted, fontSize: 11),
                  ),
                ],
              ),
            ),
            if (trailing != null) trailing!,
            if (onTap != null) ...[
              const SizedBox(width: 6),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppColors.muted,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
