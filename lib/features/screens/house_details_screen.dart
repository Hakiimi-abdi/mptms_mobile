import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mptms_mobile/core/constants/property_options.dart';
import 'package:mptms_mobile/core/theme/app_theme.dart';
import 'package:mptms_mobile/core/utils/format.dart';
import 'package:mptms_mobile/features/models/property.dart';
import 'package:mptms_mobile/features/providers/auth_provider.dart';
import 'package:mptms_mobile/features/providers/property_provider.dart';
import 'package:mptms_mobile/features/screens/register_house_screen.dart';
import 'package:mptms_mobile/features/screens/report_case_screen.dart';
import 'package:mptms_mobile/features/services/property_repository.dart';
import 'package:url_launcher/url_launcher.dart';

class HouseDetailScreen extends ConsumerWidget {
  const HouseDetailScreen({super.key, required this.houseId});
  final String houseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(myPropertiesProvider);

    return Scaffold(
      appBar: AppBar(title: Text(houseId)),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) =>
            const Center(child: Text('Could not load this house.')),
        data: (list) {
          Property? found;
          for (final p in list) {
            if (p.houseId == houseId) {
              found = p;
              break;
            }
          }
          if (found == null) {
            return const Center(child: Text('House not found.'));
          }
          return _Body(house: found);
        },
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.house});
  final Property house;

  Future<void> _fix(BuildContext context, WidgetRef ref) async {
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return;
    final repo = ref.read(propertyRepositoryProvider);

    final message = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => RegisterHouseScreen(
          existing: house,
          onSubmit: (p) async {
            final outcome = await repo.resubmit(p, uid);
            return outcome == SaveOutcome.queued
                ? 'Saved. It will be sent when you are online.'
                : 'Sent to the office again.';
          },
        ),
      ),
    );
    if (message != null && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(behavior: SnackBarBehavior.floating, content: Text(message)),
        );
    }
  }

  Future<void> _report(BuildContext context, WidgetRef ref) async {
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return;
    final houses = ref.read(propertyRepositoryProvider);
    final cases = ref.read(caseRepositoryProvider);

    final message = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => ReportCaseScreen(
          lookup: houses.lookup,
          initialHouseId: house.houseId,
          initialCategory: 'wrong_house_details',
          messageHint:
              'What is wrong, and what is correct? '
              'For example: the owner is now Ahmed Ali.',
          onSubmit: (report) async {
            final outcome = await cases.create(report, uid);
            return outcome == SaveOutcome.queued
                ? 'Saved. It will be sent when you are online.'
                : null;
          },
        ),
      ),
    );
    if (message != null && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(behavior: SnackBarBehavior.floating, content: Text(message)),
        );
    }
  }

  Future<void> _openMap(BuildContext context, Property h) async {
    final uri = Uri.parse(
      'https://www.google.com/maps?q=${h.latitude},${h.longitude}',
    );
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text('Could not open the map.'),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final h = house;
    final rejected = h.status == PropertyStatus.rejected;
    final tax = annualTax(houseType: h.houseType, propertyType: h.propertyType);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            if (h.pendingWrite) ...[
              const Text(
                'Waiting to send. Connect to the internet.',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFB45309),
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (rejected && h.rejectReason != null) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.error.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.cancel_outlined,
                      size: 20,
                      color: AppColors.error,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Rejected: ${h.rejectReason}',
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.4,
                          color: AppColors.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (h.status == PropertyStatus.pending && h.rejectReason != null)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFB45309).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFFB45309).withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.refresh_rounded,
                      size: 20,
                      color: Color(0xFFB45309),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Sent again. Earlier rejection: ${h.rejectReason}',
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.4,
                          color: Color(0xFFB45309),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Material(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: Colors.grey.shade200),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    _Row('Status', _statusLabel(h.status)),
                    _Row('Owner', h.ownerName),
                    _Row('Owner present', h.ownerPresent ? 'Yes' : 'No'),
                    _Row('Area', '${h.village} · ${h.section}'),
                    _Row('Class', h.propertyClass),
                    _Row('House type', houseTypes[h.houseType]?.label ?? '—'),
                    _Row(
                      'Property type',
                      propertyTypes[h.propertyType]?.label ?? '—',
                    ),
                    _Row(
                      'Occupancy',
                      occupancyTypes[h.occupancyType] ?? h.occupancyType,
                    ),
                    _Row('Annual tax', tax == null ? '—' : '\$$tax'),
                    _Row(
                      'Location',
                      '${h.latitude.toStringAsFixed(6)}, '
                          '${h.longitude.toStringAsFixed(6)}',
                      action: TextButton.icon(
                        onPressed: () => _openMap(context, h),
                        icon: const Icon(Icons.map_outlined, size: 18),
                        label: const Text('Open map'),
                      ),
                    ),
                    _Row('Submitted on', fmtDateTime(h.createdAt), last: true),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            if (rejected)
              ElevatedButton(
                onPressed: () => _fix(context, ref),
                child: const Text('Correct and send again'),
              )
            else if (h.status == PropertyStatus.pending)
              const Text(
                'Waiting for the office. A house can be corrected only if it is rejected.',
                style: TextStyle(fontSize: 14, color: AppColors.textMuted),
              )
            else
              OutlinedButton.icon(
                onPressed: () => _report(context, ref),
                icon: const Icon(Icons.edit_note_rounded),
                label: const Text('Report a wrong detail'),
              ),
          ],
        ),
      ),
    );
  }

  String _statusLabel(PropertyStatus s) => switch (s) {
    PropertyStatus.pending => 'Pending',
    PropertyStatus.approved => 'Approved',
    PropertyStatus.rejected => 'Rejected',
  };
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value, {this.action, this.last = false});
  final String label;
  final String value;
  final Widget? action;
  final bool last;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 12),
    decoration: BoxDecoration(
      border: last
          ? null
          : Border(bottom: BorderSide(color: Colors.grey.shade200)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: const TextStyle(fontSize: 14, color: AppColors.textMuted),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
        ),
        if (action != null) action!,
      ],
    ),
  );
}
