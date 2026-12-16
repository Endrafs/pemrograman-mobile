import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/glassmorphism.dart';
import '../../services/health_service.dart';
import '../../shared/widgets/glass_back_button.dart';
import '../../state/app_state.dart';

/// Halaman status server: menampilkan kondisi API dan database secara
/// terpisah, serta memungkinkan pengguna mengganti alamat server.
class StatusServerPage extends StatefulWidget {
  const StatusServerPage({super.key});

  @override
  State<StatusServerPage> createState() => _StatusServerPageState();
}

class _StatusServerPageState extends State<StatusServerPage> {
  StatusServer? _status;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _muat());
  }

  Future<void> _muat() async {
    if (!mounted) {
      return;
    }
    final state = context.read<AppState>();
    setState(() => _loading = true);

    final status = await cekServer(baseUrl: state.apiBaseUrl);
    if (!mounted) {
      return;
    }
    setState(() {
      _status = status;
      _loading = false;
    });
  }

  Future<void> _ubahAlamat(BuildContext context) async {
    final state = context.read<AppState>();
    final controller = TextEditingController(text: state.apiBaseUrl);
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: Text(
            'Ubah alamat server',
            style: TextStyle(
              color: AppColors.text,
              fontWeight: FontWeight.w700,
            ),
          ),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  key: const Key('status_server_url_field'),
                  controller: controller,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: const InputDecoration(
                    labelText: 'URL API',
                    hintText: 'http://192.168.0.9:8000/api',
                    prefixIcon: Icon(Icons.dns_outlined),
                  ),
                  validator: (value) {
                    final text = value?.trim() ?? '';
                    if (text.isEmpty) {
                      return 'Alamat server wajib diisi.';
                    }
                    if (!AppConfig.isValidBaseUrl(text)) {
                      return 'Contoh: http://192.168.0.9:8000/api';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                Text(
                  AppConfig.physicalDeviceHint,
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 10.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Batal'),
            ),
            FilledButton(
              key: const Key('status_server_url_save'),
              onPressed: () async {
                if (!(formKey.currentState?.validate() ?? false)) {
                  return;
                }
                try {
                  final normalized = await state.updateApiBaseUrl(
                    controller.text,
                  );
                  if (dialogContext.mounted) {
                    Navigator.of(dialogContext).pop(normalized);
                  }
                } catch (error) {
                  if (!dialogContext.mounted) {
                    return;
                  }
                  final message = error is ApiException
                      ? error.message
                      : 'Alamat server gagal disimpan.';
                  ScaffoldMessenger.of(dialogContext)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(
                        content: Text(message),
                        backgroundColor: const Color(0xFF351114),
                      ),
                    );
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );

    if (saved != null && mounted) {
      await _muat();
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final state = context.watch<AppState>();
    final status = _status;

    return Scaffold(
      backgroundColor: AppColors.black,
      appBar: AppBar(
        titleSpacing: 20,
        leading: const Center(child: GlassBackButton()),
        title: const Text(
          'Status Server',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _loading ? null : _muat,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: AuroraBackground(
        accent: accent,
        child: RefreshIndicator(
          onRefresh: _muat,
          color: accent,
          backgroundColor: AppColors.card,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              _AddressCard(
                address: state.apiBaseUrl,
                onEdit: () => _ubahAlamat(context),
              ),
              const SizedBox(height: 16),
              if (_loading && status == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 60),
                  child: Center(child: CircularProgressIndicator()),
                )
              else ...[
                _OverallBanner(status: status, loading: _loading),
                const SizedBox(height: 16),
                _StatusCard(
                  icon: Icons.cloud_outlined,
                  title: 'API MyParwis',
                  subtitle: status?.statusCode == null
                      ? 'FastAPI • port 8000'
                      : 'FastAPI • HTTP ${status!.statusCode}',
                  online: status?.apiOnline ?? false,
                  labels: const ['Online', 'Offline'],
                  trailing: status?.latencyMs == null
                      ? null
                      : '${status!.latencyMs} ms',
                ),
                const SizedBox(height: 12),
                _StatusCard(
                  icon: Icons.storage_outlined,
                  title: 'Database MySQL',
                  subtitle: _databaseSubtitle(status),
                  online: status?.databaseOnline ?? false,
                  labels: const ['Terhubung', 'Tidak terhubung'],
                  trailing: status?.mysqlVersion,
                ),
                const SizedBox(height: 12),
                _StatusCard(
                  icon: Icons.credit_card_outlined,
                  title: 'Midtrans',
                  subtitle: _midtransSubtitle(status),
                  online: status?.midtransConfigured ?? false,
                  labels: const ['Aktif', 'Simulasi'],
                  trailing: status?.midtransMode,
                ),
                if (status?.message != null) ...[
                  const SizedBox(height: 12),
                  _MessageCard(message: status!.message!),
                ],
                const SizedBox(height: 16),
                _DetailsCard(status: status),
              ],
              const SizedBox(height: 24),
              SizedBox(
                height: 50,
                child: FilledButton.icon(
                  onPressed: () => _ubahAlamat(context),
                  icon: const Icon(Icons.dns_outlined, size: 18),
                  label: const Text('Ubah alamat server'),
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  'Diperiksa dari ${state.apiBaseUrl}/health',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted, fontSize: 10.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _databaseSubtitle(StatusServer? status) {
    if (status == null) {
      return 'MySQL 8 • belum diperiksa';
    }
    if (status.databaseOnline) {
      final version = status.mysqlVersion;
      return version == null || version.isEmpty
          ? 'MySQL • terhubung'
          : 'MySQL $version';
    }
    return 'MySQL • tidak terhubung';
  }

  String _midtransSubtitle(StatusServer? status) {
    if (status == null) {
      return 'Belum diperiksa';
    }
    if (!status.midtransConfigured) {
      return 'Server key belum diisi • mode simulasi';
    }
    final mode = status.midtransMode == 'production' ? 'Production' : 'Sandbox';
    if (!status.midtransClientConfigured) {
      return 'Server key terpasang • client key belum diisi';
    }
    return '$mode • server & client key terpasang';
  }
}

class _AddressCard extends StatelessWidget {
  const _AddressCard({required this.address, required this.onEdit});

  final String address;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return LiquidGlass(
      borderRadius: 20,
      blur: 16,
      opacity: 0.06,
      padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
      child: Row(
        children: [
          Icon(Icons.dns_outlined, size: 20, color: accent),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Alamat server aktif',
                  style: TextStyle(color: AppColors.muted, fontSize: 11),
                ),
                const SizedBox(height: 3),
                Text(
                  address,
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Ubah alamat',
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined, size: 18),
          ),
        ],
      ),
    );
  }
}

class _OverallBanner extends StatelessWidget {
  const _OverallBanner({required this.status, required this.loading});

  final StatusServer? status;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final healthy = status?.apiOnline == true && status?.databaseOnline == true;
    final color = status == null
        ? AppColors.muted
        : healthy
        ? AppColors.success
        : AppColors.danger;
    final title = status == null
        ? 'Memeriksa server…'
        : healthy
        ? 'Semua sistem normal'
        : status!.apiOnline
        ? 'API aktif, database bermasalah'
        : 'Server tidak dapat dihubungi';
    final subtitle = status == null
        ? 'Menghubungi /health pada alamat server.'
        : 'Diperiksa ${_clock(status!.waktuServer)}';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withOpacity(0.16),
              shape: BoxShape.circle,
            ),
            child: loading
                ? Padding(
                    padding: const EdgeInsets.all(12),
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: color,
                    ),
                  )
                : Icon(
                    healthy
                        ? Icons.check_circle_outline_rounded
                        : Icons.error_outline_rounded,
                    color: color,
                    size: 24,
                  ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: color,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 11.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _clock(String? iso) {
    if (iso == null || iso.isEmpty) {
      return 'baru saja';
    }
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) {
      return iso;
    }
    final local = parsed.toLocal();
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(local.day)}/${two(local.month)}/${local.year} '
        '${two(local.hour)}:${two(local.minute)}:${two(local.second)}';
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.online,
    required this.labels,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool online;
  final List<String> labels;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final color = online ? AppColors.success : AppColors.danger;

    return LiquidGlass(
      borderRadius: 20,
      blur: 16,
      opacity: 0.06,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withOpacity(0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 21),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: TextStyle(color: AppColors.muted, fontSize: 11.5),
                ),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            Text(
              trailing!,
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: color.withOpacity(0.14),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: color.withOpacity(0.35)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  online ? labels[0] : labels[1],
                  style: TextStyle(
                    color: color,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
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

class _MessageCard extends StatelessWidget {
  const _MessageCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.warning;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.30)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: AppColors.text,
                fontSize: 11.5,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailsCard extends StatelessWidget {
  const _DetailsCard({required this.status});

  final StatusServer? status;

  @override
  Widget build(BuildContext context) {
    final rows = <MapEntry<String, String>>[
      MapEntry('Alamat server', status?.baseUrl ?? '-'),
      MapEntry('Waktu server', status?.waktuServer ?? '-'),
      MapEntry(
        'Versi MySQL',
        status?.mysqlVersion ?? (status == null ? '-' : 'tidak tersedia'),
      ),
      MapEntry(
        'Latensi',
        status?.latencyMs == null ? '-' : '${status!.latencyMs} ms',
      ),
      MapEntry('Kode HTTP', status?.statusCode?.toString() ?? '-'),
    ];

    return LiquidGlass(
      borderRadius: 20,
      blur: 16,
      opacity: 0.06,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      rows[i].key,
                      style: TextStyle(color: AppColors.muted, fontSize: 12),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Flexible(
                    child: Text(
                      rows[i].value,
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
