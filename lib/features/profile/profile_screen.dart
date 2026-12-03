import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/auth_state.dart';
import '../../core/brand.dart';
import '../../core/hrms_api.dart';
import '../../core/models/models.dart';
import '../../core/premium_ui.dart';
import '../../core/theme.dart';
import '../auth/login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  EmployeeProfile? _profile;
  EmployeeReporting? _reporting;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final employeeId = context.read<AuthState>().requiredEmployeeId;
      final profile = await context.read<HrmsApi>().getMyProfile(employeeId);
      if (mounted) setState(() => _profile = profile);
      try {
        final reporting =
            await context.read<HrmsApi>().employeeReporting(employeeId);
        if (mounted) setState(() => _reporting = reporting);
      } catch (_) {
        // Reporting is supplemental; keep the profile usable if unavailable.
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  Future<void> _signOut() async {
    await context.read<AuthState>().logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    return Scaffold(
      appBar: const PremiumAppBar(
        title: 'My profile',
        subtitle: 'Your employee details',
        icon: Icons.person_rounded,
        showBack: false,
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _error != null
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  const SizedBox(height: 70),
                  PremiumErrorState(message: _error!, onRetry: _load),
                ],
              )
            : profile == null
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
                    children: [
                      PremiumSectionCard(
                        child: Column(
                          children: [
                            CircleAvatar(
                              radius: 42,
                              backgroundColor: const Color(0xFFE7EEFF),
                              backgroundImage: profile.photoUrl != null &&
                                      profile.photoUrl!.isNotEmpty
                                  ? NetworkImage(profile.photoUrl!)
                                  : null,
                              child: profile.photoUrl == null ||
                                      profile.photoUrl!.isEmpty
                                  ? const Icon(Icons.person_rounded,
                                      size: 42, color: PremiumTheme.blue)
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            Text(profile.fullName,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    color: PremiumTheme.navy,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800)),
                            const SizedBox(height: 4),
                            Text(profile.employeeCode,
                                style: const TextStyle(
                                    color: Color(0xFF738096), fontSize: 13)),
                            if (profile.status != null) ...[
                              const SizedBox(height: 10),
                              StatusPill(profile.status!,
                                  color: const Color(0xFF16845A)),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      _ContactCard(profile: profile),
                      if (_reporting != null) ...[
                        const SizedBox(height: 14),
                        _ReportingCard(reporting: _reporting!),
                      ],
                      const SizedBox(height: 14),
                      PremiumSectionCard(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            const ListTile(
                              leading: Icon(Icons.verified_user_outlined,
                                  color: Color(0xFF16845A)),
                              title: Text('Secure session'),
                              subtitle: Text('JWT session is stored securely'),
                            ),
                            const Divider(height: 1, indent: 72),
                            ListTile(
                              leading: const Icon(Icons.logout_rounded,
                                  color: Color(0xFFC44747)),
                              title: const Text('Sign out'),
                              subtitle: const Text('End this mobile session'),
                              onTap: _signOut,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}

class _ContactCard extends StatelessWidget {
  const _ContactCard({required this.profile});

  final EmployeeProfile profile;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    if (profile.workEmail != null && profile.workEmail!.isNotEmpty) {
      rows.add(const _ContactRow(
          icon: Icons.email_outlined, title: 'Work email', value: null));
      rows[rows.length - 1] = _ContactRow(
          icon: Icons.email_outlined,
          title: 'Work email',
          value: profile.workEmail!);
    }
    if (profile.personalEmail != null && profile.personalEmail!.isNotEmpty) {
      rows.add(_ContactRow(
          icon: Icons.alternate_email_rounded,
          title: 'Personal email',
          value: profile.personalEmail!));
    }
    if (profile.phone != null && profile.phone!.isNotEmpty) {
      rows.add(_ContactRow(
          icon: Icons.phone_outlined, title: 'Phone', value: profile.phone!));
    }
    return PremiumSectionCard(
      padding: EdgeInsets.zero,
      child: rows.isEmpty
          ? const ListTile(
              leading: Icon(Icons.contact_page_outlined),
              title: Text('Contact details'),
              subtitle: Text('No contact details available.'),
            )
          : Column(
              children: [
                const ListTile(
                  leading: Icon(Icons.contact_page_outlined,
                      color: PremiumTheme.blue),
                  title: Text('Contact details'),
                ),
                const Divider(height: 1, indent: 72),
                ...rows
                    .expand(
                        (row) => [row, const Divider(height: 1, indent: 72)])
                    .toList()
                  ..removeLast(),
              ],
            ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow(
      {required this.icon, required this.title, required this.value});

  final IconData icon;
  final String title;
  final String? value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: PremiumTheme.blue),
      title: Text(title),
      subtitle: Text(value ?? 'Not available'),
    );
  }
}

class _ReportingCard extends StatelessWidget {
  const _ReportingCard({required this.reporting});

  final EmployeeReporting reporting;

  @override
  Widget build(BuildContext context) {
    final groups = <String, List<EmployeeSummary>>{
      'Administrative managers': reporting.administrativeManagers,
      'Functional managers': reporting.functionalManagers,
      'HR managers': reporting.hrManagers,
      'Department heads': reporting.departmentHeads,
      'Branch heads': reporting.branchHeads,
    };
    final visible = groups.entries.where((entry) => entry.value.isNotEmpty);
    return PremiumSectionCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          const ListTile(
            leading:
                Icon(Icons.account_tree_outlined, color: PremiumTheme.blue),
            title: Text('Reporting lines'),
            subtitle: Text('Loaded from the employee reporting API'),
          ),
          const Divider(height: 1, indent: 72),
          ...visible.map(
            (entry) => ListTile(
              dense: true,
              title: Text(entry.key,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(
                  entry.value.map((manager) => manager.fullName).join(', ')),
            ),
          ),
        ],
      ),
    );
  }
}
