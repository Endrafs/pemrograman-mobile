import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/glassmorphism.dart';
import '../../shared/widgets/brand_mark.dart';
import '../../state/app_state.dart';
import 'register_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _submitting = false;
  bool _checkingConnection = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    final state = context.read<AppState>();

    try {
      await state.login(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _error = _messageFor(error));
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  String _messageFor(Object error) {
    if (error is ApiException) {
      return error.firstValidationMessage() ?? error.message;
    }
    return 'Tidak dapat masuk saat ini. Silakan coba lagi.';
  }

  void _fillDemoAccount() {
    setState(() {
      _emailController.text = 'rian@myparwis.test';
      _passwordController.text = 'password';
      _error = null;
    });
  }

  Future<void> _checkConnection() async {
    FocusScope.of(context).unfocus();
    setState(() => _checkingConnection = true);

    final state = context.read<AppState>();
    final message = await state.checkConnection();

    if (!mounted) {
      return;
    }

    setState(() => _checkingConnection = false);
    _showStatusSnackBar(
      message,
      connected: message.startsWith('Server MyParwis terhubung'),
    );
  }

  void _showStatusSnackBar(String message, {required bool connected}) {
    final foreground = connected
        ? const Color(0xFF86EFAC)
        : const Color(0xFFFCA5A5);
    final background = connected
        ? const Color(0xFF0E2A19)
        : const Color(0xFF351114);

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                connected
                    ? Icons.check_circle_outline_rounded
                    : Icons.error_outline_rounded,
                size: 18,
                color: foreground,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(color: foreground, fontSize: 12.5),
                ),
              ),
            ],
          ),
          backgroundColor: background,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: foreground.withOpacity(0.28)),
          ),
        ),
      );
  }

  Future<void> _openServerSettings() async {
    final state = context.read<AppState>();
    final controller = TextEditingController(text: state.apiBaseUrl);
    final formKey = GlobalKey<FormState>();
    String? savedUrl;

    try {
      savedUrl = await showDialog<String>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Alamat server'),
            content: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'HP fisik via USB: aktifkan adb reverse lalu pakai '
                      'http://127.0.0.1:8000/api. Via Wi-Fi: gunakan IP '
                      'komputer dan pastikan satu jaringan.',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 12.5,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      key: const Key('server_url_field'),
                      controller: controller,
                      keyboardType: TextInputType.url,
                      autofillHints: const [AutofillHints.url],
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
                    const SizedBox(height: 6),
                    InkWell(
                      onTap: () {
                        controller.text = 'http://127.0.0.1:8000/api';
                      },
                      borderRadius: BorderRadius.circular(10),
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 6),
                        child: Text(
                          'Gunakan alamat USB/adb reverse (127.0.0.1)',
                          style: TextStyle(
                            color: AppColors.violetLight,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: () {
                        controller.text = 'http://10.0.2.2:8000/api';
                      },
                      borderRadius: BorderRadius.circular(10),
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 6),
                        child: Text(
                          'Gunakan alamat emulator (10.0.2.2)',
                          style: TextStyle(
                            color: AppColors.violetLight,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Batal'),
              ),
              FilledButton(
                key: const Key('server_url_save'),
                onPressed: () async {
                  if (!(formKey.currentState?.validate() ?? false)) {
                    return;
                  }

                  try {
                    final saved = await state.updateApiBaseUrl(controller.text);
                    if (dialogContext.mounted) {
                      Navigator.of(dialogContext).pop(saved);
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
    } finally {
      controller.dispose();
    }

    if (savedUrl == null || !mounted) {
      return;
    }

    setState(() {});
    final message = await state.checkConnection();
    if (!mounted) {
      return;
    }
    _showStatusSnackBar(
      message,
      connected: message.startsWith('Server MyParwis terhubung'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final accent = Theme.of(context).colorScheme.primary;

    return Scaffold(
      backgroundColor: AppColors.black,
      body: AuroraBackground(
        accent: accent,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: AutofillGroup(
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const BrandMark(
                          size: 52,
                          showWordmark: true,
                          wordmarkSize: 24,
                        ),
                        const SizedBox(height: 40),
                        Text(
                          'Selamat datang kembali',
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(color: AppColors.text),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Masuk untuk melanjutkan perjalanan wisata bersama MyParwis.',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 28),
                        TextFormField(
                          key: const Key('login_email'),
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.email],
                          decoration: const InputDecoration(
                            labelText: 'Email',
                            hintText: 'nama@email.com',
                            prefixIcon: Icon(Icons.mail_outline_rounded),
                          ),
                          validator: (value) {
                            final text = value?.trim() ?? '';
                            if (text.isEmpty) {
                              return 'Email wajib diisi.';
                            }
                            if (!text.contains('@') || !text.contains('.')) {
                              return 'Format email tidak valid.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          key: const Key('login_password'),
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.password],
                          onFieldSubmitted: (_) => _submit(),
                          decoration: InputDecoration(
                            labelText: 'Password',
                            hintText: 'Minimal 6 karakter',
                            prefixIcon: const Icon(Icons.lock_outline_rounded),
                            suffixIcon: IconButton(
                              tooltip: _obscurePassword
                                  ? 'Tampilkan password'
                                  : 'Sembunyikan password',
                              onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                              ),
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Password wajib diisi.';
                            }
                            if (value.length < 6) {
                              return 'Password minimal 6 karakter.';
                            }
                            return null;
                          },
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 16),
                          _ErrorBanner(message: _error!),
                        ],
                        const SizedBox(height: 24),
                        SizedBox(
                          height: 54,
                          child: FilledButton(
                            key: const Key('login_submit'),
                            onPressed: _submitting ? null : _submit,
                            style: FilledButton.styleFrom(
                              backgroundColor: accent,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: accent.withOpacity(0.5),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              textStyle: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            child: _submitting
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.4,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text('Masuk'),
                          ),
                        ),
                        const SizedBox(height: 18),
                        _DemoAccountCard(onFill: _fillDemoAccount),
                        const SizedBox(height: 6),
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            TextButton.icon(
                              key: const Key('login_check_connection'),
                              onPressed: _checkingConnection
                                  ? null
                                  : _checkConnection,
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.muted,
                                textStyle: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              icon: _checkingConnection
                                  ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.wifi_tethering_rounded,
                                      size: 16,
                                    ),
                              label: const Text('Tes koneksi server'),
                            ),
                            TextButton.icon(
                              key: const Key('login_server_settings'),
                              onPressed: _submitting
                                  ? null
                                  : _openServerSettings,
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.muted,
                                textStyle: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              icon: const Icon(Icons.dns_outlined, size: 16),
                              label: const Text('Ubah server'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Server: ${state.apiBaseUrl}',
                          key: const Key('login_server_url'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 10.5,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'Belum punya akun?',
                              style: TextStyle(
                                color: AppColors.muted,
                                fontSize: 13,
                              ),
                            ),
                            TextButton(
                              onPressed: _submitting
                                  ? null
                                  : () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => const RegisterPage(),
                                      ),
                                    ),
                              style: TextButton.styleFrom(
                                foregroundColor: accent,
                                textStyle: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              child: const Text('Daftar sekarang'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.danger.withOpacity(0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.danger.withOpacity(0.30)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 18,
            color: Color(0xFFFCA5A5),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Color(0xFFFCA5A5),
                fontSize: 12.5,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DemoAccountCard extends StatelessWidget {
  const _DemoAccountCard({required this.onFill});

  final VoidCallback onFill;

  @override
  Widget build(BuildContext context) {
    return LiquidGlass(
      borderRadius: 18,
      blur: 16,
      opacity: 0.07,
      shadow: false,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary.withOpacity(0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.science_outlined,
              size: 20,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Akun demo',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'rian@myparwis.test • password',
                  style: TextStyle(color: AppColors.muted, fontSize: 11.5),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onFill,
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.primary,
              minimumSize: const Size(0, 32),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('Isi'),
          ),
        ],
      ),
    );
  }
}
