import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/glassmorphism.dart';
import '../../core/theme/layout_metrics.dart';
import '../../models/bus.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/glass_back_button.dart';
import '../../state/app_state.dart';
import 'bus_detail_page.dart';
import 'widgets/bus_card.dart';

class BusListPage extends StatefulWidget {
  const BusListPage({super.key, this.initialSearch});

  final String? initialSearch;

  @override
  State<BusListPage> createState() => _BusListPageState();
}

class _BusListPageState extends State<BusListPage> {
  static const _categories = <_CategoryFilter>[
    _CategoryFilter(label: 'Big Bus', value: 'big_bus'),
    _CategoryFilter(label: 'Medium Bus', value: 'medium_bus'),
  ];

  final _searchController = TextEditingController();
  Timer? _debounce;

  List<Bus> _buses = const [];
  bool _loading = true;
  String? _error;
  String _query = '';
  String _category = 'big_bus';

  @override
  void initState() {
    super.initState();
    _query = widget.initialSearch?.trim() ?? '';
    _searchController.text = _query;
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final buses = await context.read<AppState>().busService.fetchBuses(
        search: _query,
        category: _category,
      );
      if (!mounted) {
        return;
      }
      setState(() => _buses = buses);
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _error = _messageFor(error));
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  String _messageFor(Object error) {
    if (error is ApiException) {
      return error.message;
    }
    return 'Daftar PO Bus gagal dimuat.';
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) {
        return;
      }
      setState(() => _query = value.trim());
      _load();
    });
  }

  void _onCategorySelected(String value) {
    if (_category == value) {
      return;
    }
    setState(() => _category = value);
    _load();
  }

  void _openDetail(Bus bus) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => BusDetailPage(bus: bus)));
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return Scaffold(
      backgroundColor: AppColors.black,
      appBar: AppBar(
        titleSpacing: 20,
        leading: Navigator.of(context).canPop()
            ? const Center(child: GlassBackButton())
            : null,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'PO Bus MyParwis',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
            ),
            Text(
              'Pilih PO Bus sesuai kebutuhan rombongan',
              style: TextStyle(
                fontSize: 11.5,
                color: AppColors.muted.withOpacity(0.9),
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: AuroraBackground(
        accent: accent,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
              child: TextField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Cari PO Bus',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Hapus pencarian',
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                            _load();
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                ),
              ),
            ),
            SizedBox(
              height: 42,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: _categories.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final item = _categories[index];
                  final selected = _category == item.value;
                  return ChoiceChip(
                    label: Text(item.label),
                    selected: selected,
                    showCheckmark: false,
                    onSelected: (_) => _onCategorySelected(item.value),
                    selectedColor: accent.withOpacity(0.18),
                    backgroundColor: AppColors.card,
                    side: BorderSide(
                      color: selected
                          ? accent.withOpacity(0.5)
                          : AppColors.border,
                    ),
                    labelStyle: TextStyle(
                      color: selected ? accent : AppColors.muted,
                      fontSize: 12,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            Expanded(child: _buildContent()),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_loading && _buses.isEmpty) {
      return Center(
        child: CircularProgressIndicator(
          color: Theme.of(context).colorScheme.primary,
        ),
      );
    }

    if (_error != null) {
      return EmptyState(
        icon: Icons.cloud_off_rounded,
        title: 'Gagal memuat PO Bus',
        message: _error!,
        actionLabel: 'Coba lagi',
        onAction: _load,
      );
    }

    if (_buses.isEmpty) {
      return EmptyState(
        icon: Icons.directions_bus_outlined,
        title: 'PO Bus tidak ditemukan',
        message:
            'Coba ubah kata kunci pencarian atau pilih kategori PO Bus lain.',
        actionLabel: 'Reset filter',
        onAction: () {
          _searchController.clear();
          setState(() {
            _query = '';
            _category = 'big_bus';
          });
          _load();
        },
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      color: Theme.of(context).colorScheme.primary,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          floatingNavScrollPadding(context),
        ),
        itemCount: _buses.length,
        separatorBuilder: (_, __) => const SizedBox(height: 14),
        itemBuilder: (context, index) {
          final bus = _buses[index];
          return BusCard(
            bus: bus,
            onTap: () => _openDetail(bus),
            photoHeight: 150,
          );
        },
      ),
    );
  }
}

class _CategoryFilter {
  const _CategoryFilter({required this.label, required this.value});

  final String label;
  final String value;
}
