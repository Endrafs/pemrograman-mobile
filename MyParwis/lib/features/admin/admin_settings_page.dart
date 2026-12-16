import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/glassmorphism.dart';
import '../../models/admin.dart';
import '../../shared/widgets/appearance_sheet.dart';
import '../../shared/widgets/glass_back_button.dart';
import '../../state/app_state.dart';
import 'widgets/admin_widgets.dart';

class AdminSettingsPage extends StatefulWidget {
  const AdminSettingsPage({super.key});

  @override
  State<AdminSettingsPage> createState() => _AdminSettingsPageState();
}

class _AdminSettingsPageState extends State<AdminSettingsPage> {
  static const _accentPresets = <String>[
    '#7C3AED',
    '#0EA5E9',
    '#10B981',
    '#F43F5E',
    '#F59E0B',
  ];

  final _formKey = GlobalKey<FormState>();
  final _companyController = TextEditingController();
  final _taglineController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _whatsappController = TextEditingController();
  final _instagramController = TextEditingController();
  final _addressController = TextEditingController();
  final _accentController = TextEditingController(text: '#7C3AED');
  final _dpController = TextEditingController(text: '50');
  final _bankNameController = TextEditingController();
  final _accountNumberController = TextEditingController();
  final _accountNameController = TextEditingController();

  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _companyController.dispose();
    _taglineController.dispose();
    _descriptionController.dispose();
    _whatsappController.dispose();
    _instagramController.dispose();
    _addressController.dispose();
    _accentController.dispose();
    _dpController.dispose();
    _bankNameController.dispose();
    _accountNumberController.dispose();
    _accountNameController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final settings = await context
          .read<AppState>()
          .adminService
          .fetchSettings();
      if (!mounted) {
        return;
      }
      _apply(settings);
      setState(() => _loading = false);
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _error = error is ApiException
            ? error.message
            : 'Pengaturan gagal dimuat.';
      });
    }
  }

  void _apply(AdminSettings settings) {
    _companyController.text = settings.companyName;
    _taglineController.text = settings.tagline;
    _descriptionController.text = settings.description;
    _whatsappController.text = settings.whatsapp ?? '';
    _instagramController.text = settings.instagram ?? '';
    _addressController.text = settings.address ?? '';
    _accentController.text = settings.accentHex.toUpperCase();
    _dpController.text = '${settings.dpPercentage}';
    _bankNameController.text = settings.bankName ?? '';
    _accountNumberController.text = settings.bankAccountNumber ?? '';
    _accountNameController.text = settings.bankAccountName ?? '';
  }

  Color get _previewAccent {
    final cleaned = _accentController.text.replaceAll('#', '').trim();
    final value = int.tryParse(cleaned, radix: 16);
    if (value == null || cleaned.length != 6) {
      return Theme.of(context).colorScheme.primary;
    }
    return Color(0xFF000000 | value);
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final settings = AdminSettings(
      companyName: _companyController.text.trim(),
      tagline: _taglineController.text.trim(),
      description: _descriptionController.text.trim(),
      accentHex: _accentController.text.trim().toUpperCase(),
      dpPercentage: int.parse(_dpController.text.trim()),
      whatsapp: _whatsappController.text.trim(),
      instagram: _instagramController.text.trim(),
      address: _addressController.text.trim(),
      bankName: _bankNameController.text.trim(),
      bankAccountNumber: _accountNumberController.text.trim(),
      bankAccountName: _accountNameController.text.trim(),
    );

    setState(() => _saving = true);

    try {
      final updated = await context
          .read<AppState>()
          .adminService
          .updateSettings(settings);
      if (!mounted) {
        return;
      }
      _apply(updated);
      await context.read<AppState>().refreshSettings();
      if (!mounted) {
        return;
      }
      setState(() => _saving = false);
      showAdminMessage(context, 'Pengaturan berhasil disimpan.');
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _saving = false);
      showAdminMessage(
        context,
        error is ApiException ? error.message : 'Pengaturan gagal disimpan.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return Scaffold(
      backgroundColor: AppColors.black,
      appBar: AppBar(
        titleSpacing: 8,
        leading: const Center(child: GlassBackButton()),
        title: const Text(
          'Pengaturan Aplikasi',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
      ),
      body: AuroraBackground(accent: accent, child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return AdminErrorPanel(message: _error!, onRetry: _load);
    }

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
        children: [
          _SectionCard(
            delay: 0,
            title: 'Identitas perusahaan',
            caption: 'Nama dan deskripsi yang tampil di aplikasi pelanggan',
            children: [
              TextFormField(
                controller: _companyController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Nama perusahaan',
                  prefixIcon: Icon(Icons.business_rounded),
                ),
                validator: (value) {
                  if ((value ?? '').trim().isEmpty) {
                    return 'Nama perusahaan wajib diisi.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _taglineController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Tagline',
                  prefixIcon: Icon(Icons.campaign_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi singkat',
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SectionCard(
            delay: 70,
            title: 'Kontak & alamat',
            caption: 'Ditampilkan pada halaman profil pelanggan',
            children: [
              TextFormField(
                controller: _whatsappController,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Nomor WhatsApp',
                  prefixIcon: Icon(Icons.chat_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _instagramController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Instagram',
                  prefixIcon: Icon(Icons.camera_alt_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _addressController,
                decoration: const InputDecoration(
                  labelText: 'Alamat',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SectionCard(
            delay: 140,
            title: 'Tampilan',
            caption: 'Warna aksen dipakai di seluruh aplikasi',
            children: [
              Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: _previewAccent,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white.withOpacity(0.25)),
                      boxShadow: [
                        BoxShadow(
                          color: _previewAccent.withOpacity(0.4),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _accentController,
                      textCapitalization: TextCapitalization.characters,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Warna aksen (hex)',
                        hintText: '#7C3AED',
                      ),
                      validator: (value) {
                        final text = (value ?? '').trim();
                        if (!RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(text)) {
                          return 'Gunakan format hex, contoh #7C3AED.';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: _accentPresets.map((hex) {
                  final selected = _accentController.text.toUpperCase() == hex;
                  final color = _colorFromHex(hex);

                  return GestureDetector(
                    onTap: () {
                      setState(() => _accentController.text = hex);
                    },
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected ? Colors.white : Colors.white24,
                          width: selected ? 2.5 : 1,
                        ),
                      ),
                      child: selected
                          ? const Icon(
                              Icons.check_rounded,
                              size: 18,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: () => showAppearanceSheet(context),
                  icon: const Icon(Icons.contrast_rounded, size: 17),
                  label: const Text('Atur tema terang/gelap di perangkat'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SectionCard(
            delay: 210,
            title: 'Pembayaran',
            caption: 'DP dan rekening tujuan transfer pelanggan',
            children: [
              TextFormField(
                controller: _dpController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Persentase DP',
                  suffixText: '%',
                  prefixIcon: Icon(Icons.percent_rounded),
                ),
                validator: (value) {
                  final dp = int.tryParse((value ?? '').trim());
                  if (dp == null || dp < 1 || dp > 100) {
                    return 'Isi angka 1 sampai 100.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _bankNameController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Nama bank',
                  prefixIcon: Icon(Icons.account_balance_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _accountNumberController,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Nomor rekening',
                  prefixIcon: Icon(Icons.credit_card_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _accountNameController,
                decoration: const InputDecoration(
                  labelText: 'Atas nama',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Simpan perubahan'),
          ),
          const SizedBox(height: 10),
          Text(
            'Perubahan warna aksen langsung diterapkan setelah disimpan.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted, fontSize: 10.5),
          ),
        ],
      ),
    );
  }

  Color _colorFromHex(String hex) {
    final value = int.tryParse(hex.replaceAll('#', ''), radix: 16);
    if (value == null) {
      return AppColors.violet;
    }
    return Color(0xFF000000 | value);
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.caption,
    required this.children,
    this.delay = 0,
  });

  final String title;
  final String caption;
  final List<Widget> children;
  final int delay;

  @override
  Widget build(BuildContext context) {
    return AdminReveal(delay: delay, child: _buildCard(context));
  }

  Widget _buildCard(BuildContext context) {
    return LiquidGlass(
      borderRadius: 20,
      blur: 14,
      opacity: 0.07,
      shadow: false,
      padding: const EdgeInsets.all(16),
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
          const SizedBox(height: 2),
          Text(
            caption,
            style: TextStyle(color: AppColors.muted, fontSize: 10.5),
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }
}
