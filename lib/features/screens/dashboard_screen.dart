import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mptms_mobile/features/models/submission.dart';
import 'package:mptms_mobile/features/providers/auth_provider.dart';
import 'package:mptms_mobile/features/providers/property_provider.dart';
import 'package:mptms_mobile/features/screens/cases_tab.dart';
import 'package:mptms_mobile/features/screens/home_tab_screen.dart';
import 'package:mptms_mobile/features/screens/payment_detail_screen.dart';
import 'package:mptms_mobile/features/screens/payments_tab.dart';
import 'package:mptms_mobile/features/screens/register_house_screen.dart';
import 'package:mptms_mobile/features/screens/report_case_screen.dart';
import 'package:mptms_mobile/features/screens/submission_list_tab_screen.dart';
import 'package:mptms_mobile/features/screens/submit_payment_screen.dart';
import 'package:mptms_mobile/features/services/property_repository.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  int _index = 0;

  static const _titles = ['MPTMS Field', 'Houses', 'Payments', 'Cases'];

  Future<void> _openRegisterHouse() async {
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return;
    final repo = ref.read(propertyRepositoryProvider);
    final village =
        ref.read(userProfileProvider).value?.data()?['village'] as String?;

    final message = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => RegisterHouseScreen(
          initialVillage: village,
          onSubmit: (property) async {
            final outcome = await repo.create(property, uid);
            return outcome == SaveOutcome.queued
                ? 'Saved ${property.houseId}. It will be sent when you are online.'
                : null;
          },
        ),
      ),
    );
    if (message != null && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(behavior: SnackBarBehavior.floating, content: Text(message)),
        );
    }
  }

  Future<void> _openSubmitPayment({String? houseId, int? year}) async {
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return;
    final houses = ref.read(propertyRepositoryProvider);
    final payments = ref.read(paymentRepositoryProvider);

    final message = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => SubmitPaymentScreen(
          lookup: houses.lookup,
          initialHouseId: houseId,
          initialTaxYear: year,
          onSubmit: (payment) async {
            final outcome = await payments.create(payment, uid);
            return outcome == SaveOutcome.queued
                ? 'Payment saved. It will be sent when you are online.'
                : null;
          },
        ),
      ),
    );
    if (message != null && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(behavior: SnackBarBehavior.floating, content: Text(message)),
        );
    }
  }

  Future<void> _openCase() async {
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return;
    final houses = ref.read(propertyRepositoryProvider);
    final cases = ref.read(caseRepositoryProvider);

    final message = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => ReportCaseScreen(
          lookup: houses.lookup,
          onSubmit: (report) async {
            final outcome = await cases.create(report, uid);
            return outcome == SaveOutcome.queued
                ? 'Saved. It will be sent when you are online.'
                : null;
          },
        ),
      ),
    );
    if (message != null && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(behavior: SnackBarBehavior.floating, content: Text(message)),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_index]),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Menu',
            icon: const Icon(Icons.more_vert_rounded, color: Colors.white),
            onSelected: (value) {
              if (value == 'signout') {
                ref.read(authServiceProvider).signOut();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'signout',
                child: Row(
                  children: [
                    Icon(Icons.logout_rounded),
                    SizedBox(width: 12),
                    Text('Sign out'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: IndexedStack(
        index: _index,
        children: [
          HomeTab(
            onRegisterHouse: _openRegisterHouse,
            onViewHouses: () => setState(() => _index = 1),
            onSubmitPayment: _openSubmitPayment,
            onComplaint: () => setState(() => _index = 3),
          ),

          SubmissionListTab(
            kind: SubmissionKind.property,
            emptyText: 'No houses yet. Tap Register house to add one.',
            actionLabel: 'Register house',
            actionIcon: Icons.add_home_work_rounded,
            onAction: _openRegisterHouse,
          ),
          PaymentsTab(
            onSubmitPayment: () => _openSubmitPayment(),
            onPayHouse: (id, year) =>
                _openSubmitPayment(houseId: id, year: year),
            onOpenPayment: (docId) => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => PaymentDetailScreen(docId: docId),
              ),
            ),
          ),
          CasesTab(onNewCase: _openCase),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.home_work_outlined),
            selectedIcon: Icon(Icons.home_work_rounded),
            label: 'Houses',
          ),
          NavigationDestination(
            icon: Icon(Icons.payments_outlined),
            selectedIcon: Icon(Icons.payments_rounded),
            label: 'Payments',
          ),
          NavigationDestination(
            icon: Icon(Icons.support_agent_outlined),
            selectedIcon: Icon(Icons.support_agent_rounded),
            label: 'Cases',
          ),
        ],
      ),
    );
  }
}
