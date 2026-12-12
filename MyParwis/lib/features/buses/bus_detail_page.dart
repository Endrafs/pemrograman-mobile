import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/glassmorphism.dart';
import '../../models/bus.dart';
import '../../shared/widgets/bus_logo_view.dart';
import '../../shared/widgets/bus_photo_view.dart';
import '../../state/app_state.dart';
import '../bookings/booking_form_page.dart';

class BusDetailPage extends StatefulWidget {
  const BusDetailPage({super.key, required this.bus});

  final Bus bus;

  @override
  State<BusDetailPage> createState() => _BusDetailPageState();
}

class _BusDetailPageState extends State<BusDetailPage> {
  late Bus _bus;

  /// Data terbaru dari API; daftar katalog bisa saja dimuat sebelum admin
  /// mengunggah video, jadi detail selalu menyegarkan dirinya sendiri.
  Bus get bus => _bus;

  @override
  void initState() {
    super.initState();
    _bus = widget.bus;
    _refresh();
  }

  Future<void> _refresh() async {
    try {
      final latest = await context.read<AppState>().busService.fetchBus(
        widget.bus.id,
      );
      if (mounted) {
        setState(() => _bus = latest);
      }
    } catch (_) {
      // Tetap tampilkan data dari daftar bila detail gagal dimuat.
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final settings = context.watch<AppState>().settings;

    return Scaffold(
      backgroundColor: AppColors.black,
      body: AuroraBackground(
        accent: accent,
        child: RefreshIndicator(
          onRefresh: _refresh,
          color: accent,
          backgroundColor: AppColors.card,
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
                      _BusHeroMedia(
                        videoUrl:
                            bus.videoPathUrl ?? _directVideoUrl(bus.videoUrl),
                        externalUrl: bus.videoUrl,
                        photoUrl: bus.primaryPhotoUrl,
                        onOpenExternal: bus.videoUrl == null
                            ? null
                            : () => _openUri(context, bus.videoUrl!),
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, AppColors.black],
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
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          BusLogoView(
                            name: bus.name,
                            url: bus.logoUrl,
                            size: 46,
                            radius: 13,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              bus.name,
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(
                                    color: AppColors.text,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.6,
                                  ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: accent.withOpacity(0.14),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: accent.withOpacity(0.3),
                              ),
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
                            label: '${bus.seatCount} kursi',
                          ),
                          _MetaItem(
                            icon: Icons.inventory_2_outlined,
                            label: '${bus.unitCount} unit tersedia',
                          ),
                          if (bus.hasVideo)
                            const _MetaItem(
                              icon: Icons.play_circle_outline_rounded,
                              label: 'Video PO Bus',
                            ),
                        ],
                      ),
                      if (bus.photos.length > 1) ...[
                        const SizedBox(height: 18),
                        SizedBox(
                          height: 74,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: bus.photos.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 8),
                            itemBuilder: (context, index) {
                              final photo = bus.photos[index];
                              return ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: BusPhotoView(
                                  url: photo.url,
                                  width: 104,
                                  height: 74,
                                  borderRadius: BorderRadius.circular(12),
                                  iconSize: 24,
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      LiquidGlass(
                        borderRadius: 20,
                        blur: 18,
                        opacity: 0.09,
                        tint:
                            Color.lerp(AppColors.card, accent, 0.18) ??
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
                                  Text(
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
                                  Text(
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
                        const _SectionTitle(title: 'Fasilitas Bus'),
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
                                        style: TextStyle(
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
                        const _SectionTitle(title: 'Tentang PO Bus'),
                        const SizedBox(height: 10),
                        Text(
                          bus.description!,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                      if (bus.address != null && bus.address!.isNotEmpty) ...[
                        const SizedBox(height: 28),
                        const _SectionTitle(title: 'Alamat PO Bus'),
                        const SizedBox(height: 10),
                        LiquidGlass(
                          borderRadius: 16,
                          blur: 14,
                          opacity: 0.05,
                          shadow: false,
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.location_on_outlined,
                                size: 18,
                                color: accent,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  bus.address!,
                                  style: TextStyle(
                                    color: AppColors.text,
                                    fontSize: 12.5,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (bus.hasContacts) ...[
                        const SizedBox(height: 28),
                        const _SectionTitle(title: 'Hubungi Reservasi'),
                        const SizedBox(height: 10),
                        _ContactSection(bus: bus, accent: accent),
                      ],
                      const SizedBox(height: 28),
                      const _SectionTitle(title: 'Ketentuan & Pembayaran'),
                      const SizedBox(height: 12),
                      LiquidGlass(
                        borderRadius: 18,
                        blur: 16,
                        opacity: 0.06,
                        shadow: false,
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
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
                              subtitle: 'Dibayar sebelum keberangkatan dan diverifikasi admin.',
                            ),
                            if (bus.paymentTerms != null &&
                                bus.paymentTerms!.isNotEmpty) ...[
                              const SizedBox(height: 16),
                              const Divider(),
                              const SizedBox(height: 12),
                              _TermsText(text: bus.paymentTerms!),
                            ],
                          ],
                        ),
                      ),
                      if (bus.terms != null && bus.terms!.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        LiquidGlass(
                          borderRadius: 18,
                          blur: 16,
                          opacity: 0.06,
                          shadow: false,
                          padding: const EdgeInsets.all(16),
                          child: _TermsText(text: bus.terms!),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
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
                    Text(
                      'Total per hari',
                      style: TextStyle(color: AppColors.muted, fontSize: 11),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      bus.priceLabel,
                      style: TextStyle(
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
                    'Pesan PO Bus',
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

  Future<void> _openUri(BuildContext context, String value) async {
    final uri = normalizeUri(value);
    if (uri == null) {
      return;
    }

    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tautan tidak dapat dibuka.')),
      );
    }
  }
}

String? _directVideoUrl(String? raw) {
  final value = raw?.trim();
  if (value == null || value.isEmpty) {
    return null;
  }

  final uri = Uri.tryParse(value);
  if (uri == null) {
    return null;
  }

  // Google Drive share links tidak bisa diputar langsung oleh browser
  // (kena ORB), tetapi tautan unduhan Drive bisa dipakai Android/desktop.
  // Di web, server sudah mengunduhnya ke `video_path` sehingga hero memakai
  // berkas lokal. Normalisasi ini tetap berguna bila impor server belum jalan.
  final host = uri.host.toLowerCase();
  if (host == 'drive.google.com' ||
      host == 'docs.google.com' ||
      host == 'drive.usercontent.google.com') {
    final id = _driveFileId(uri);
    if (id != null) {
      return 'https://drive.usercontent.google.com/download?id=$id&export=download';
    }
    return null;
  }

  final path = uri.path.toLowerCase();
  if (path.endsWith('.mp4') || path.endsWith('.webm')) {
    return value;
  }

  return null;
}

String? _driveFileId(Uri uri) {
  final segments = uri.pathSegments;
  final index = segments.indexOf('d');
  if (index >= 0 && index + 1 < segments.length) {
    final candidate = segments[index + 1];
    if (candidate.isNotEmpty &&
        RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(candidate)) {
      return candidate;
    }
  }

  final queryId = uri.queryParameters['id'];
  if (queryId != null &&
      queryId.isNotEmpty &&
      RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(queryId)) {
    return queryId;
  }

  return null;
}

/// Tautan yang bisa diputar sebagai video di dalam aplikasi (Drive/direct).
bool _isInlineVideoUrl(String? raw) => _directVideoUrl(raw) != null;

Uri? normalizeUri(String raw, {String? type}) {
  var value = raw.trim();
  if (value.isEmpty) {
    return null;
  }

  switch (type) {
    case 'whatsapp':
      var digits = value.replaceAll(RegExp(r'[^0-9]'), '');
      if (digits.startsWith('0')) {
        digits = '62${digits.substring(1)}';
      }
      return Uri.tryParse('https://wa.me/$digits');
    case 'instagram':
      if (value.startsWith('http://') || value.startsWith('https://')) {
        return Uri.tryParse(value);
      }
      value = value.replaceFirst(RegExp(r'^@'), '');
      return Uri.tryParse('https://instagram.com/$value');
    case 'email':
      return Uri.tryParse('mailto:$value');
    case 'facebook':
      if (value.startsWith('http://') || value.startsWith('https://')) {
        return Uri.tryParse(value);
      }
      return Uri.tryParse(
        'https://www.facebook.com/search/top?q=${Uri.encodeComponent(value)}',
      );
    default:
      if (!value.startsWith('http://') && !value.startsWith('https://')) {
        value = 'https://$value';
      }
      return Uri.tryParse(value);
  }
}

class _ContactSection extends StatelessWidget {
  const _ContactSection({required this.bus, required this.accent});

  final Bus bus;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final items = <_ContactItem>[];

    if (bus.whatsapp?.isNotEmpty ?? false) {
      items.add(
        _ContactItem(
          icon: Icons.chat_bubble_outline_rounded,
          label: 'WhatsApp',
          value: bus.whatsapp!,
          uri: normalizeUri(bus.whatsapp!, type: 'whatsapp'),
        ),
      );
    }
    if (bus.instagram?.isNotEmpty ?? false) {
      items.add(
        _ContactItem(
          icon: Icons.camera_alt_outlined,
          label: 'Instagram',
          value: bus.instagram!,
          uri: normalizeUri(bus.instagram!, type: 'instagram'),
        ),
      );
    }
    if (bus.email?.isNotEmpty ?? false) {
      items.add(
        _ContactItem(
          icon: Icons.mail_outline_rounded,
          label: 'Email',
          value: bus.email!,
          uri: normalizeUri(bus.email!, type: 'email'),
        ),
      );
    }
    if (bus.facebook?.isNotEmpty ?? false) {
      items.add(
        _ContactItem(
          icon: Icons.facebook_outlined,
          label: 'Facebook',
          value: bus.facebook!,
          uri: normalizeUri(bus.facebook!, type: 'facebook'),
        ),
      );
    }
    if (bus.officialLink?.isNotEmpty ?? false) {
      items.add(
        _ContactItem(
          icon: Icons.language_rounded,
          label: 'Link Resmi',
          value: bus.officialLink!,
          uri: normalizeUri(bus.officialLink!),
        ),
      );
    }

    return Column(
      children: [
        for (var index = 0; index < items.length; index++) ...[
          if (index > 0) const SizedBox(height: 8),
          _ContactTile(item: items[index], accent: accent),
        ],
      ],
    );
  }
}

class _ContactItem {
  const _ContactItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.uri,
  });

  final IconData icon;
  final String label;
  final String value;
  final Uri? uri;
}

class _ContactTile extends StatelessWidget {
  const _ContactTile({required this.item, required this.accent});

  final _ContactItem item;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return LiquidGlass(
      borderRadius: 16,
      blur: 14,
      opacity: 0.05,
      shadow: false,
      padding: EdgeInsets.zero,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: item.uri == null
              ? null
              : () async {
                  final opened = await launchUrl(
                    item.uri!,
                    mode: LaunchMode.externalApplication,
                  );
                  if (!opened && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Kontak tidak dapat dibuka.'),
                      ),
                    );
                  }
                },
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: accent.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(item.icon, size: 18, color: accent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.label,
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 10.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.open_in_new_rounded,
                  size: 16,
                  color: accent.withOpacity(0.8),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Video hero di atas nama PO Bus: otomatis diputar, tanpa suara, dan looping.
/// Foto utama tetap dipakai sebagai fallback saat video belum siap/gagal.
/// Hanya tautan non-video (mis. YouTube) yang menampilkan tombol putar untuk
/// membuka browser; tautan Drive/MP4/WebM tidak pernah menampilkan tombol play.
class _BusHeroMedia extends StatefulWidget {
  const _BusHeroMedia({
    required this.videoUrl,
    required this.externalUrl,
    required this.photoUrl,
    this.onOpenExternal,
  });

  final String? videoUrl;
  final String? externalUrl;
  final String? photoUrl;
  final VoidCallback? onOpenExternal;

  @override
  State<_BusHeroMedia> createState() => _BusHeroMediaState();
}

class _BusHeroMediaState extends State<_BusHeroMedia> {
  VideoPlayerController? _controller;
  bool _ready = false;
  bool _failed = false;

  bool get _showExternalAction =>
      widget.onOpenExternal != null &&
      (widget.externalUrl?.trim().isNotEmpty ?? false) &&
      !_isInlineVideoUrl(widget.externalUrl) &&
      (widget.videoUrl == null || _failed);

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  @override
  void didUpdateWidget(covariant _BusHeroMedia oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoUrl == widget.videoUrl) {
      return;
    }

    // Detail page menyegarkan data dari API; muat ulang video bila URL berubah.
    _controller?.dispose();
    _controller = null;
    _ready = false;
    _failed = false;
    _initialize();
  }

  Future<void> _initialize() async {
    final rawUrl = widget.videoUrl;
    if (rawUrl == null || rawUrl.trim().isEmpty) {
      return;
    }

    final uri = Uri.tryParse(rawUrl);
    if (uri == null) {
      setState(() => _failed = true);
      return;
    }

    final controller = VideoPlayerController.networkUrl(
      uri,
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );

    try {
      await controller.initialize();
      await controller.setVolume(0);
      await controller.setLooping(true);
      await controller.play();

      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _controller = controller;
        _ready = true;
      });
    } catch (_) {
      await controller.dispose();
      if (mounted) {
        setState(() => _failed = true);
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;

    return Stack(
      fit: StackFit.expand,
      children: [
        BusPhotoView(
          url: widget.photoUrl,
          height: 280,
          borderRadius: BorderRadius.zero,
          iconSize: 80,
        ),
        if (_ready && controller != null)
          Positioned.fill(
            child: ClipRect(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: controller.value.size.width <= 0
                      ? 16
                      : controller.value.size.width,
                  height: controller.value.size.height <= 0
                      ? 9
                      : controller.value.size.height,
                  child: VideoPlayer(controller),
                ),
              ),
            ),
          ),
        if (_showExternalAction)
          Positioned.fill(
            child: Material(
              color: Colors.black.withOpacity(0.18),
              child: InkWell(
                onTap: widget.onOpenExternal,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.55),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: Colors.white.withOpacity(0.3)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.play_circle_fill_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Tonton video',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _TermsText extends StatelessWidget {
  const _TermsText({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.info_outline_rounded,
          size: 17,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 12,
              height: 1.55,
            ),
          ),
        ),
      ],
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
      style: TextStyle(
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
        Text(label, style: TextStyle(color: AppColors.muted, fontSize: 12)),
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
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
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
