import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/glassmorphism.dart';
import '../../core/utils/formatters.dart';
import '../../models/bus.dart';
import '../../shared/widgets/bus_photo_view.dart';
import '../../shared/widgets/glass_back_button.dart';
import '../../state/app_state.dart';
import 'booking_detail_page.dart';

class BookingFormPage extends StatefulWidget {
  const BookingFormPage({super.key, required this.bus});

  final Bus bus;

  @override
  State<BookingFormPage> createState() => _BookingFormPageState();
}

class _BookingFormPageState extends State<BookingFormPage> {
  final _pickupController = TextEditingController();
  final _notesController = TextEditingController();

  DateTimeRange? _range;
  List<Destination> _destinations = const [];
  int? _destinationId;
  bool _loadingDestinations = true;
  bool _checkingAvailability = false;
  bool? _available;
  int? _availableUnits;
  int _unitCount = 1;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _loadDestinations();
  }

  @override
  void dispose() {
    _pickupController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadDestinations() async {
    try {
      final destinations = await context
          .read<AppState>()
          .busService
          .fetchDestinations();
      if (!mounted) {
        return;
      }
      setState(() => _destinations = destinations);
    } catch (_) {
      // Destinations are optional; keep the form usable without them.
    } finally {
      if (mounted) {
        setState(() => _loadingDestinations = false);
      }
    }
  }

  Destination? get _selectedDestination {
    if (_destinationId == null) {
      return null;
    }
    for (final destination in _destinations) {
      if (destination.id == _destinationId) {
        return destination;
      }
    }
    return null;
  }

  int get _days {
    final range = _range;
    if (range == null) {
      return 0;
    }
    return range.end.difference(range.start).inDays + 1;
  }

  double get _destinationFee => _selectedDestination?.additionalPrice ?? 0;

  double get _total => widget.bus.pricePerDay * _days + _destinationFee;

  Future<void> _pickDates() async {
    final today = DateTime.now();
    final firstDate = DateTime(today.year, today.month, today.day);

    final picked = await showDateRangePicker(
      context: context,
      firstDate: firstDate,
      lastDate: DateTime(today.year + 1, today.month, today.day),
      initialDateRange: _range,
      helpText: 'Pilih tanggal sewa',
      saveText: 'Pilih',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
              surface: AppColors.surface,
              onSurface: AppColors.text,
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );

    if (picked == null || !mounted) {
      return;
    }

    setState(() {
      _range = picked;
      _available = null;
    });
    await _checkAvailability();
  }

  Future<void> _checkAvailability() async {
    final range = _range;
    if (range == null) {
      return;
    }

    setState(() {
      _checkingAvailability = true;
      _available = null;
      _availableUnits = null;
    });

    try {
      final result = await context
          .read<AppState>()
          .bookingService
          .checkAvailability(
            busId: widget.bus.id,
            startDate: range.start,
            endDate: range.end,
          );
      if (!mounted) {
        return;
      }
      setState(() {
        _available = result.available;
        _availableUnits = result.availableUnits;
        _unitCount = result.unitCount;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _available = null);
      }
    } finally {
      if (mounted) {
        setState(() => _checkingAvailability = false);
      }
    }
  }

  Future<void> _submit() async {
    final range = _range;
    if (range == null) {
      _showMessage('Pilih tanggal mulai dan tanggal selesai sewa.');
      return;
    }
    if (_pickupController.text.trim().isEmpty) {
      _showMessage('Isi titik jemput terlebih dahulu.');
      return;
    }
    if (_available == false) {
      _showMessage('PO Bus tidak tersedia pada tanggal tersebut.');
      return;
    }

    setState(() => _submitting = true);

    try {
      final booking = await context
          .read<AppState>()
          .bookingService
          .createBooking(
            busId: widget.bus.id,
            startDate: range.start,
            endDate: range.end,
            pickupPoint: _pickupController.text,
            destinationId: _destinationId,
            notes: _notesController.text,
          );

      if (!mounted) {
        return;
      }

      context.read<AppState>().markBookingChanged();

      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => BookingDetailPage(
            bookingCode: booking.code,
            initialBooking: booking,
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        _showMessage(
          error is ApiException ? error.message : 'Pesanan gagal dibuat.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final settings = context.watch<AppState>().settings;
    final dpAmount = _total * settings.dpPercentage / 100;

    return Scaffold(
      backgroundColor: AppColors.black,
      appBar: AppBar(
        titleSpacing: 8,
        leading: const Center(child: GlassBackButton()),
        title: const Text(
          'Pesan PO Bus',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ),
      body: AuroraBackground(
        accent: accent,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            _BusSummary(bus: widget.bus),
            const SizedBox(height: 20),
            const _SectionLabel('Jadwal & Tujuan'),
            const SizedBox(height: 10),
            _Panel(
              children: [
                InkWell(
                  onTap: _pickDates,
                  borderRadius: BorderRadius.circular(14),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        const _IconBox(icon: Icons.calendar_month_outlined),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _range == null
                              ? Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Pilih tanggal sewa',
                                      style: TextStyle(
                                        color: AppColors.text,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'Tanggal mulai dan tanggal selesai',
                                      style: TextStyle(
                                        color: AppColors.muted,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ],
                                )
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${formatLongDate(_range!.start)} — ${formatLongDate(_range!.end)}',
                                      style: TextStyle(
                                        color: AppColors.text,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '$_days hari sewa',
                                      style: TextStyle(
                                        color: AppColors.muted,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: accent,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  value: _destinationId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Tujuan (opsional)',
                    prefixIcon: Icon(Icons.place_outlined),
                  ),
                  hint: Text(
                    _loadingDestinations
                        ? 'Memuat tujuan...'
                        : 'Tanpa tujuan tambahan',
                  ),
                  items: _destinations
                      .map(
                        (destination) => DropdownMenuItem<int>(
                          value: destination.id,
                          child: Text(
                            destination.additionalPrice > 0
                                ? '${destination.name} (+${destination.additionalPriceLabel})'
                                : destination.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _destinationId = value),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _pickupController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Titik jemput',
                    hintText: 'Contoh: Terminal Purabaya, Surabaya',
                    prefixIcon: Icon(Icons.pin_drop_outlined),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _notesController,
                  maxLines: 3,
                  maxLength: 1000,
                  decoration: const InputDecoration(
                    labelText: 'Catatan (opsional)',
                    hintText: 'Permintaan khusus, jumlah penumpang, dll.',
                    prefixIcon: Icon(Icons.notes_rounded),
                    counterText: '',
                  ),
                ),
              ],
            ),
            if (_range != null) ...[
              const SizedBox(height: 10),
              _AvailabilityBanner(
                checking: _checkingAvailability,
                available: _available,
                availableUnits: _availableUnits,
                unitCount: _unitCount,
              ),
            ],
            const SizedBox(height: 20),
            const _SectionLabel('Rincian Biaya'),
            const SizedBox(height: 10),
            _Panel(
              children: [
                _PriceRow(
                  label: '${widget.bus.priceLabel} × $_days hari',
                  value: formatCurrency(widget.bus.pricePerDay * _days),
                ),
                const SizedBox(height: 10),
                _PriceRow(
                  label: 'Biaya tujuan',
                  value: formatCurrency(_destinationFee),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Divider(),
                ),
                _PriceRow(
                  label: 'Total',
                  value: formatCurrency(_total),
                  emphasize: true,
                ),
                const SizedBox(height: 10),
                _PriceRow(
                  label: 'DP ${settings.dpPercentage}%',
                  value: formatCurrency(dpAmount),
                  accent: accent,
                ),
                const SizedBox(height: 6),
                _PriceRow(
                  label: 'Sisa pelunasan',
                  value: formatCurrency(_total - dpAmount),
                ),
              ],
            ),
          ],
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
          padding: const EdgeInsets.fromLTRB(18, 10, 10, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total sewa',
                      style: TextStyle(color: AppColors.muted, fontSize: 11),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      formatCurrency(_total),
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 50,
                child: FilledButton(
                  onPressed: _submitting ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: _submitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Buat Pesanan',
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
}

class _BusSummary extends StatelessWidget {
  const _BusSummary({required this.bus});

  final Bus bus;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return LiquidGlass(
      borderRadius: 20,
      blur: 16,
      opacity: 0.07,
      shadow: false,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          BusPhotoView(
            url: bus.primaryPhotoUrl,
            width: 92,
            height: 72,
            borderRadius: BorderRadius.circular(14),
            iconSize: 30,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  bus.name,
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${bus.categoryLabel} • ${bus.capacity} kursi',
                  style: TextStyle(color: AppColors.muted, fontSize: 11.5),
                ),
                const SizedBox(height: 6),
                Text(
                  '${bus.priceLabel} / hari',
                  style: TextStyle(
                    color: accent,
                    fontSize: 13,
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

class _AvailabilityBanner extends StatelessWidget {
  const _AvailabilityBanner({
    required this.checking,
    required this.available,
    this.availableUnits,
    this.unitCount = 1,
  });

  final bool checking;
  final bool? available;
  final int? availableUnits;
  final int unitCount;

  @override
  Widget build(BuildContext context) {
    if (checking) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          children: [
            SizedBox(
              width: 13,
              height: 13,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 8),
            Text(
              'Memeriksa ketersediaan PO Bus...',
              style: TextStyle(color: AppColors.muted, fontSize: 11.5),
            ),
          ],
        ),
      );
    }

    if (available == null) {
      return const SizedBox.shrink();
    }

    final color = available! ? AppColors.success : AppColors.danger;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          Icon(
            available!
                ? Icons.check_circle_outline_rounded
                : Icons.error_outline_rounded,
            size: 15,
            color: color,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              available!
                  ? 'PO Bus tersedia pada tanggal tersebut'
                        '${availableUnits != null ? ' ($availableUnits dari $unitCount unit)' : ''}.'
                  : 'Semua unit PO Bus sudah dipesan pada tanggal tersebut.',
              style: TextStyle(color: color, fontSize: 11.5),
            ),
          ),
        ],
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
      blur: 16,
      opacity: 0.06,
      shadow: false,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: AppColors.text,
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _IconBox extends StatelessWidget {
  const _IconBox({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: accent.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, size: 18, color: accent),
    );
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow({
    required this.label,
    required this.value,
    this.emphasize = false,
    this.accent,
  });

  final String label;
  final String value;
  final bool emphasize;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: emphasize ? AppColors.text : AppColors.muted,
              fontSize: emphasize ? 13.5 : 12.5,
              fontWeight: emphasize ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: accent ?? (emphasize ? AppColors.text : AppColors.text),
            fontSize: emphasize ? 15 : 12.5,
            fontWeight: emphasize ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
