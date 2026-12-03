import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/auth_state.dart';
import '../../core/brand.dart';
import '../../core/constants.dart';
import '../../core/premium_ui.dart';
import '../attendance/attendance_screen.dart';
import '../auth/login_screen.dart';
import '../expense/expense_screen.dart';
import '../leave/leave_screen.dart';
import '../notifications/notifications_screen.dart';
import '../payslip/payslip_screen.dart';
import '../profile/profile_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;

  void _selectTab(int index) => setState(() => _selectedIndex = index);

  void _openModule(Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  Future<void> _logout() async {
    await context.read<AuthState>().logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      _HomeOverview(
        onOpenAttendance: () => _selectTab(1),
        onOpenRequests: () => _selectTab(2),
        onOpenModule: _openModule,
        onLogout: _logout,
      ),
      const AttendanceScreen(),
      _RequestsHub(onOpenModule: _openModule),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: pages[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _selectTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.grid_view_rounded),
            selectedIcon: Icon(Icons.grid_view_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.fingerprint_rounded),
            selectedIcon: Icon(Icons.fingerprint_rounded),
            label: 'Attendance',
          ),
          NavigationDestination(
            icon: Icon(Icons.layers_outlined),
            selectedIcon: Icon(Icons.layers_rounded),
            label: 'Requests',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class _HomeOverview extends StatelessWidget {
  const _HomeOverview({
    required this.onOpenAttendance,
    required this.onOpenRequests,
    required this.onOpenModule,
    required this.onLogout,
  });

  final VoidCallback onOpenAttendance;
  final VoidCallback onOpenRequests;
  final void Function(Widget screen) onOpenModule;
  final Future<void> Function() onLogout;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    final hasOfficePin = ApiConfig.officeLatitudeValue != null &&
        ApiConfig.officeLongitudeValue != null;

    return Scaffold(
      appBar: PremiumAppBar(
        title: 'c2eHRMS',
        subtitle: 'Your workday, elevated',
        icon: Icons.auto_awesome_rounded,
        showBack: false,
        actions: [
          IconButton(
            tooltip: 'Notifications',
            icon: const Icon(Icons.notifications_none_rounded),
            onPressed: () => onOpenModule(const NotificationsScreen()),
          ),
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout_rounded),
            onPressed: onLogout,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          _HeroGreeting(employeeId: auth.employeeId),
          const SizedBox(height: 18),
          _AttendanceHero(
            officePinConfigured: hasOfficePin,
            onTap: onOpenAttendance,
          ),
          const SizedBox(height: 14),
          _WorkdayFlowCard(
            onCheckIn: onOpenAttendance,
            onLeave: () => onOpenModule(const LeaveScreen()),
            onPayslip: () => onOpenModule(const PayslipScreen()),
          ),
          const SizedBox(height: 24),
          _SectionHeading(
            title: 'Quick actions',
            subtitle: 'Your most-used workplace tools',
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _QuickAction(
                  icon: Icons.event_available_outlined,
                  title: 'Apply leave',
                  color: const Color(0xFF8E5B9E),
                  onTap: () => onOpenModule(const LeaveScreen()),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _QuickAction(
                  icon: Icons.receipt_long_outlined,
                  title: 'New expense',
                  color: const Color(0xFFB0783C),
                  onTap: () => onOpenModule(const ExpenseScreen()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _WideAction(
            icon: Icons.payments_outlined,
            title: 'View latest payslip',
            subtitle: 'Review your salary breakdown and payroll history',
            color: const Color(0xFF3B806F),
            onTap: () => onOpenModule(const PayslipScreen()),
          ),
          const SizedBox(height: 24),
          _SectionHeading(
            title: 'Your workspace',
            subtitle: 'Everything you need, one tap away',
            actionLabel: 'View all',
            onAction: onOpenRequests,
          ),
          const SizedBox(height: 12),
          _WorkspacePreview(onOpenModule: onOpenModule),
          const SizedBox(height: 24),
          const _FirstWeekInsight(),
        ],
      ),
    );
  }
}

class _HeroGreeting extends StatelessWidget {
  const _HeroGreeting({this.employeeId});

  final String? employeeId;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final greeting = now.hour < 12
        ? 'Good morning'
        : now.hour < 17
            ? 'Good afternoon'
            : 'Good evening';
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 16, 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF18253A), Color(0xFF2C4775)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(
            color: Color(0x2418253A),
            blurRadius: 24,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(.10),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFE3C47D), width: 2),
            ),
            child: const Icon(Icons.person_outline_rounded,
                color: Color(0xFFE3C47D), size: 30),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  greeting,
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: Colors.white70),
                ),
                const SizedBox(height: 4),
                Text(
                  'Your workday, elevated.',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  employeeId == null
                      ? 'Secure employee self-service'
                      : 'Employee self-service is ready',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: const Color(0xFFE3C47D)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AttendanceHero extends StatelessWidget {
  const _AttendanceHero(
      {required this.officePinConfigured, required this.onTap});

  final bool officePinConfigured;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      onTap: onTap,
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xFF3159A8).withOpacity(.11),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Padding(
              padding: EdgeInsets.all(13),
              child: Icon(Icons.fingerprint_rounded,
                  color: Color(0xFF3159A8), size: 28),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Attendance',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  officePinConfigured
                      ? 'Secure location check-in is ready'
                      : 'Complete your office setup to check in',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: const Color(0xFF7A8598)),
                ),
              ],
            ),
          ),
          const Icon(Icons.arrow_forward_ios_rounded,
              size: 17, color: Color(0xFF7A8598)),
        ],
      ),
    );
  }
}

class _WorkdayFlowCard extends StatelessWidget {
  const _WorkdayFlowCard({
    required this.onCheckIn,
    required this.onLeave,
    required this.onPayslip,
  });

  final VoidCallback onCheckIn;
  final VoidCallback onLeave;
  final VoidCallback onPayslip;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 17, 14, 14),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF5F3),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFD9ECE8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const BrandMark(size: 28),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  'c2eHRMS',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF17263F),
                      ),
                ),
              ),
              const Icon(Icons.notifications_none_rounded,
                  size: 20, color: Color(0xFF607A77)),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            'Your workday flow',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: const Color(0xFF17263F),
                ),
          ),
          const SizedBox(height: 5),
          Text(
            'Keep your daily employee actions in one place',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: const Color(0xFF607A77)),
          ),
          const SizedBox(height: 14),
          _WorkdayFlowStep(
            icon: Icons.fingerprint_rounded,
            title: 'Check-in',
            subtitle: 'Verify your office location',
            onTap: onCheckIn,
            showConnector: true,
          ),
          _WorkdayFlowStep(
            icon: Icons.event_available_rounded,
            title: 'Leave request',
            subtitle: 'Apply and track your leave',
            onTap: onLeave,
            showConnector: true,
          ),
          _WorkdayFlowStep(
            icon: Icons.payments_rounded,
            title: 'Payslip',
            subtitle: 'View your salary record',
            onTap: onPayslip,
          ),
        ],
      ),
    );
  }
}

class _WorkdayFlowStep extends StatelessWidget {
  const _WorkdayFlowStep({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.showConnector = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool showConnector;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$title. $subtitle',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 28,
                child: Column(
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0xFFD7EFE8),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Icon(icon,
                            size: 16, color: const Color(0xFF2E8B79)),
                      ),
                    ),
                    if (showConnector)
                      Container(
                        width: 1.5,
                        height: 25,
                        color: const Color(0xFFA7D6CC),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF17263F))),
                      const SizedBox(height: 2),
                      Text(subtitle,
                          style: const TextStyle(
                              fontSize: 12, color: Color(0xFF607A77))),
                    ],
                  ),
                ),
              ),
              const Icon(Icons.arrow_forward_ios_rounded,
                  size: 14, color: Color(0xFF6A8581)),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading(
      {required this.title,
      required this.subtitle,
      this.actionLabel,
      this.onAction});

  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 3),
              Text(subtitle,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: const Color(0xFF7A8598))),
            ],
          ),
        ),
        if (actionLabel != null)
          TextButton(onPressed: onAction, child: Text(actionLabel!)),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction(
      {required this.icon,
      required this.title,
      required this.color,
      required this.onTap});

  final IconData icon;
  final String title;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
                color: color.withOpacity(.11),
                borderRadius: BorderRadius.circular(15)),
            child: Padding(
                padding: const EdgeInsets.all(10),
                child: Icon(icon, color: color, size: 23)),
          ),
          const SizedBox(height: 18),
          Text(title,
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 7),
          Icon(Icons.arrow_outward_rounded, size: 17, color: color),
        ],
      ),
    );
  }
}

class _WideAction extends StatelessWidget {
  const _WideAction(
      {required this.icon,
      required this.title,
      required this.subtitle,
      required this.color,
      required this.onTap});

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      onTap: onTap,
      padding: const EdgeInsets.all(17),
      child: Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
                color: color.withOpacity(.11),
                borderRadius: BorderRadius.circular(16)),
            child: Padding(
                padding: const EdgeInsets.all(11),
                child: Icon(icon, color: color, size: 24)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: Theme.of(context)
                        .textTheme
                        .titleSmall
                        ?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(subtitle,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: const Color(0xFF7A8598))),
              ],
            ),
          ),
          Icon(Icons.arrow_forward_rounded, color: color),
        ],
      ),
    );
  }
}

class _WorkspacePreview extends StatelessWidget {
  const _WorkspacePreview({required this.onOpenModule});

  final void Function(Widget screen) onOpenModule;

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        'Leave',
        'Requests and balances',
        Icons.event_available_outlined,
        const Color(0xFF8E5B9E),
        const LeaveScreen()
      ),
      (
        'Expenses',
        'Claims and approvals',
        Icons.receipt_long_outlined,
        const Color(0xFFB0783C),
        const ExpenseScreen()
      ),
      (
        'Notifications',
        'Updates from your workplace',
        Icons.notifications_none_rounded,
        const Color(0xFF9A5D66),
        const NotificationsScreen()
      ),
      (
        'Profile',
        'Your employee details',
        Icons.person_outline_rounded,
        const Color(0xFF536B9E),
        const ProfileScreen()
      ),
    ];
    return PremiumCard(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: items.map((item) {
          final isLast = item == items.last;
          return Column(
            children: [
              ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                leading: DecoratedBox(
                  decoration: BoxDecoration(
                      color: item.$4.withOpacity(.11),
                      borderRadius: BorderRadius.circular(13)),
                  child: Padding(
                      padding: const EdgeInsets.all(9),
                      child: Icon(item.$3, color: item.$4, size: 21)),
                ),
                title: Text(item.$1,
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text(item.$2),
                trailing: const Icon(Icons.chevron_right_rounded,
                    color: Color(0xFF9AA5B5)),
                onTap: () => onOpenModule(item.$5),
              ),
              if (!isLast) const Divider(height: 1, indent: 72, endIndent: 16),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _FirstWeekInsight extends StatelessWidget {
  const _FirstWeekInsight();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF0FF),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFD8E2FF)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.insights_rounded,
              color: Color(0xFF3159A8), size: 25),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Your insights will appear here',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF233D78))),
                const SizedBox(height: 5),
                Text(
                    'After your first attendance and leave activity, this space can show useful trends without cluttering your day.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: const Color(0xFF526B9E), height: 1.35)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RequestsHub extends StatelessWidget {
  const _RequestsHub({required this.onOpenModule});

  final void Function(Widget screen) onOpenModule;

  @override
  Widget build(BuildContext context) {
    final modules = [
      (
        'Leave requests',
        'Apply, view balance and track status',
        Icons.event_available_outlined,
        const Color(0xFF8E5B9E),
        const LeaveScreen()
      ),
      (
        'Expense claims',
        'Submit a claim and follow approvals',
        Icons.receipt_long_outlined,
        const Color(0xFFB0783C),
        const ExpenseScreen()
      ),
      (
        'Payslips',
        'Review your monthly salary breakdown',
        Icons.payments_outlined,
        const Color(0xFF3B806F),
        const PayslipScreen()
      ),
    ];
    return Scaffold(
      appBar: const PremiumAppBar(
        title: 'Requests & records',
        subtitle: 'Manage your workplace records',
        icon: Icons.layers_rounded,
        showBack: false,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Text('Stay in control',
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(
              'Manage your employee requests and financial records in one calm space.',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: const Color(0xFF7A8598))),
          const SizedBox(height: 22),
          ...modules.asMap().entries.map((entry) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _WideAction(
                  icon: entry.value.$3,
                  title: entry.value.$1,
                  subtitle: entry.value.$2,
                  color: entry.value.$4,
                  onTap: () => onOpenModule(entry.value.$5),
                ),
              )),
        ],
      ),
    );
  }
}
