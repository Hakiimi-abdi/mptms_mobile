import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mptms_mobile/core/constants/property_options.dart';
import 'package:mptms_mobile/core/theme/app_theme.dart';
import 'package:mptms_mobile/core/utils/house_id.dart';
import 'package:mptms_mobile/features/models/property.dart';
import 'package:mptms_mobile/features/services/location_service.dart';

class RegisterHouseScreen extends StatefulWidget {
  const RegisterHouseScreen({
    super.key,
    this.onSubmit,
    this.initialVillage,
    this.suggestedHouseId,
  });

  final Future<String?> Function(Property property)? onSubmit;
  final String? initialVillage;
  final String? suggestedHouseId;

  @override
  State<RegisterHouseScreen> createState() => _RegisterHouseScreenState();
}

class _RegisterHouseScreenState extends State<RegisterHouseScreen> {
  static const double _maxAccuracy = kDebugMode ? 100000 : 50;

  final _formKey = GlobalKey<FormState>();
  final _scroll = ScrollController();
  final _idCtrl = TextEditingController();
  final _ownerCtrl = TextEditingController();
  final _locationService = LocationService();

  String? _village;
  String? _section;
  String? _class;
  String? _houseType;
  String? _propertyType;
  String _occupancy = 'owner';
  bool _ownerPresent = true;

  CapturedLocation? _pos;
  String? _posError;
  String? _typeError;
  bool _locating = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _idCtrl.text = widget.suggestedHouseId ?? '';
    final v = widget.initialVillage;
    if (v != null && villages.contains(v)) _village = v;
    if (villages.length == 1) _village ??= villages.first;
    if (sections.length == 1) _section = sections.first;
  }

  @override
  void dispose() {
    _scroll.dispose();
    _idCtrl.dispose();
    _ownerCtrl.dispose();
    super.dispose();
  }

  void _snack(String message, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: error ? AppColors.error : null,
          behavior: SnackBarBehavior.floating,
          content: Text(message),
        ),
      );
  }

  Future<void> _capture() async {
    setState(() {
      _locating = true;
      _posError = null;
    });
    try {
      final p = await _locationService.capture();
      if (!mounted) return;
      setState(() => _pos = p);
    } on LocationException catch (e) {
      if (!mounted) return;
      setState(() => _posError = e.message);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _save({required bool addAnother}) async {
    if (_saving) return;
    final formOk = _formKey.currentState!.validate();

    String? posProblem;
    if (_pos == null) {
      posProblem = 'Capture the house location first.';
    } else if (_pos!.accuracyMeters > _maxAccuracy) {
      posProblem =
          'GPS is not accurate enough '
          '(±${_pos!.accuracyMeters.round()} m). '
          'Move to open sky and capture again.';
    }
    final typeProblem = switch (typeNeed(_class)) {
      TypeNeed.houseType when _houseType == null && _propertyType == null =>
        'Choose the house type.',
      TypeNeed.propertyType when _propertyType == null =>
        'Choose the property type (Ganacsi A or B).',
      _ => null,
    };
    if (!formOk || posProblem != null || typeProblem != null) return;

    final property = Property(
      houseId: _idCtrl.text.trim().toUpperCase(),
      latitude: _pos!.latitude,
      longitude: _pos!.longitude,
      village: _village!,
      section: _section!,
      propertyClass: _class!,
      houseType: _houseType,
      propertyType: _propertyType,
      occupancyType: _occupancy,
      ownerPresent: _ownerPresent,
      ownerName: _ownerCtrl.text.trim(),
    );

    setState(() => _saving = true);
    try {
      String? note;
      if (widget.onSubmit != null) {
        note = await widget.onSubmit!(property);
      } else {
        await Future.delayed(const Duration(milliseconds: 700));
      }
      if (!mounted) return;
      final message = note ?? 'Saved ${property.houseId}';
      if (addAnother) {
        _prepareNext(property.houseId);
        _snack(message);
      } else {
        Navigator.of(context).pop(message);
      }
    } catch (e) {
      debugPrint('Register house failed: $e');
      _snack('Could not save. Please try again.', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _prepareNext(String savedId) {
    _idCtrl.text = incrementHouseId(savedId);
    _ownerCtrl.clear();
    setState(() {
      _pos = null;
      _posError = null;
      _ownerPresent = true;
    });
    _scroll.animateTo(
      0,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  Widget _title(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: AppColors.textDark,
      ),
    ),
  );

  Widget _dropdown({
    required String label,
    required String? value,
    required Map<String, String> items,
    required ValueChanged<String?> onChanged,
    bool required = true,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final e in items.entries)
          DropdownMenuItem(value: e.key, child: Text(e.value)),
      ],
      onChanged: _saving ? null : onChanged,
      validator: required
          ? (v) => v == null ? 'Select ${label.toLowerCase()}' : null
          : null,
    );
  }

  Widget _taxSummary() {
    final tax = annualTax(houseType: _houseType, propertyType: _propertyType);
    if (tax == null) return const SizedBox.shrink();
    final overridden = _propertyType != null && _houseType != null;
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.teal.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.payments_outlined, color: AppColors.teal),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Annual tax: \$$tax',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.teal,
                  ),
                ),
                if (overridden)
                  const Text(
                    'Set by the property type. The house type does not change it.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textMuted,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Register house')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              child: Form(
                key: _formKey,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _title('House ID'),
                    TextFormField(
                      controller: _idCtrl,
                      enabled: !_saving,
                      textCapitalization: TextCapitalization.characters,
                      textInputAction: TextInputAction.next,
                      autocorrect: false,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'[A-Za-z0-9-]'),
                        ),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'House ID',
                        helperText:
                            'Type the full ID you will write on the house, '
                            'for example CA-KU-0001.',
                        prefixIcon: Icon(Icons.tag_rounded),
                      ),
                      validator: (v) {
                        final s = (v ?? '').trim().toUpperCase();
                        if (s.isEmpty) return 'Enter the house ID';
                        if (!isValidHouseId(s)) {
                          return 'Use 3 to 20 letters, digits or dashes';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 24),
                    _title('Location'),
                    _LocationCard(
                      pos: _pos,
                      error: _posError,
                      busy: _locating,
                      maxAccuracy: _maxAccuracy,
                      onCapture: _saving ? null : _capture,
                    ),

                    const SizedBox(height: 24),
                    _title('Area'),
                    _dropdown(
                      label: 'Village',
                      value: _village,
                      items: asOptions(villages),
                      onChanged: (v) => setState(() => _village = v),
                    ),
                    const SizedBox(height: 14),
                    _dropdown(
                      label: 'Section',
                      value: _section,
                      items: asOptions(sections),
                      onChanged: (v) => setState(() => _section = v),
                    ),

                    const SizedBox(height: 24),
                    _title('Property'),
                    _dropdown(
                      label: 'Property class',
                      value: _class,
                      items: asOptions(propertyClasses),
                      onChanged: (v) => setState(() => _class = v),
                    ),
                    const SizedBox(height: 14),
                    _dropdown(
                      label: 'House type',
                      value: _houseType,
                      items: houseTypeOptions(),
                      required: false,
                      onChanged: (v) => setState(() {
                        _houseType = (v == null || v.isEmpty) ? null : v;
                        _typeError = null;
                      }),
                    ),
                    const SizedBox(height: 14),
                    _dropdown(
                      label: 'Property type',
                      value: _propertyType,
                      items: propertyTypeOptions(),
                      required: false,
                      onChanged: (v) => setState(() {
                        _propertyType = (v == null || v.isEmpty) ? null : v;
                        _typeError = null;
                      }),
                    ),
                    _taxSummary(),
                    if (_typeError != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8, left: 4),
                        child: Text(
                          _typeError!,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.error,
                          ),
                        ),
                      ),
                    const SizedBox(height: 14),
                    _dropdown(
                      label: 'Occupancy type',
                      value: _occupancy,
                      items: occupancyTypes,
                      onChanged: (v) =>
                          setState(() => _occupancy = v ?? _occupancy),
                    ),

                    const SizedBox(height: 24),
                    _title('Owner'),
                    TextFormField(
                      controller: _ownerCtrl,
                      enabled: !_saving,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.done,
                      decoration: const InputDecoration(
                        labelText: 'Owner name',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                      validator: (v) => (v ?? '').trim().length < 2
                          ? 'Enter the owner name'
                          : null,
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Owner present during registration'),
                      value: _ownerPresent,
                      onChanged: _saving
                          ? null
                          : (v) => setState(() => _ownerPresent = v),
                    ),

                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: _saving
                          ? null
                          : () => _save(addAnother: false),
                      child: _saving
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Save'),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: _saving ? null : () => _save(addAnother: true),
                      child: const Text('Save and add another'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LocationCard extends StatelessWidget {
  const _LocationCard({
    required this.pos,
    required this.error,
    required this.busy,
    required this.maxAccuracy,
    required this.onCapture,
  });

  final CapturedLocation? pos;
  final String? error;
  final bool busy;
  final double maxAccuracy;
  final VoidCallback? onCapture;

  @override
  Widget build(BuildContext context) {
    final p = pos;
    final good = p != null && p.accuracyMeters <= maxAccuracy;
    final borderColor = error != null
        ? AppColors.error
        : (good ? const Color(0xFF15803D) : Colors.grey.shade300);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                p == null
                    ? Icons.location_searching_rounded
                    : Icons.location_on_rounded,
                color: good ? const Color(0xFF15803D) : AppColors.textMuted,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  p == null
                      ? 'Stand at the house, then capture its location.'
                      : '${p.latitude.toStringAsFixed(6)}, '
                            '${p.longitude.toStringAsFixed(6)}\n'
                            'Accuracy ±${p.accuracyMeters.round()} m',
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: AppColors.textDark,
                  ),
                ),
              ),
            ],
          ),
          if (error != null) ...[
            const SizedBox(height: 8),
            Text(
              error!,
              style: const TextStyle(fontSize: 13, color: AppColors.error),
            ),
          ],
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: busy ? null : onCapture,
            icon: busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location_rounded),
            label: Text(p == null ? 'Capture location' : 'Capture again'),
          ),
        ],
      ),
    );
  }
}
