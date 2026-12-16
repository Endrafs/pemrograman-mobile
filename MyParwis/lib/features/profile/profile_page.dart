import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/glassmorphism.dart';
import '../../core/theme/layout_metrics.dart';
import '../../models/app_user.dart';
import '../../shared/widgets/appearance_sheet.dart';
import '../../shared/widgets/brand_mark.dart';
import '../../shared/widgets/user_avatar.dart';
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
          padding: EdgeInsets.fromLTRB(
            20,
            8,
            20,
            floatingNavScrollPadding(context),
          ),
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
                  _EditableAvatar(user: user),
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
      applicationIcon: BrandMark(size: 44, logoUrl: settings.logoUrl),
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
      blur: 9,
      opacity: 0.07,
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

/// Pilihan pada lembar aksi foto profil.
enum _AvatarAction { camera, gallery, remove }

/// Avatar profil yang bisa diketuk untuk mengambil foto dari kamera/galeri,
/// menggantinya, atau menghapusnya. Foto Google juga tampil di sini; begitu
/// pengguna mengunggah foto sendiri, server menyimpan file baru dan URL foto
/// lama (termasuk URL Google) tidak dihapus dari sisi eksternal.
class _EditableAvatar extends StatefulWidget {
  const _EditableAvatar({required this.user});

  final AppUser user;

  @override
  State<_EditableAvatar> createState() => _EditableAvatarState();
}

class _EditableAvatarState extends State<_EditableAvatar> {
  static const double _size = 64;

  final ImagePicker _picker = ImagePicker();
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final accent = Theme.of(context).colorScheme.primary;

    return Semantics(
      button: true,
      label: 'Ubah foto profil',
      child: Tooltip(
        message: 'Ubah foto profil',
        child: GestureDetector(
          onTap: _busy ? null : _showActions,
          child: SizedBox(
            width: _size,
            height: _size,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                UserAvatar(
                  name: user.name,
                  url: user.photoUrl,
                  size: _size,
                  background: Colors.white.withOpacity(0.12),
                  foreground: Colors.white,
                  borderColor: Colors.white.withOpacity(0.2),
                  borderWidth: 1,
                ),
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.card, width: 2),
                    ),
                    child: const Icon(
                      Icons.photo_camera_rounded,
                      size: 12,
                      color: Colors.white,
                    ),
                  ),
                ),
                if (_busy)
                  Positioned.fill(
                    child: ClipOval(
                      child: ColoredBox(
                        color: Colors.black.withOpacity(0.45),
                        child: const Center(
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          ),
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

  Future<void> _showActions() async {
    final hasPhoto = widget.user.photoUrl != null;

    final action = await showModalBottomSheet<_AvatarAction>(
      context: context,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
              const SizedBox(height: 18),
              Text(
                'Foto profil',
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              // Kamera tidak tersedia di web; pengguna web cukup memakai
              // galeri/berkas.
              if (!kIsWeb)
                _AvatarSheetTile(
                  icon: Icons.photo_camera_outlined,
                  title: 'Ambil dari kamera',
                  onTap: () =>
                      Navigator.of(sheetContext).pop(_AvatarAction.camera),
                ),
              _AvatarSheetTile(
                icon: Icons.photo_library_outlined,
                title: 'Pilih dari galeri',
                onTap: () =>
                    Navigator.of(sheetContext).pop(_AvatarAction.gallery),
              ),
              if (hasPhoto)
                _AvatarSheetTile(
                  icon: Icons.delete_outline_rounded,
                  title: 'Hapus foto',
                  danger: true,
                  onTap: () =>
                      Navigator.of(sheetContext).pop(_AvatarAction.remove),
                ),
            ],
          ),
        ),
      ),
    );

    if (action == null || !mounted) {
      return;
    }

    if (action == _AvatarAction.camera) {
      await _pickAndUpload(ImageSource.camera);
    } else if (action == _AvatarAction.gallery) {
      await _pickAndUpload(ImageSource.gallery);
    } else if (action == _AvatarAction.remove) {
      await _removePhoto();
    }
  }

  Future<void> _pickAndUpload(ImageSource source) async {
    final state = context.read<AppState>();
    final fromCamera = source == ImageSource.camera;

    XFile? file;
    try {
      file = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 86,
      );
    } catch (_) {
      if (!mounted) return;
      _notify(
        fromCamera
            ? 'Tidak dapat membuka kamera. Periksa izin kamera.'
            : 'Tidak dapat membuka galeri. Periksa izin penyimpanan.',
        isError: true,
      );
      return;
    }

    if (file == null || !mounted) {
      // Pengguna menutup pemilih tanpa memilih apa pun.
      return;
    }

    setState(() => _busy = true);
    try {
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      await state.updateAvatar(bytes: bytes, fileName: file.name);
      if (!mounted) return;
      _notify('Foto profil diperbarui.');
    } catch (error) {
      if (!mounted) return;
      _notify(_errorMessage(error), isError: true);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _removePhoto() async {
    final state = context.read<AppState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(
          'Hapus foto profil?',
          style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Inisial nama akan ditampilkan kembali sebagai foto profil.',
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
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) {
      return;
    }

    setState(() => _busy = true);
    try {
      await state.deleteAvatar();
      if (!mounted) return;
      _notify('Foto profil dihapus.');
    } catch (error) {
      if (!mounted) return;
      _notify(_errorMessage(error), isError: true);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  String _errorMessage(Object error) {
    if (error is ApiException) {
      return error.firstValidationMessage() ?? error.message;
    }
    return 'Gagal memperbarui foto profil. Coba lagi.';
  }

  void _notify(String message, {bool isError = false}) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) {
      return;
    }

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? AppColors.danger : null,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }
}

/// Baris aksi pada lembar foto profil.
class _AvatarSheetTile extends StatelessWidget {
  const _AvatarSheetTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? AppColors.danger : AppColors.text;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 13),
        child: Row(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: color,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
