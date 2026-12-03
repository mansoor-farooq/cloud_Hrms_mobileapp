import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/auth_state.dart';
import '../../core/hrms_api.dart';
import '../../core/models/models.dart';
import '../../core/premium_ui.dart';

class ApplyLeaveScreen extends StatefulWidget {
  const ApplyLeaveScreen({super.key});

  @override
  State<ApplyLeaveScreen> createState() => _ApplyLeaveScreenState();
}

class _ApplyLeaveScreenState extends State<ApplyLeaveScreen> {
  final _formKey = GlobalKey<FormState>();
  final _reason = TextEditingController();
  DateTime? _from;
  DateTime? _to;
  bool _isHalfDay = false;
  bool _submitting = false;

  List<LeaveType>? _leaveTypes;
  String? _leaveTypesError;
  String? _selectedLeaveTypeId;

  LeaveBalance? _balance;
  String? _balanceError;
  List<Holiday>? _holidays;
  String? _calendarError;

  @override
  void initState() {
    super.initState();
    _loadLeaveTypes();
    _loadCalendarContext();
  }

  Future<void> _loadCalendarContext() async {
    try {
      final now = DateTime.now();
      final holidays = await context.read<HrmsApi>().holidays(
            now,
            now.add(const Duration(days: 120)),
          );
      holidays.sort((a, b) => a.date.compareTo(b.date));
      if (mounted) setState(() => _holidays = holidays);
    } on ApiException catch (e) {
      if (mounted) setState(() => _calendarError = e.message);
    }
  }

  Future<void> _loadLeaveTypes() async {
    setState(() => _leaveTypesError = null);
    try {
      final types = await context.read<HrmsApi>().leaveTypes();
      if (mounted) setState(() => _leaveTypes = types);
    } on ApiException catch (e) {
      if (mounted) setState(() => _leaveTypesError = e.message);
    }
  }

  Future<void> _pickDate({required bool isFrom}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null) return;
    setState(() {
      if (isFrom) {
        _from = picked;
      } else {
        _to = picked;
      }
    });
  }

  Future<void> _checkBalance(String? leaveTypeId) async {
    if (leaveTypeId == null) return;
    setState(() {
      _balance = null;
      _balanceError = null;
    });
    try {
      final employeeId = context.read<AuthState>().requiredEmployeeId;
      final balance = await context.read<HrmsApi>().leaveBalance(
            employeeId,
            leaveTypeId,
          );
      if (mounted) setState(() => _balance = balance);
    } on ApiException catch (e) {
      if (mounted) setState(() => _balanceError = e.message);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedLeaveTypeId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please pick a leave type.')),
      );
      return;
    }
    if (_from == null || _to == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please pick both dates.')));
      return;
    }
    setState(() => _submitting = true);
    try {
      final employeeId = context.read<AuthState>().requiredEmployeeId;
      await context.read<HrmsApi>().applyLeave(
            employeeId: employeeId,
            leaveTypeId: _selectedLeaveTypeId!,
            from: _from!,
            to: _to!,
            reason: _reason.text.trim().isEmpty ? null : _reason.text.trim(),
            isHalfDay: _isHalfDay,
          );
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const PremiumAppBar(
        title: 'Apply leave',
        subtitle: 'Submit a new leave request',
        icon: Icons.add_task_rounded,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_leaveTypesError != null) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF4E5),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.info_outline_rounded,
                          color: Color(0xFF9A6417)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _leaveTypesError!,
                          style: const TextStyle(
                              color: Color(0xFF76501A), height: 1.35),
                        ),
                      ),
                    ],
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: _loadLeaveTypes,
                    child: const Text('Retry'),
                  ),
                ),
              ] else if (_leaveTypes == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else
                DropdownButtonFormField<String>(
                  value: _selectedLeaveTypeId,
                  decoration: const InputDecoration(
                    labelText: 'Leave Type',
                    border: OutlineInputBorder(),
                  ),
                  items: _leaveTypes!
                      .map(
                        (t) => DropdownMenuItem(
                          value: t.id,
                          child: Text(t.isPaid ? t.name : '${t.name} (unpaid)'),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    setState(() => _selectedLeaveTypeId = v);
                    _checkBalance(v);
                  },
                  validator: (v) =>
                      v == null ? 'Please select a leave type' : null,
                ),
              if (_holidays != null && _holidays!.isNotEmpty) ...[
                const SizedBox(height: 14),
                PremiumSectionCard(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.event_rounded, color: Color(0xFFC47A24)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Upcoming holidays',
                                style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF18253A))),
                            const SizedBox(height: 6),
                            ..._holidays!.take(3).map(
                                  (holiday) => Padding(
                                    padding: const EdgeInsets.only(bottom: 3),
                                    child: Text(
                                      '${holiday.name} • ${holiday.date.day}/${holiday.date.month}/${holiday.date.year}',
                                      style: const TextStyle(
                                          color: Color(0xFF6F7B8F),
                                          fontSize: 12),
                                    ),
                                  ),
                                ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ] else if (_calendarError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    'Holiday calendar unavailable: $_calendarError',
                    style:
                        const TextStyle(color: Color(0xFF78869A), fontSize: 11),
                  ),
                ),
              if (_balance != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Card(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        'Balance: ${_balance!.balance} days  (Accrued ${_balance!.accrued} − Used ${_balance!.used})',
                      ),
                    ),
                  ),
                ),
              if (_balanceError != null)
                Text(
                  _balanceError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _pickDate(isFrom: true),
                      child: Text(
                        _from == null
                            ? 'From date'
                            : '${_from!.toLocal()}'.split(' ').first,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _pickDate(isFrom: false),
                      child: Text(
                        _to == null
                            ? 'To date'
                            : '${_to!.toLocal()}'.split(' ').first,
                      ),
                    ),
                  ),
                ],
              ),
              SwitchListTile(
                title: const Text('Half day'),
                value: _isHalfDay,
                onChanged: (v) => setState(() => _isHalfDay = v),
              ),
              TextFormField(
                controller: _reason,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Reason (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _submitting || _leaveTypes == null ? null : _submit,
                child: _submitting
                    ? const CircularProgressIndicator()
                    : const Text('Submit'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
