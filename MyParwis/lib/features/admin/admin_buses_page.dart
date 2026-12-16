import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/layout_metrics.dart';
import '../../core/utils/formatters.dart';
import '../../models/bus.dart';
import '../../shared/widgets/bus_logo_view.dart';
import '../../state/app_state.dart';
import 'widgets/admin_widgets.dart';

class AdminBusesTab extends StatefulWidget {
  const AdminBusesTab({
    super.key,
    required this.refresh,
    required this.onChanged,
    this.formRequest,
  });

  final Listenable refresh;
  final VoidCallback onChanged;
  final Listenable? formRequest;

  @override
  State<AdminBusesTab> createState() => _AdminBusesTabState();
}

class _AdminBusesTabState extends State<AdminBusesTab> {
  final TextEditingController _searchController = TextEditingController();

  List<Bus> _buses = const [];
  bool _loading = true;
  String? _error;
  String _filter = 'all';
  String _categoryFilter = 'all';
  String _query = '';

  @override
  void initState() {
    super.initState();
    widget.refresh.addListener(_onRefresh);
    widget.formRequest?.addListener(_onFormRequest);
    _load();
  }

  @override
  void dispose() {
    widget.refresh.removeListener(_onRefresh);
    widget.formRequest?.removeListener(_onFormRequest);
    _searchController.dispose();
    super.dispose();
  }

  void _onRefresh() {
    if (mounted) {
      _load(silent: true);
    }
  }

  void _onFormRequest() {
    if (!mounted) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _openForm();
      }
    });
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final buses = await context.read<AppState>().adminService.fetchBuses();
      if (!mounted) {
        return;
      }
      setState(() {
        _buses = buses;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      if (silent && _buses.isNotEmpty) {
        return;
      }
      setState(() {
        _loading = false;
        _error = error is ApiException
            ? error.message
            : 'Daftar PO Bus gagal dimuat.';
      });
    }
  }

  Future<void> _openForm([Bus? bus]) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.card,
      builder: (context) => AdminBusForm(bus: bus),
    );

    if (saved == true) {
      widget.onChanged();
    }
  }

  Future<void> _delete(Bus bus) async {
    final ok = await confirmAdminAction(
      context,
      title: 'Hapus PO Bus',
      message:
          'PO Bus "${bus.name}" akan dihapus permanen. PO Bus yang memiliki riwayat pesanan tidak dapat dihapus.',
      confirmLabel: 'Hapus',
      destructive: true,
    );
    if (!ok || !mounted) {
      return;
    }

    try {
      await context.read<AppState>().adminService.deleteBus(bus.id);
      if (!mounted) {
        return;
      }
      showAdminMessage(context, 'PO Bus berhasil dihapus.');
      widget.onChanged();
    } catch (error) {
      if (!mounted) {
        return;
      }
      showAdminMessage(
        context,
        error is ApiException ? error.message : 'PO Bus gagal dihapus.',
        isError: true,
      );
    }
  }

  int _count(String status) {
    if (status == 'all') {
      return _buses.length;
    }
    return _buses.where((bus) => bus.status == status).length;
  }

  List<Bus> get _visibleBuses {
    final query = _query.trim().toLowerCase();

    return _buses.where((bus) {
      if (_filter != 'all' && bus.status != _filter) {
        return false;
      }
      if (_categoryFilter != 'all' && bus.category != _categoryFilter) {
        return false;
      }
      if (query.isEmpty) {
        return true;
      }

      final haystack = [
        bus.name,
        bus.plateNumber ?? '',
        bus.address ?? '',
        bus.categoryLabel,
      ].join(' ').toLowerCase();

      return haystack.contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _buses.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null && _buses.isEmpty) {
      return AdminErrorPanel(message: _error!, onRetry: () => _load());
    }

    final visible = _visibleBuses;
    final accent = Theme.of(context).colorScheme.primary;

    return RefreshIndicator(
      onRefresh: () => _load(),
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          floatingNavScrollPadding(context),
        ),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kelola PO Bus',
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${_buses.length} PO Bus terdaftar',
                      style: TextStyle(color: AppColors.muted, fontSize: 10.5),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: () => _openForm(),
                icon: const Icon(Icons.add_rounded, size: 17),
                label: const Text('Tambah'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          AdminSearchField(
            controller: _searchController,
            hint: 'Cari nama / alamat PO Bus',
            onChanged: (value) => setState(() => _query = value),
            onClear: () {
              _searchController.clear();
              setState(() => _query = '');
            },
            trailing: PopupMenuButton<String>(
              tooltip: 'Filter status PO Bus',
              onSelected: (value) => setState(() => _filter = value),
              color: AppColors.cardAlt,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'all', child: Text('Semua PO Bus')),
                PopupMenuItem(value: 'active', child: Text('Aktif')),
                PopupMenuItem(value: 'maintenance', child: Text('Perawatan')),
                PopupMenuItem(value: 'inactive', child: Text('Nonaktif')),
              ],
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: AppColors.border),
                ),
                child: Icon(
                  Icons.tune_rounded,
                  size: 19,
                  color: AppColors.muted,
                ),
              ),
            ),
          ),
          const SizedBox(height: 11),
          AdminFilterBar(
            filters: [
              AdminFilter(label: 'Semua (${_count('all')})', value: 'all'),
              AdminFilter(
                label: 'Aktif (${_count('active')})',
                value: 'active',
              ),
              AdminFilter(
                label: 'Perawatan (${_count('maintenance')})',
                value: 'maintenance',
              ),
              AdminFilter(
                label: 'Nonaktif (${_count('inactive')})',
                value: 'inactive',
              ),
            ],
            selected: _filter,
            onSelected: (value) => setState(() => _filter = value),
          ),
          const SizedBox(height: 8),
          AdminFilterBar(
            filters: const [
              AdminFilter(label: 'Semua Tipe', value: 'all'),
              AdminFilter(label: 'Big Bus', value: 'big_bus'),
              AdminFilter(label: 'Medium Bus', value: 'medium_bus'),
            ],
            selected: _categoryFilter,
            onSelected: (value) => setState(() => _categoryFilter = value),
          ),
          const SizedBox(height: 14),
          if (visible.isEmpty)
            const AdminEmptyPanel(
              icon: Icons.directions_bus_outlined,
              title: 'Tidak ada PO Bus',
              message: 'Belum ada PO Bus yang cocok dengan pencarian atau filter ini.',
            )
          else
            ...visible.asMap().entries.map(
              (entry) => Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: AdminReveal(
                  delay: (entry.key * 45).clamp(0, 270),
                  offset: 10,
                  child: _AdminBusCard(
                    bus: entry.value,
                    accent: accent,
                    onEdit: () => _openForm(entry.value),
                    onDelete: () => _delete(entry.value),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _AdminBusCard extends StatelessWidget {
  const _AdminBusCard({
    required this.bus,
    required this.accent,
    required this.onEdit,
    required this.onDelete,
  });

  final Bus bus;
  final Color accent;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final photo = bus.primaryPhotoUrl;

    return AdminGlassCard(
      onTap: onEdit,
      padding: const EdgeInsets.all(10),
      borderRadius: 16,
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: SizedBox(
              width: 82,
              height: 62,
              child: (photo == null || photo.isEmpty)
                  ? Container(
                      color: AppColors.cardAlt,
                      child: Icon(
                        Icons.directions_bus_filled_rounded,
                        color: AppColors.muted,
                        size: 24,
                      ),
                    )
                  : CachedNetworkImage(
                      imageUrl: photo,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Container(
                        color: AppColors.cardAlt,
                        child: const Center(
                          child: SizedBox(
                            width: 17,
                            height: 17,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      ),
                      errorWidget: (context, url, error) => Container(
                        color: AppColors.cardAlt,
                        child: Icon(
                          Icons.broken_image_outlined,
                          color: AppColors.muted,
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        bus.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    AdminStatusPill(
                      status: bus.status,
                      label:
                          bus.statusLabel ??
                          (bus.status == 'active' ? 'Aktif' : bus.status),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    bus.categoryLabel,
                    '${bus.seatCount} seat',
                    '${bus.unitCount} unit',
                  ].join(' • '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.muted, fontSize: 10),
                ),
                const SizedBox(height: 4),
                Text(
                  '${formatCurrency(bus.pricePerDay)}/hari',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: accent,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _BusActionButton(
                icon: Icons.edit_outlined,
                tooltip: 'Edit ${bus.name}',
                color: accent,
                onTap: onEdit,
              ),
              const SizedBox(width: 5),
              _BusActionButton(
                icon: Icons.delete_outline_rounded,
                tooltip: 'Hapus ${bus.name}',
                color: AppColors.danger,
                onTap: onDelete,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BusActionButton extends StatelessWidget {
  const _BusActionButton({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(9),
          child: Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: color.withOpacity(0.3)),
            ),
            child: Icon(icon, size: 15, color: color),
          ),
        ),
      ),
    );
  }
}

class AdminBusForm extends StatefulWidget {
  const AdminBusForm({super.key, this.bus});

  final Bus? bus;

  @override
  State<AdminBusForm> createState() => _AdminBusFormState();
}

class _AdminBusFormState extends State<AdminBusForm> {
  static const _categories = <String, String>{
    'big_bus': 'Big Bus',
    'medium_bus': 'Medium Bus',
  };

  static const _statuses = <String, String>{
    'active': 'Aktif',
    'maintenance': 'Perawatan',
    'inactive': 'Nonaktif',
  };

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _plateController;
  late final TextEditingController _unitController;
  late final TextEditingController _priceController;
  late final TextEditingController _sortController;
  late final TextEditingController _facilitiesController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _addressController;
  late final TextEditingController _whatsappController;
  late final TextEditingController _instagramController;
  late final TextEditingController _emailController;
  late final TextEditingController _facebookController;
  late final TextEditingController _officialLinkController;
  late final TextEditingController _videoUrlController;
  late final TextEditingController _termsController;
  late final TextEditingController _paymentTermsController;

  late String _category;
  late String _status;
  late int _capacity;
  final List<BusPhoto> _photos = [];
  final List<_PendingBusPhoto> _pendingPhotos = [];
  String? _videoPathUrl;
  String? _pendingVideoName;
  List<int>? _pendingVideoBytes;
  String? _logoUrl;
  String? _pendingLogoName;
  List<int>? _pendingLogoBytes;
  int? _savedBusId;
  bool _saving = false;
  bool _photoBusy = false;
  bool _videoBusy = false;
  bool _logoBusy = false;

  bool get _isEditing => widget.bus != null || _savedBusId != null;

  List<int> get _seatOptions =>
      _category == 'big_bus' ? const [50, 59] : const [30];

  @override
  void initState() {
    super.initState();
    final bus = widget.bus;
    _photos.addAll(bus?.photos ?? const []);
    _nameController = TextEditingController(text: bus?.name ?? '');
    _plateController = TextEditingController(text: bus?.plateNumber ?? '');
    _unitController = TextEditingController(
      text: bus == null ? '1' : '${bus.unitCount}',
    );
    _priceController = TextEditingController(
      text: bus == null ? '' : bus.pricePerDay.toStringAsFixed(0),
    );
    _sortController = TextEditingController(
      text: bus == null ? '0' : '${bus.sortOrder}',
    );
    _facilitiesController = TextEditingController(
      text: bus?.facilities.join(', ') ?? '',
    );
    _descriptionController = TextEditingController(
      text: bus?.description ?? '',
    );
    _addressController = TextEditingController(text: bus?.address ?? '');
    _whatsappController = TextEditingController(text: bus?.whatsapp ?? '');
    _instagramController = TextEditingController(text: bus?.instagram ?? '');
    _emailController = TextEditingController(text: bus?.email ?? '');
    _facebookController = TextEditingController(text: bus?.facebook ?? '');
    _officialLinkController = TextEditingController(
      text: bus?.officialLink ?? '',
    );
    _videoUrlController = TextEditingController(text: bus?.videoUrl ?? '');
    _termsController = TextEditingController(text: bus?.terms ?? '');
    _paymentTermsController = TextEditingController(
      text: bus?.paymentTerms ?? '',
    );
    _videoPathUrl = bus?.videoPathUrl;
    _logoUrl = bus?.logoUrl;
    _category = _categories.containsKey(bus?.category)
        ? bus!.category
        : 'big_bus';
    _status = _statuses.containsKey(bus?.status) ? bus!.status : 'active';
    final seats = _seatOptions;
    _capacity = seats.contains(bus?.capacity) ? bus!.capacity : seats.first;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _plateController.dispose();
    _unitController.dispose();
    _priceController.dispose();
    _sortController.dispose();
    _facilitiesController.dispose();
    _descriptionController.dispose();
    _addressController.dispose();
    _whatsappController.dispose();
    _instagramController.dispose();
    _emailController.dispose();
    _facebookController.dispose();
    _officialLinkController.dispose();
    _videoUrlController.dispose();
    _termsController.dispose();
    _paymentTermsController.dispose();
    super.dispose();
  }

  String? _optional(TextEditingController controller) {
    final value = controller.text.trim();
    return value.isEmpty ? null : value;
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final facilities = _facilitiesController.text
        .split(',')
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();

    final payload = <String, dynamic>{
      'name': _nameController.text.trim(),
      'plate_number': _optional(_plateController),
      'category': _category,
      'capacity': _capacity,
      'unit_count': int.tryParse(_unitController.text.trim()) ?? 1,
      'facilities': facilities,
      'description': _optional(_descriptionController),
      'address': _optional(_addressController),
      'whatsapp': _optional(_whatsappController),
      'instagram': _optional(_instagramController),
      'email': _optional(_emailController),
      'facebook': _optional(_facebookController),
      'official_link': _optional(_officialLinkController),
      'video_url': _optional(_videoUrlController),
      'terms': _optional(_termsController),
      'payment_terms': _optional(_paymentTermsController),
      'price_per_day': double.parse(_priceController.text.trim()),
      'status': _status,
      'sort_order': int.tryParse(_sortController.text.trim()) ?? 0,
    };

    setState(() => _saving = true);

    try {
      final service = context.read<AppState>().adminService;
      Bus saved;

      if (_isEditing) {
        saved = await service.updateBus(
          widget.bus?.id ?? _savedBusId!,
          payload,
        );
      } else {
        saved = await service.createBus(payload);
        _savedBusId = saved.id;
      }

      var photoFailed = false;
      var videoFailed = false;
      var logoFailed = false;

      if (_pendingLogoBytes != null) {
        try {
          final updated = await service.uploadBusLogo(
            saved.id,
            fileName: _pendingLogoName ?? 'logo-po-bus.png',
            bytes: _pendingLogoBytes!,
          );
          _logoUrl = updated.logoUrl;
          _pendingLogoBytes = null;
          _pendingLogoName = null;
        } catch (_) {
          logoFailed = true;
        }
      }

      if (_pendingVideoBytes != null) {
        try {
          final updated = await service.uploadBusVideo(
            saved.id,
            fileName: _pendingVideoName ?? 'video-po-bus.mp4',
            bytes: _pendingVideoBytes!,
          );
          _videoPathUrl = updated.videoPathUrl;
          _pendingVideoBytes = null;
          _pendingVideoName = null;
        } catch (_) {
          videoFailed = true;
        }
      }

      for (final pending in List<_PendingBusPhoto>.from(_pendingPhotos)) {
        try {
          final updated = await service.uploadBusPhoto(
            saved.id,
            fileName: pending.name,
            bytes: pending.bytes,
            isPrimary: _photos.isEmpty,
          );
          _pendingPhotos.remove(pending);
          _photos
            ..clear()
            ..addAll(updated.photos);
        } catch (_) {
          photoFailed = true;
        }
      }

      if (!mounted) {
        return;
      }

      if (photoFailed || videoFailed || logoFailed) {
        setState(() => _saving = false);
        final parts = <String>[
          if (logoFailed) 'logo',
          if (photoFailed) 'sebagian foto',
          if (videoFailed) 'video',
        ];
        showAdminMessage(
          context,
          'PO Bus tersimpan, tetapi ${parts.join(' dan ')} gagal diunggah. Coba lagi.',
          isError: true,
        );
        return;
      }

      showAdminMessage(
        context,
        _isEditing
            ? 'PO Bus berhasil diperbarui.'
            : 'PO Bus berhasil ditambahkan.',
      );
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _saving = false);
      showAdminMessage(
        context,
        error is ApiException ? error.message : 'PO Bus gagal disimpan.',
        isError: true,
      );
    }
  }

  Future<void> _pickBusPhotos() async {
    if (_photoBusy) {
      return;
    }

    setState(() => _photoBusy = true);

    try {
      final picked = await ImagePicker().pickMultiImage(
        maxWidth: 1600,
        imageQuality: 80,
      );

      if (picked.isEmpty) {
        return;
      }

      for (final file in picked) {
        final bytes = await file.readAsBytes();
        if (bytes.isEmpty) {
          continue;
        }
        if (bytes.length > 8 * 1024 * 1024) {
          if (mounted) {
            showAdminMessage(
              context,
              '${file.name} lebih dari 8 MB dan dilewati.',
              isError: true,
            );
          }
          continue;
        }
        _pendingPhotos.add(
          _PendingBusPhoto(
            name: file.name.isEmpty ? 'foto-po-bus.jpg' : file.name,
            bytes: bytes,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        showAdminMessage(
          context,
          'Galeri tidak dapat dibuka. Periksa izin penyimpanan.',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _photoBusy = false);
      }
    }
  }

  Future<void> _pickBusVideo() async {
    if (_videoBusy) {
      return;
    }

    setState(() => _videoBusy = true);

    try {
      final file = await FilePicker.pickFile(type: FileType.video);
      if (file == null) {
        return;
      }

      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        if (mounted) {
          showAdminMessage(
            context,
            'Video tidak dapat dibaca. Coba pilih ulang.',
            isError: true,
          );
        }
        return;
      }

      if (bytes.length > 50 * 1024 * 1024) {
        if (mounted) {
          showAdminMessage(
            context,
            'Ukuran video maksimal 50 MB.',
            isError: true,
          );
        }
        return;
      }

      setState(() {
        _pendingVideoName = file.name;
        _pendingVideoBytes = bytes;
      });
    } catch (_) {
      if (mounted) {
        showAdminMessage(
          context,
          'Video tidak dapat dipilih. Periksa izin penyimpanan.',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _videoBusy = false);
      }
    }
  }

  Future<void> _pickBusLogo() async {
    if (_logoBusy) {
      return;
    }

    setState(() => _logoBusy = true);

    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 900,
        imageQuality: 90,
      );
      if (file == null) {
        return;
      }

      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        return;
      }
      if (bytes.length > 8 * 1024 * 1024) {
        if (mounted) {
          showAdminMessage(
            context,
            'Ukuran logo maksimal 8 MB.',
            isError: true,
          );
        }
        return;
      }

      setState(() {
        _pendingLogoName = file.name.isEmpty ? 'logo-po-bus.png' : file.name;
        _pendingLogoBytes = bytes;
      });
    } catch (_) {
      if (mounted) {
        showAdminMessage(
          context,
          'Logo tidak dapat dipilih. Periksa izin penyimpanan.',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _logoBusy = false);
      }
    }
  }

  Future<void> _removeExistingLogo() async {
    final busId = widget.bus?.id ?? _savedBusId;
    if (busId == null || _logoBusy) {
      return;
    }

    final ok = await confirmAdminAction(
      context,
      title: 'Hapus logo PO Bus',
      message: 'Logo yang tersimpan akan dihapus dari PO Bus ini.',
      confirmLabel: 'Hapus',
      destructive: true,
    );
    if (!ok || !mounted) {
      return;
    }

    setState(() => _logoBusy = true);

    try {
      final updated = await context.read<AppState>().adminService.deleteBusLogo(
        busId,
      );
      if (!mounted) {
        return;
      }
      setState(() => _logoUrl = updated.logoUrl);
      showAdminMessage(context, 'Logo PO Bus berhasil dihapus.');
    } catch (error) {
      if (!mounted) {
        return;
      }
      showAdminMessage(
        context,
        error is ApiException ? error.message : 'Logo gagal dihapus.',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _logoBusy = false);
      }
    }
  }

  Future<void> _removeExistingVideo() async {
    final busId = widget.bus?.id ?? _savedBusId;
    if (busId == null || _videoBusy) {
      return;
    }

    final ok = await confirmAdminAction(
      context,
      title: 'Hapus video PO Bus',
      message: 'Video yang tersimpan akan dihapus dari PO Bus ini.',
      confirmLabel: 'Hapus',
      destructive: true,
    );
    if (!ok || !mounted) {
      return;
    }

    setState(() => _videoBusy = true);

    try {
      final updated = await context
          .read<AppState>()
          .adminService
          .deleteBusVideo(busId);
      if (!mounted) {
        return;
      }
      setState(() => _videoPathUrl = updated.videoPathUrl);
      showAdminMessage(context, 'Video PO Bus berhasil dihapus.');
    } catch (error) {
      if (!mounted) {
        return;
      }
      showAdminMessage(
        context,
        error is ApiException ? error.message : 'Video gagal dihapus.',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _videoBusy = false);
      }
    }
  }

  Future<void> _removeExistingPhoto(BusPhoto photo) async {
    final busId = widget.bus?.id ?? _savedBusId;
    if (busId == null || _photoBusy) {
      return;
    }

    final ok = await confirmAdminAction(
      context,
      title: 'Hapus foto PO Bus',
      message: 'Foto ini akan dihapus dari PO Bus.',
      confirmLabel: 'Hapus',
      destructive: true,
    );
    if (!ok || !mounted) {
      return;
    }

    setState(() => _photoBusy = true);

    try {
      final updated = await context
          .read<AppState>()
          .adminService
          .deleteBusPhoto(busId, photo.id);
      if (!mounted) {
        return;
      }
      setState(() {
        _photos
          ..clear()
          ..addAll(updated.photos);
      });
      showAdminMessage(context, 'Foto PO Bus berhasil dihapus.');
    } catch (error) {
      if (!mounted) {
        return;
      }
      showAdminMessage(
        context,
        error is ApiException ? error.message : 'Foto PO Bus gagal dihapus.',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _photoBusy = false);
      }
    }
  }

  Widget _sectionTitle(String title, {String? subtitle}) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 10),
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
          if (subtitle != null) ...[
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: TextStyle(color: AppColors.muted, fontSize: 10.5),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLogoSection(Color accent) {
    final hasExisting = _logoUrl != null && _logoUrl!.isNotEmpty;
    final hasPending = _pendingLogoBytes != null;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (hasPending)
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.memory(
                    Uint8List.fromList(_pendingLogoBytes!),
                    width: 84,
                    height: 84,
                    fit: BoxFit.contain,
                  ),
                )
              else
                BusLogoView(
                  name: _nameController.text,
                  url: _logoUrl,
                  size: 84,
                  radius: 18,
                ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasPending
                          ? (_pendingLogoName ?? 'Logo baru')
                          : hasExisting
                          ? 'Logo tersimpan'
                          : 'Belum ada logo',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      hasPending
                          ? 'Akan diunggah saat PO Bus disimpan.'
                          : 'Tampil di kartu katalog dan samping nama PO Bus.',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 10,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              if (hasExisting && !hasPending)
                IconButton(
                  tooltip: 'Hapus logo',
                  onPressed: _logoBusy ? null : _removeExistingLogo,
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.danger,
                    size: 20,
                  ),
                ),
              if (hasPending)
                IconButton(
                  tooltip: 'Batalkan logo',
                  onPressed: () {
                    setState(() {
                      _pendingLogoBytes = null;
                      _pendingLogoName = null;
                    });
                  },
                  icon: const Icon(Icons.close_rounded, size: 18),
                ),
            ],
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _logoBusy ? null : _pickBusLogo,
            style: OutlinedButton.styleFrom(
              foregroundColor: accent,
              side: BorderSide(color: accent.withOpacity(0.5)),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: _logoBusy
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.add_photo_alternate_outlined, size: 18),
            label: const Text(
              'Pilih Logo PO Bus',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Format JPG/PNG/WEBP, maksimal 8 MB. Gunakan gambar persegi agar rapi.',
            style: TextStyle(color: AppColors.muted, fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget _buildVideoSection(Color accent) {
    final hasExisting = _videoPathUrl != null && _videoPathUrl!.isNotEmpty;
    final hasPending = _pendingVideoBytes != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hasExisting)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.cardAlt,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: accent.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.videocam_rounded, color: accent, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Video sudah tersimpan di server.',
                    style: TextStyle(color: AppColors.text, fontSize: 11.5),
                  ),
                ),
                IconButton(
                  tooltip: 'Hapus video',
                  onPressed: _videoBusy ? null : _removeExistingVideo,
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.danger,
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
        if (hasPending)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.cardAlt,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Icon(Icons.movie_creation_outlined, color: accent, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _pendingVideoName ?? 'Video baru',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'Akan diunggah saat PO Bus disimpan.',
                        style: TextStyle(color: AppColors.muted, fontSize: 10),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Batalkan video',
                  onPressed: () {
                    setState(() {
                      _pendingVideoBytes = null;
                      _pendingVideoName = null;
                    });
                  },
                  icon: const Icon(Icons.close_rounded, size: 18),
                ),
              ],
            ),
          ),
        if (hasExisting || hasPending) const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _videoBusy ? null : _pickBusVideo,
          style: OutlinedButton.styleFrom(
            foregroundColor: accent,
            side: BorderSide(color: accent.withOpacity(0.5)),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          icon: _videoBusy
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.video_call_outlined, size: 18),
          label: const Text(
            'Pilih Video MP4 / WebM',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          'Maksimal 50 MB. Video tersimpan dapat diputar langsung di aplikasi.',
          style: TextStyle(color: AppColors.muted, fontSize: 10),
        ),
      ],
    );
  }

  Widget _buildPhotoSection(Color accent) {
    final total = _photos.length + _pendingPhotos.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Galeri Foto PO Bus',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            Text(
              '$total foto',
              style: TextStyle(color: AppColors.muted, fontSize: 10.5),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (total == 0)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 24),
            decoration: BoxDecoration(
              color: AppColors.cardAlt,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.photo_library_outlined,
                  color: AppColors.muted,
                  size: 26,
                ),
                const SizedBox(height: 8),
                Text(
                  'Belum ada foto PO Bus.',
                  style: TextStyle(color: AppColors.muted, fontSize: 11.5),
                ),
              ],
            ),
          )
        else
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final photo in _photos)
                _BusPhotoTile(
                  url: photo.url,
                  isPrimary: photo.isPrimary,
                  onRemove: () => _removeExistingPhoto(photo),
                ),
              for (var index = 0; index < _pendingPhotos.length; index++)
                _BusPhotoTile(
                  bytes: _pendingPhotos[index].bytes,
                  isPending: true,
                  onRemove: () {
                    setState(() => _pendingPhotos.removeAt(index));
                  },
                ),
            ],
          ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _photoBusy ? null : _pickBusPhotos,
          style: OutlinedButton.styleFrom(
            foregroundColor: accent,
            side: BorderSide(color: accent.withOpacity(0.5)),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          icon: _photoBusy
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.add_a_photo_outlined, size: 18),
          label: const Text(
            'Tambahkan Foto PO Bus',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          'Foto pertama otomatis menjadi foto utama. Format JPG/PNG/WEBP, maksimal 8 MB.',
          style: TextStyle(color: AppColors.muted, fontSize: 10),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return FractionallySizedBox(
      heightFactor: 0.95,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 12, 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _isEditing ? 'Edit PO Bus' : 'Tambah PO Bus',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Tutup',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  20,
                  16,
                  20,
                  24 + MediaQuery.of(context).viewInsets.bottom,
                ),
                children: [
                  _sectionTitle('Informasi PO Bus'),
                  TextFormField(
                    controller: _nameController,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Nama PO Bus',
                      hintText: 'Contoh: PHD Trans',
                      prefixIcon: Icon(Icons.directions_bus_filled_rounded),
                    ),
                    validator: (value) {
                      if ((value ?? '').trim().isEmpty) {
                        return 'Nama PO Bus wajib diisi.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _category,
                          decoration: const InputDecoration(
                            labelText: 'Kategori',
                            prefixIcon: Icon(Icons.category_outlined),
                          ),
                          items: _categories.entries
                              .map(
                                (entry) => DropdownMenuItem<String>(
                                  value: entry.key,
                                  child: Text(entry.value),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value == null) {
                              return;
                            }
                            setState(() {
                              _category = value;
                              final seats = _seatOptions;
                              _capacity = seats.first;
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _status,
                          decoration: const InputDecoration(
                            labelText: 'Status',
                            prefixIcon: Icon(Icons.toggle_on_outlined),
                          ),
                          items: _statuses.entries
                              .map(
                                (entry) => DropdownMenuItem<String>(
                                  value: entry.key,
                                  child: Text(entry.value),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _status = value);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          value: _capacity,
                          decoration: const InputDecoration(
                            labelText: 'Jumlah Seat',
                            prefixIcon: Icon(Icons.event_seat_outlined),
                          ),
                          items: _seatOptions
                              .map(
                                (seat) => DropdownMenuItem<int>(
                                  value: seat,
                                  child: Text('$seat kursi'),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _capacity = value);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _unitController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: const InputDecoration(
                            labelText: 'Jumlah Unit',
                            suffixText: 'unit',
                            prefixIcon: Icon(Icons.inventory_2_outlined),
                          ),
                          validator: (value) {
                            final unit = int.tryParse((value ?? '').trim());
                            if (unit == null || unit < 1) {
                              return 'Isi jumlah unit.';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _priceController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: const InputDecoration(
                            labelText: 'Harga/hari',
                            prefixText: 'Rp ',
                            prefixIcon: Icon(Icons.payments_outlined),
                          ),
                          validator: (value) {
                            final price = double.tryParse((value ?? '').trim());
                            if (price == null) {
                              return 'Isi harga.';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _sortController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: const InputDecoration(
                            labelText: 'Urutan tampil',
                            hintText: '0',
                            prefixIcon: Icon(Icons.sort_rounded),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _plateController,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Nomor plat (internal, opsional)',
                      hintText: 'Contoh: B 1234 MPW',
                      prefixIcon: Icon(Icons.pin_outlined),
                    ),
                  ),
                  _sectionTitle(
                    'Logo PO Bus',
                    subtitle: 'Tampil di kartu katalog dan tepat di samping kiri nama PO Bus.',
                  ),
                  _buildLogoSection(accent),
                  _sectionTitle(
                    'Deskripsi & Fasilitas',
                    subtitle: 'Jelaskan keunggulan PO Bus dan fasilitas yang tersedia.',
                  ),
                  TextFormField(
                    controller: _facilitiesController,
                    decoration: const InputDecoration(
                      labelText: 'Fasilitas Bus',
                      hintText: 'AC, WiFi, TV, Karaoke',
                      prefixIcon: Icon(Icons.checklist_rounded),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Pisahkan fasilitas dengan tanda koma.',
                    style: TextStyle(color: AppColors.muted, fontSize: 10.5),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _descriptionController,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Deskripsi PO Bus',
                      hintText: 'Ceritakan keunggulan PO Bus ini.',
                      alignLabelWithHint: true,
                    ),
                  ),
                  _sectionTitle('Alamat PO Bus'),
                  TextFormField(
                    controller: _addressController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Alamat lengkap',
                      hintText: 'Jalan, kota, provinsi',
                      alignLabelWithHint: true,
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                  ),
                  _sectionTitle(
                    'Hubungi Reservasi',
                    subtitle:
                        'Kontak dapat diketuk pelanggan dari halaman detail.',
                  ),
                  TextFormField(
                    controller: _whatsappController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Nomor WhatsApp',
                      hintText: '081234567890',
                      prefixIcon: Icon(Icons.chat_bubble_outline_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _instagramController,
                    decoration: const InputDecoration(
                      labelText: 'Akun Instagram',
                      hintText: '@phdtrans',
                      prefixIcon: Icon(Icons.camera_alt_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Gmail / Email',
                      hintText: 'phdtrans@gmail.com',
                      prefixIcon: Icon(Icons.mail_outline_rounded),
                    ),
                    validator: (value) {
                      final email = (value ?? '').trim();
                      if (email.isEmpty) {
                        return null;
                      }
                      if (!email.contains('@') || !email.contains('.')) {
                        return 'Format email tidak valid.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _facebookController,
                    decoration: const InputDecoration(
                      labelText: 'Facebook',
                      hintText: 'PHD Trans Pariwisata',
                      prefixIcon: Icon(Icons.facebook_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _officialLinkController,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                      labelText: 'Link Resmi',
                      hintText: 'https://...',
                      prefixIcon: Icon(Icons.language_rounded),
                    ),
                  ),
                  _sectionTitle(
                    'Media Video',
                    subtitle: 'Unggah video atau isi URL video eksternal.',
                  ),
                  _buildVideoSection(accent),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _videoUrlController,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                      labelText: 'URL video (YouTube / Drive)',
                      hintText: 'https://youtube.com/...',
                      prefixIcon: Icon(Icons.link_rounded),
                    ),
                  ),
                  const SizedBox(height: 20),
                  _buildPhotoSection(accent),
                  _sectionTitle(
                    'Ketentuan & Pembayaran',
                    subtitle: 'Informasi ini tampil di halaman detail PO Bus.',
                  ),
                  TextFormField(
                    controller: _termsController,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Ketentuan Sewa',
                      hintText: 'Harga belum termasuk tol, tiket wisata, dan penginapan driver.',
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _paymentTermsController,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Ketentuan Pembayaran',
                      hintText:
                          'DP 50% saat booking, pelunasan H-3 keberangkatan.',
                      alignLabelWithHint: true,
                    ),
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
                        : Text(
                            _isEditing ? 'Simpan perubahan' : 'Tambah PO Bus',
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PendingBusPhoto {
  const _PendingBusPhoto({required this.name, required this.bytes});

  final String name;
  final List<int> bytes;
}

class _BusPhotoTile extends StatelessWidget {
  const _BusPhotoTile({
    this.url,
    this.bytes,
    this.isPrimary = false,
    this.isPending = false,
    required this.onRemove,
  });

  final String? url;
  final List<int>? bytes;
  final bool isPrimary;
  final bool isPending;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return SizedBox(
      width: 104,
      height: 104,
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: bytes != null
                  ? Image.memory(Uint8List.fromList(bytes!), fit: BoxFit.cover)
                  : CachedNetworkImage(
                      imageUrl: url ?? '',
                      fit: BoxFit.cover,
                      errorWidget: (context, value, error) => Container(
                        color: AppColors.cardAlt,
                        child: Icon(
                          Icons.broken_image_outlined,
                          color: AppColors.muted,
                        ),
                      ),
                    ),
            ),
          ),
          Positioned(
            top: 5,
            left: 5,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: accent.withOpacity(isPending ? 0.85 : 0.65),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                isPending ? 'Baru' : (isPrimary ? 'Utama' : 'Foto'),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 8.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          Positioned(
            top: 3,
            right: 3,
            child: Material(
              color: Colors.black.withOpacity(0.55),
              shape: const CircleBorder(),
              child: InkWell(
                onTap: onRemove,
                customBorder: const CircleBorder(),
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(
                    Icons.close_rounded,
                    size: 14,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
