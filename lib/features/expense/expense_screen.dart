import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/auth_state.dart';
import '../../core/brand.dart';
import '../../core/hrms_api.dart';
import '../../core/models/models.dart';
import '../../core/premium_ui.dart';
import '../../core/theme.dart';
import 'submit_expense_screen.dart';

class ExpenseScreen extends StatefulWidget {
  const ExpenseScreen({super.key});

  @override
  State<ExpenseScreen> createState() => _ExpenseScreenState();
}

class _ExpenseScreenState extends State<ExpenseScreen> {
  List<ExpenseClaim>? _claims;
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
      final claims = await context.read<HrmsApi>().myExpenseClaims(employeeId);
      claims.sort((a, b) => b.expenseDate.compareTo(a.expenseDate));
      if (mounted) setState(() => _claims = claims);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  List<ExpenseClaim> get _visibleClaims {
    final claims = _claims ?? const <ExpenseClaim>[];
    if (_filter == 'All') return claims;
    return claims
        .where((item) => item.status.toLowerCase() == _filter.toLowerCase())
        .toList();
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

  Future<void> _openNewClaim() async {
    final submitted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const SubmitExpenseScreen()),
    );
    if (submitted == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final claims = _claims ?? const <ExpenseClaim>[];
    final pending =
        claims.where((item) => item.status.toLowerCase() == 'pending').length;
    final approved =
        claims.where((item) => item.status.toLowerCase() == 'approved').length;
    final currency = NumberFormat.decimalPattern();
    final dateFmt = DateFormat('dd MMM yyyy');

    return Scaffold(
      appBar: const PremiumAppBar(
        title: 'Expense claims',
        subtitle: 'Track and submit work expenses',
        icon: Icons.receipt_long_rounded,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openNewClaim,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New claim'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 100),
          children: [
            PremiumSectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Claims overview',
                      style: TextStyle(
                          color: PremiumTheme.navy,
                          fontSize: 20,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 5),
                  const Text('Review your submitted workplace expenses.',
                      style: TextStyle(color: Color(0xFF738096))),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                          child: _Metric(
                              label: 'Total', value: '${claims.length}')),
                      Expanded(
                          child: _Metric(label: 'Pending', value: '$pending')),
                      Expanded(
                          child:
                              _Metric(label: 'Approved', value: '$approved')),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _ExpenseFilters(
              selected: _filter,
              onChanged: (value) => setState(() => _filter = value),
            ),
            const SizedBox(height: 14),
            if (_error != null)
              PremiumErrorState(message: _error!, onRetry: _load)
            else if (_claims == null)
              const Padding(
                padding: EdgeInsets.all(28),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_visibleClaims.isEmpty)
              const PremiumEmptyState(
                icon: Icons.receipt_long_rounded,
                title: 'No expense claims',
                message: 'Your submitted claims will appear here.',
              )
            else
              ..._visibleClaims.map(
                (claim) => Padding(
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
                            color: const Color(0xFFFFF0E6),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(Icons.receipt_long_rounded,
                              color: Color(0xFFB86631)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(claim.expenseCategoryName,
                                  style: const TextStyle(
                                      color: PremiumTheme.navy,
                                      fontWeight: FontWeight.w800)),
                              const SizedBox(height: 4),
                              Text(
                                '${dateFmt.format(claim.expenseDate)}${claim.description == null || claim.description!.isEmpty ? '' : ' • ${claim.description}'}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: Color(0xFF6F7B8F), fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(currency.format(claim.amount),
                                style: const TextStyle(
                                    color: PremiumTheme.navy,
                                    fontWeight: FontWeight.w800)),
                            const SizedBox(height: 6),
                            StatusPill(claim.status,
                                color: _statusColor(claim.status)),
                          ],
                        ),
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

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});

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
            style: const TextStyle(color: Color(0xFF7A879A), fontSize: 11)),
      ],
    );
  }
}

class _ExpenseFilters extends StatelessWidget {
  const _ExpenseFilters({required this.selected, required this.onChanged});

  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: ['All', 'Pending', 'Approved']
            .map(
              (item) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(item),
                  selected: item == selected,
                  onSelected: (_) => onChanged(item),
                  selectedColor: PremiumTheme.blue,
                  labelStyle: TextStyle(
                    color: item == selected ? Colors.white : PremiumTheme.navy,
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
