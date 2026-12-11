import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mptms_mobile/core/constants/property_options.dart';
import 'package:mptms_mobile/core/theme/app_theme.dart';
import 'package:mptms_mobile/core/utils/house_id.dart';
import 'package:mptms_mobile/core/utils/phone.dart';
import 'package:mptms_mobile/features/models/payment.dart';
import 'package:mptms_mobile/features/models/property.dart';
import 'package:mptms_mobile/features/services/payment_repository.dart';
import 'package:mptms_mobile/features/services/property_repository.dart';
import 'package:mptms_mobile/features/widgets/house_card.dart';

class SubmitPaymentScreen extends StatefulWidget {
  const SubmitPaymentScreen({
    super.key,
    required this.lookup,
    required this.onSubmit,
    this.initialHouseId,
    this.initialTaxYear,
  });

  final Future<HouseLookup> Function(String houseId) lookup;

  final Future<String?> Function(Payment payment) onSubmit;

  final String? initialHouseId;

  final int? initialTaxYear;

  @override
  State<SubmitPaymentScreen> createState() => _SubmitPaymentScreenState();
}

class _SubmitPaymentScreenState extends State<SubmitPaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _idCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  Property? _house;
  String? _houseProblem;
  bool _looking = false;
  bool _saving = false;

  DateTime? _transferAt;
  String? _transferError;
  int _taxYear = DateTime.now().year;

  @override
  void initState() {
    super.initState();
    final id = widget.initialHouseId;
    if (id != null) {
      _idCtrl.text = id;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _find();
      });
    }
    final y = widget.initialTaxYear;
    if (y != null) _taxYear = y;
  }

  @override
  void dispose() {
    _idCtrl.dispose();
    _phoneCtrl.dispose();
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

  String _fmt(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)}  ${two(d.hour)}:${two(d.minute)}';
  }

  int? get _tax => _house == null
      ? null
      : annualTax(
          houseType: _house!.houseType,
          propertyType: _house!.propertyType,
        );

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
      Property? ok;
      String? problem;
      if (p == null) {
        problem = r.offlineMiss
            ? 'You are offline and this house is not saved on this phone. '
                  'Connect to the internet to look it up.'
            : 'No house with this ID. Check the number.';
      } else if (p.status == PropertyStatus.pending) {
        problem =
            'This house is still waiting for approval by the office. '
            'You can submit a payment after it is approved.';
      } else if (p.status == PropertyStatus.rejected) {
        problem = 'The office rejected this house registration.';
      } else if (!paysTax(p.propertyClass)) {
        problem = 'Vacant land does not pay tax.';
      } else if (annualTax(
            houseType: p.houseType,
            propertyType: p.propertyType,
          ) ==
          null) {
        problem =
            'This house has no tax type on record. '
            'Ask the office to correct it.';
      } else {
        ok = p;
      }
      setState(() {
        _house = ok;
        _houseProblem = problem;
      });
    } catch (e) {
      debugPrint('House lookup failed: $e');
      if (!mounted) return;
      setState(() => _houseProblem = 'Could not look up the house. Try again.');
    } finally {
      if (mounted) setState(() => _looking = false);
    }
  }

  Future<void> _pickDateTime() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _transferAt ?? now,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now,
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_transferAt ?? now),
    );
    if (time == null || !mounted) return;
    final picked = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    setState(() {
      if (picked.isAfter(DateTime.now())) {
        _transferError = 'The time cannot be in the future.';
      } else {
        _transferAt = picked;
        _transferError = null;
      }
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    final formOk = _formKey.currentState!.validate();
    final house = _house;
    final tax = _tax;
    if (house == null) {
      setState(() => _houseProblem ??= 'Find the house first.');
    }
    if (_transferAt == null) {
      setState(
        () => _transferError = 'Choose the date and time the money was sent.',
      );
    }
    if (!formOk || house == null || tax == null || _transferAt == null) {
      return;
    }

    final payment = Payment(
      houseId: house.houseId,
      ownerName: house.ownerName,
      payerPhone: normalizePhone(_phoneCtrl.text)!,
      amount: tax,
      taxYear: _taxYear,
      transferAt: _transferAt!,
    );

    setState(() => _saving = true);
    try {
      final note = await widget.onSubmit(payment);
      if (!mounted) return;
      Navigator.of(context)
          .pop(note ?? 'Payment for ${house.houseId} submitted.');
    } on PaymentException catch (e) {
      _snack(e.message, error: true);
    } catch (e) {
      debugPrint('Submit payment failed: $e');
      _snack('Could not submit. Please try again.', error: true);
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
    final tax = _tax;
    final year = DateTime.now().year;

    return Scaffold(
      appBar: AppBar(title: const Text('Submit payment')),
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
                      _title('Payment'),
                      TextFormField(
                        controller: _phoneCtrl,
                        enabled: !_saving,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.done,
                        decoration: const InputDecoration(
                          labelText: 'Phone the money was sent from',
                          prefixIcon: Icon(Icons.phone_outlined),
                        ),
                        validator: (v) => normalizePhone(v ?? '') == null
                            ? 'Enter a valid phone number'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      InkWell(
                        onTap: _saving ? null : _pickDateTime,
                        borderRadius: BorderRadius.circular(12),
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: 'Date and time the money was sent',
                            prefixIcon: const Icon(
                              Icons.event_available_rounded,
                            ),
                            errorText: _transferError,
                          ),
                          child: Text(
                            _transferAt == null
                                ? 'Tap to choose'
                                : _fmt(_transferAt!),
                            style: TextStyle(
                              fontSize: 16,
                              color: _transferAt == null
                                  ? AppColors.textMuted
                                  : AppColors.textDark,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Tax year',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final y in [year, year - 1])
                            ChoiceChip(
                              label: Text('$y'),
                              selected: _taxYear == y,
                              onSelected: _saving
                                  ? null
                                  : (_) => setState(() => _taxYear = y),
                            ),
                        ],
                      ),
                      const Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: Text(
                          'Use last year only for a late payment.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.teal.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.payments_outlined,
                              color: AppColors.teal,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Amount: \$$tax',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.teal,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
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
                            : const Text('Submit payment'),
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
