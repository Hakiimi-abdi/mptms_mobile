import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mptms_mobile/core/theme/app_theme.dart';
import 'package:mptms_mobile/features/providers/tax_board_provider.dart';

enum _Filter { unpaid, awaiting, paid, exempt, all }

class TaxStatusTab extends ConsumerStatefulWidget {
  const TaxStatusTab({
    super.key,
    required this.onPayHouse,
    required this.onOpenPayment,
  });

  final void Function(String houseId, int year) onPayHouse;
  final void Function(String docId) onOpenPayment;

  @override
  ConsumerState<TaxStatusTab> createState() => _TaxStatusTabState();
}

class _TaxStatusTabState extends ConsumerState<TaxStatusTab> {
  late int _year = DateTime.now().year;
  _Filter _filter = _Filter.unpaid;
  String _query = '';

  bool _inFilter(TaxRow r, _Filter f) => switch (f) {
    _Filter.unpaid => r.state == TaxState.unpaid || r.state == TaxState.problem,
    _Filter.awaiting => r.state == TaxState.awaiting,
    _Filter.paid => r.state == TaxState.paid,
    _Filter.exempt => r.state == TaxState.waived,
    _Filter.all => true,
  };

  String _label(_Filter f) => switch (f) {
    _Filter.unpaid => 'Unpaid',
    _Filter.awaiting => 'Awaiting',
    _Filter.paid => 'Paid',
    _Filter.exempt => 'Exempt',
    _Filter.all => 'All',
  };

  (String, Color) _style(TaxState s) => switch (s) {
    TaxState.paid => ('Paid', const Color(0xFF15803D)),
    TaxState.awaiting => ('Awaiting', const Color(0xFFB45309)),
    TaxState.problem => ('Problem', AppColors.error),
    TaxState.unpaid => ('Unpaid', const Color(0xFFC2410C)),
    TaxState.waived => ('Exempt', const Color(0xFF0369A1)),
  };

  void _tap(TaxRow r) {
    switch (r.state) {
      case TaxState.unpaid:
        widget.onPayHouse(r.house.houseId, _year);
      case TaxState.problem || TaxState.awaiting:
        widget.onOpenPayment(r.payment!.docId);
      case TaxState.paid:
        if (r.payment != null) {
          widget.onOpenPayment(r.payment!.docId);
        } else {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              const SnackBar(
                behavior: SnackBarBehavior.floating,
                content: Text('Paid. Verified by the office.'),
              ),
            );
        }
      case TaxState.waived:
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              content: Text('Exempt for $_year. No payment is needed.'),
            ),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final area = ref.watch(areaProvider);
    final thisYear = DateTime.now().year;

    if (area.village == null || area.section == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text(
            'No area is assigned to your account yet. Ask the office.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: AppColors.textMuted),
          ),
        ),
      );
    }

    final board = ref.watch(taxBoardProvider(_year));

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: board.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Text(
                'Could not load the houses. Check your connection.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
          data: (all) {
            final q = _query.trim().toLowerCase();
            final list = all
                .where(
                  (r) =>
                      _inFilter(r, _filter) &&
                      (q.isEmpty ||
                          '${r.house.houseId} ${r.house.ownerName}'
                              .toLowerCase()
                              .contains(q)),
                )
                .toList();
            final total = all
                .where((r) => r.state != TaxState.waived)
                .fold<int>(0, (s, r) => s + r.tax);
            final collected = all
                .where((r) => r.state == TaxState.paid)
                .fold<int>(0, (s, r) => s + r.tax);

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              children: [
                Text(
                  '${area.village} · ${area.section}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Collected \$$collected of \$$total for $_year',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final y in [thisYear, thisYear - 1])
                      ChoiceChip(
                        label: Text('$y'),
                        selected: _year == y,
                        onSelected: (_) => setState(() => _year = y),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: const InputDecoration(
                    hintText: 'Search by house ID or owner',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final f in _Filter.values)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(
                              '${_label(f)} (${all.where((r) => _inFilter(r, f)).length})',
                            ),
                            selected: _filter == f,
                            onSelected: (_) => setState(() => _filter = f),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (list.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Text(
                      'No houses match.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  )
                else
                  Material(
                    color: Colors.white,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: Colors.grey.shade200),
                    ),
                    child: Column(
                      children: [
                        for (var i = 0; i < list.length; i++) ...[
                          if (i > 0) const Divider(height: 1),
                          _Tile(
                            row: list[i],
                            style: _style(list[i].state),
                            onTap: () => _tap(list[i]),
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.row, required this.style, required this.onTap});
  final TaxRow row;
  final (String, Color) style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (label, color) = style;
    final note = row.state == TaxState.problem ? row.payment?.reason : null;

    return ListTile(
      onTap: onTap,
      isThreeLine: note != null,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.12),
        child: Icon(Icons.home_work_rounded, color: color, size: 22),
      ),
      title: Text(
        '${row.house.houseId} · ${row.house.ownerName}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${row.house.propertyClass} · \$${row.tax}/yr'),
          if (note != null)
            Text(
              note,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.error),
            ),
        ],
      ),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ),
    );
  }
}
