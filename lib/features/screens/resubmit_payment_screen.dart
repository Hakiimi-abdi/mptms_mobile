import 'package:material_ui/material_ui.dart';
import 'package:mptms_mobile/core/theme/app_theme.dart';
import 'package:mptms_mobile/core/utils/format.dart';
import 'package:mptms_mobile/core/utils/phone.dart';
import 'package:mptms_mobile/core/utils/pick_date_time.dart';
import 'package:mptms_mobile/features/models/payment.dart';
import 'package:mptms_mobile/features/services/payment_repository.dart';

class ResubmitPaymentScreen extends StatefulWidget {
  const ResubmitPaymentScreen({
    super.key,
    required this.payment,
    required this.onSubmit,
  });

  final Payment payment;
  final Future<String?> Function(String phone, DateTime transferAt) onSubmit;

  @override
  State<ResubmitPaymentScreen> createState() => _ResubmitPaymentScreenState();
}

class _ResubmitPaymentScreenState extends State<ResubmitPaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _phone = TextEditingController(
    text: formatPhone(widget.payment.payerPhone),
  );
  late DateTime _transferAt = widget.payment.transferAt;
  String? _timeError;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await pickPastDateTime(context, initial: _transferAt);
    if (picked == null || !mounted) return;
    setState(() {
      if (picked.isAfter(DateTime.now())) {
        _timeError = 'The time cannot be in the future.';
      } else {
        _transferAt = picked;
        _timeError = null;
      }
    });
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    final phone = normalizePhone(_phone.text)!;
    final p = widget.payment;

    if (phone == p.payerPhone && _transferAt == p.transferAt) {
      setState(
        () => _error =
            'Change the phone number or the time. The '
            'office already saw these details.',
      );
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final note = await widget.onSubmit(phone, _transferAt);
      if (!mounted) return;
      Navigator.of(context).pop(note ?? 'Payment for ${p.houseId} sent again.');
    } on PaymentException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      debugPrint('Resubmit failed: $e');
      if (mounted) setState(() => _error = 'Could not send. Try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.payment;
    return Scaffold(
      appBar: AppBar(title: Text('Correct ${p.houseId}')),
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
                    Text(
                      '${p.ownerName} · ${p.taxYear} · \$${p.amount}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    if (p.reason != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Office: ${p.reason}',
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _phone,
                      enabled: !_saving,
                      keyboardType: TextInputType.phone,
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
                      onTap: _saving ? null : _pickTime,
                      borderRadius: BorderRadius.circular(12),
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: 'Date and time the money was sent',
                          prefixIcon: const Icon(Icons.event_available_rounded),
                          errorText: _timeError,
                        ),
                        child: Text(
                          fmtDateTime(_transferAt),
                          style: const TextStyle(fontSize: 16),
                        ),
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 14),
                      Text(
                        _error!,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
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
                          : const Text('Send again'),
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
