import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mptms_mobile/core/theme/app_theme.dart';
import 'package:mptms_mobile/features/models/submission.dart';
import 'package:mptms_mobile/features/providers/property_provider.dart';
import 'package:mptms_mobile/features/widgets/submission_tile.dart';

class SubmissionListTab extends ConsumerWidget {
  const SubmissionListTab({
    super.key,
    required this.kind,
    required this.emptyText,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
  });

  /// null = show every kind (the "All activity" view).
  final SubmissionKind? kind;
  final String emptyText;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(mySubmissionsProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: onAction == null
          ? null
          : FloatingActionButton.extended(
              onPressed: onAction,
              backgroundColor: AppColors.teal,
              foregroundColor: Colors.white,
              icon: Icon(actionIcon),
              label: Text(actionLabel!),
            ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: async.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => const _Message(
              'Could not load your list. Check your connection.',
            ),
            data: (all) {
              final items = kind == null
                  ? all
                  : all.where((s) => s.kind == kind).toList();
              if (items.isEmpty) return _Message(emptyText);
              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
                children: [
                  Material(
                    color: Colors.white,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: Colors.grey.shade200),
                    ),
                    child: Column(
                      children: [
                        for (var i = 0; i < items.length; i++) ...[
                          if (i > 0) const Divider(height: 1),
                          SubmissionTile(items[i]),
                        ],
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 16,
          height: 1.4,
          color: AppColors.textMuted,
        ),
      ),
    ),
  );
}
