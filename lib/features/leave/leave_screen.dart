import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/auth_state.dart';
import '../../core/brand.dart';
import '../../core/hrms_api.dart';
import '../../core/models/models.dart';
import '../../core/premium_ui.dart';
import '../../core/theme.dart';
import 'apply_leave_screen.dart';

class LeaveScreen extends StatefulWidget {
  const LeaveScreen({super.key});

  @override
  State<LeaveScreen> createState() => _LeaveScreenState();
}

class _LeaveScreenState extends State<LeaveScreen> {
  List<LeaveApplication>? _applications;
  String? _error;
  String _filter = 'All';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final employeeId = context.read<AuthState>().requiredEmployeeId;
      final apps =
          await context.read<HrmsApi>().myLeaveApplications(employeeId);
      apps.sort((a, b) => b.fromDate.compareTo(a.fromDate));
      if (mounted) setState(() => _applications = apps);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return const Color(0xFF16845A);
      case 'rejected':
      case 'cancelled':
        return const Color(0xFFC44747);
      default:
        return const Color(0xFFC47A24);
    }
  }

  List<LeaveApplication> get _visibleApplications {
    final apps = _applications ?? const <LeaveApplication>[];
    if (_filter == 'All') return apps;
    return apps
        .where((item) => item.status.toLowerCase() == _filter.toLowerCase())
        .toList();
  }

  Future<void> _openApply() async {
    final applied = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const ApplyLeaveScreen()),
    );
    if (applied == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final apps = _applications ?? const <LeaveApplication>[];
    final approved =
        apps.where((item) => item.status.toLowerCase() == 'approved').length;
    final pending =
        apps.where((item) => item.status.toLowerCase() == 'pending').length;
    final dateFmt = DateFormat('dd MMM yyyy');

    return Scaffold(
      appBar: const PremiumAppBar(
        title: 'Leave',
        subtitle: 'Requests and balances',
        icon: Icons.event_note_rounded,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openApply,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Apply leave'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 100),
          children: [
            PremiumSectionCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Leave overview',
                      style: TextStyle(
                          color: PremiumTheme.navy,
                          fontSize: 20,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 5),
                  const Text('A clear view of your workplace requests.',
                      style: TextStyle(color: Color(0xFF738096))),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                          child: _SummaryValue(
                              label: 'Total requests',
                              value: '${apps.length}')),
                      Expanded(
                          child: _SummaryValue(
                              label: 'Pending', value: '$pending')),
                      Expanded(
                          child: _SummaryValue(
                              label: 'Approved', value: '$approved')),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _FilterChips(
              selected: _filter,
              options: const ['All', 'Pending', 'Approved'],
              onChanged: (value) => setState(() => _filter = value),
            ),
            const SizedBox(height: 14),
            if (_error != null)
              PremiumErrorState(message: _error!, onRetry: _load)
            else if (_applications == null)
              const Padding(
                padding: EdgeInsets.all(28),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_visibleApplications.isEmpty)
              const PremiumEmptyState(
                icon: Icons.event_available_rounded,
                title: 'No leave requests',
                message: 'Your leave applications will appear here.',
              )
            else
              ..._visibleApplications.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: PremiumSectionCard(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE7EEFF),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(Icons.event_available_rounded,
                              color: PremiumTheme.blue),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${dateFmt.format(item.fromDate)} – ${dateFmt.format(item.toDate)}',
                                style: const TextStyle(
                                    color: PremiumTheme.navy,
                                    fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${item.days} day${item.days == 1 ? '' : 's'}${item.reason == null || item.reason!.isEmpty ? '' : ' • ${item.reason}'}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: Color(0xFF6F7B8F), fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        StatusPill(item.status,
                            color: _statusColor(item.status)),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SummaryValue extends StatelessWidget {
  const _SummaryValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value,
            style: const TextStyle(
                color: PremiumTheme.navy,
                fontSize: 22,
                fontWeight: FontWeight.w800)),
        const SizedBox(height: 3),
        Text(label,
            maxLines: 2,
            style: const TextStyle(color: Color(0xFF7A879A), fontSize: 11)),
      ],
    );
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({
    required this.selected,
    required this.options,
    required this.onChanged,
  });

  final String selected;
  final List<String> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: options
            .map(
              (option) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(option),
                  selected: selected == option,
                  onSelected: (_) => onChanged(option),
                  selectedColor: PremiumTheme.blue,
                  labelStyle: TextStyle(
                    color:
                        selected == option ? Colors.white : PremiumTheme.navy,
                    fontWeight: FontWeight.w700,
                  ),
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFFDDE5F1)),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}
