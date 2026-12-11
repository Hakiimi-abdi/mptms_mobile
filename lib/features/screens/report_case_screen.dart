import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mptms_mobile/core/constants/case_options.dart';
import 'package:mptms_mobile/core/constants/office_hours.dart';
import 'package:mptms_mobile/core/theme/app_theme.dart';
import 'package:mptms_mobile/core/utils/house_id.dart';
import 'package:mptms_mobile/core/utils/phone.dart';
import 'package:mptms_mobile/features/models/case_report.dart';
import 'package:mptms_mobile/features/models/property.dart';
import 'package:mptms_mobile/features/services/case_repository.dart';
import 'package:mptms_mobile/features/services/property_repository.dart';
import 'package:mptms_mobile/features/widgets/house_card.dart';

class ReportCaseScreen extends StatefulWidget {
  const ReportCaseScreen({
    super.key,
    required this.lookup,
    required this.onSubmit,
    this.initialHouseId,
    this.initialCategory,
    this.messageHint,
  });

  final Future<HouseLookup> Function(String houseId) lookup;

  final Future<String?> Function(CaseReport report) onSubmit;

  final String? initialHouseId;
  final String? initialCategory;
  final String? messageHint;

  @override
  State<ReportCaseScreen> createState() => _ReportCaseScreenState();
}

class _ReportCaseScreenState extends State<ReportCaseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _idCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _messageCtrl = TextEditingController();

  Property? _house;
  String? _houseProblem;
  bool _looking = false;
  bool _saving = false;

  String? _category;
  bool _wantsAppointment = false;
  DateTime? _date;
  int? _slot;
  String? _appointmentError;

  @override
  void initState() {
    super.initState();
    final cat = widget.initialCategory;
    if (cat != null && caseCategories.containsKey(cat)) _category = cat;
    final id = widget.initialHouseId;
    if (id != null) {
      _idCtrl.text = id;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _find();
      });
    }
  }

  @override
  void dispose() {
    _idCtrl.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _messageCtrl.dispose();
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

  String _fmtDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  Future<void> _find() async {
    final id = _idCtrl.text.trim().toUpperCase();
    if (!isValidHouseId(id)) {
      setState(() {
        _house = null;
        _houseProblem = 'Enter a valid house ID first.';
      });
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _looking = true;
      _house = null;
      _houseProblem = null;
    });
    try {
      final r = await widget.lookup(id);
      if (!mounted) return;
      final p = r.property;
      setState(() {
        if (p == null) {
          _houseProblem = r.offlineMiss
              ? 'You are offline and this house is not saved on this phone. '
                    'Connect to the internet to look it up.'
              : 'No house with this ID. Check the number.';
        } else {
          _house = p;
          if (_nameCtrl.text.trim().isEmpty) _nameCtrl.text = p.ownerName;
        }
      });
    } catch (e) {
      debugPrint('House lookup failed: $e');
      if (!mounted) return;
      setState(() => _houseProblem = 'Could not look up the house. Try again.');
    } finally {
      if (mounted) setState(() => _looking = false);
    }
  }

  List<int> _availableSlots() {
    final all = appointmentSlots();
    final d = _date;
    if (d == null) return all;
    final now = DateTime.now();
    final isToday =
        d.year == now.year && d.month == now.month && d.day == now.day;
    if (!isToday) return all;
    final nowMinutes = now.hour * 60 + now.minute;
    return all.where((m) => m > nowMinutes).toList();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final first = DateTime(now.year, now.month, now.day);
    final initial = (_date != null && isOfficeDay(_date!))
        ? _date!
        : nextOfficeDay(first);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: first.add(const Duration(days: 60)),
      selectableDayPredicate: isOfficeDay,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _date = picked;
      _slot = null;
      _appointmentError = null;
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    final formOk = _formKey.currentState!.validate();
    final house = _house;
    if (house == null) {
      setState(() => _houseProblem ??= 'Find the house first.');
    }

    DateTime? appointment;
    if (_wantsAppointment) {
      if (_date == null || _slot == null) {
        setState(() => _appointmentError = 'Choose a day and a time.');
      } else {
        appointment = DateTime(
          _date!.year,
          _date!.month,
          _date!.day,
          _slot! ~/ 60,
          _slot! % 60,
        );
      }
    }
    if (!formOk ||
        house == null ||
        (_wantsAppointment && appointment == null)) {
      return;
    }

    final report = CaseReport(
      houseId: house.houseId,
      category: _category!,
      complainantName: _nameCtrl.text.trim(),
      complainantPhone: normalizePhone(_phoneCtrl.text)!,
      message: _messageCtrl.text.trim(),
      appointmentAt: appointment,
    );

    setState(() => _saving = true);
    try {
      final note = await widget.onSubmit(report);
      if (!mounted) return;
      Navigator.of(context).pop(note ?? 'Sent to the office.');
    } on CaseException catch (e) {
      _snack(e.message, error: true);
    } catch (e) {
      debugPrint('Submit case failed: $e');
      _snack('Could not send. Please try again.', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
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

  @override
  Widget build(BuildContext context) {
    final house = _house;
    final slots = _availableSlots();

    return Scaffold(
      appBar: AppBar(title: const Text('Complaint or appointment')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              child: Form(
                key: _formKey,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _title('House'),
                    TextFormField(
                      controller: _idCtrl,
                      enabled: !_saving,
                      textCapitalization: TextCapitalization.characters,
                      textInputAction: TextInputAction.search,
                      autocorrect: false,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'[A-Za-z0-9-]'),
                        ),
                      ],
                      onChanged: (_) {
                        if (_house != null || _houseProblem != null) {
                          setState(() {
                            _house = null;
                            _houseProblem = null;
                          });
                        }
                      },
                      onFieldSubmitted: (_) => _find(),
                      decoration: const InputDecoration(
                        labelText: 'House ID',
                        prefixIcon: Icon(Icons.tag_rounded),
                      ),
                      validator: (v) => (v ?? '').trim().isEmpty
                          ? 'Enter the house ID'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: (_looking || _saving) ? null : _find,
                      icon: _looking
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.search_rounded),
                      label: const Text('Find house'),
                    ),
                    if (_houseProblem != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _houseProblem!,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.4,
                          color: AppColors.error,
                        ),
                      ),
                    ],
                    if (house != null) ...[
                      const SizedBox(height: 12),
                      HouseCard(house),
                      const SizedBox(height: 24),
                      _title('Complaint'),
                      DropdownButtonFormField<String>(
                        initialValue: _category,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'What is it about?',
                        ),
                        items: [
                          for (final e in caseCategories.entries)
                            DropdownMenuItem(
                              value: e.key,
                              child: Text(e.value),
                            ),
                        ],
                        onChanged: _saving
                            ? null
                            : (v) => setState(() => _category = v),
                        validator: (v) =>
                            v == null ? 'Choose what it is about' : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _nameCtrl,
                        enabled: !_saving,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Name of the person complaining',
                          prefixIcon: Icon(Icons.person_outline_rounded),
                        ),
                        validator: (v) =>
                            (v ?? '').trim().length < 2 ? 'Enter a name' : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _phoneCtrl,
                        enabled: !_saving,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Contact phone',
                          helperText: 'The office will use it to reach them.',
                          prefixIcon: Icon(Icons.phone_outlined),
                        ),
                        validator: (v) => normalizePhone(v ?? '') == null
                            ? 'Enter a valid phone number'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _messageCtrl,
                        enabled: !_saving,
                        minLines: 4,
                        maxLines: 6,
                        maxLength: 1000,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          labelText: 'Write the complaint',
                          hintText: widget.messageHint,
                          alignLabelWithHint: true,
                        ),
                        validator: (v) => (v ?? '').trim().length < 5
                            ? 'Write at least a few words'
                            : null,
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Request an appointment at the office',
                        ),
                        value: _wantsAppointment,
                        onChanged: _saving
                            ? null
                            : (v) => setState(() {
                                _wantsAppointment = v;
                                _appointmentError = null;
                              }),
                      ),
                      if (_wantsAppointment) ...[
                        const SizedBox(height: 6),
                        InkWell(
                          onTap: _saving ? null : _pickDate,
                          borderRadius: BorderRadius.circular(12),
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'Preferred day',
                              prefixIcon: Icon(Icons.event_rounded),
                            ),
                            child: Text(
                              _date == null
                                  ? 'Tap to choose'
                                  : _fmtDate(_date!),
                              style: TextStyle(
                                fontSize: 16,
                                color: _date == null
                                    ? AppColors.textMuted
                                    : AppColors.textDark,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        DropdownButtonFormField<int>(
                          key: ValueKey(_date),
                          initialValue: _slot,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Preferred time',
                            prefixIcon: Icon(Icons.schedule_rounded),
                          ),
                          items: [
                            for (final m in slots)
                              DropdownMenuItem(
                                value: m,
                                child: Text(slotLabel(m)),
                              ),
                          ],
                          onChanged: (_saving || _date == null)
                              ? null
                              : (v) => setState(() {
                                  _slot = v;
                                  _appointmentError = null;
                                }),
                        ),
                        if (_date != null && slots.isEmpty)
                          const Padding(
                            padding: EdgeInsets.only(top: 6),
                            child: Text(
                              'No times left today. Choose another day.',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.error,
                              ),
                            ),
                          ),
                        if (_appointmentError != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              _appointmentError!,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.error,
                              ),
                            ),
                          ),
                        const Padding(
                          padding: EdgeInsets.only(top: 6),
                          child: Text(
                            'Open Saturday to Thursday, 08:00 to 17:00. '
                            'This is the time asked for. The office will '
                            'confirm it.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: _saving ? null : _save,
                        child: _saving
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Send to the office'),
                      ),
                    ],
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
