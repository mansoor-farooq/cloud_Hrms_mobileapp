import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/auth_state.dart';
import '../../core/brand.dart';
import '../../core/hrms_api.dart';
import '../../core/models/models.dart';
import '../../core/premium_ui.dart';
import '../../core/theme.dart';

class PayslipScreen extends StatefulWidget {
  const PayslipScreen({super.key});

  @override
  State<PayslipScreen> createState() => _PayslipScreenState();
}

class _PayslipScreenState extends State<PayslipScreen> {
  List<Payslip>? _payslips;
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
      final payslips = await context.read<HrmsApi>().myPayslips(employeeId);
      if (mounted) setState(() => _payslips = payslips);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final payslips = _payslips ?? const <Payslip>[];
    final currency = NumberFormat.decimalPattern();

    return Scaffold(
      appBar: const PremiumAppBar(
        title: 'Payroll center',
        subtitle: 'Your payslips and salary breakdowns',
        icon: Icons.account_balance_wallet_rounded,
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
          children: [
            PremiumSectionCard(
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE7EEFF),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(Icons.payments_rounded,
                        color: PremiumTheme.blue),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Salary records',
                            style: TextStyle(
                                color: PremiumTheme.navy,
                                fontSize: 19,
                                fontWeight: FontWeight.w800)),
                        const SizedBox(height: 4),
                        Text(
                          '${payslips.length} payroll record${payslips.length == 1 ? '' : 's'} available',
                          style: const TextStyle(color: Color(0xFF738096)),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.verified_user_outlined,
                      color: Color(0xFF16845A)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (_error != null)
              PremiumErrorState(message: _error!, onRetry: _load)
            else if (_payslips == null)
              const Padding(
                padding: EdgeInsets.all(28),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (payslips.isEmpty)
              const PremiumEmptyState(
                icon: Icons.account_balance_wallet_outlined,
                title: 'No payslips yet',
                message: 'Your salary records will appear here when available.',
              )
            else
              ...payslips.map(
                (payslip) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: PremiumSectionCard(
                    padding: EdgeInsets.zero,
                    child: ExpansionTile(
                      tilePadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 5),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      leading: const Icon(Icons.receipt_long_rounded,
                          color: PremiumTheme.blue),
                      title: Text('Net pay: ${currency.format(payslip.netPay)}',
                          style: const TextStyle(
                              color: PremiumTheme.navy,
                              fontWeight: FontWeight.w800)),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: StatusPill(payslip.status,
                            color: const Color(0xFF16845A)),
                      ),
                      children: [
                        _PayrollRow(
                            label: 'Gross pay',
                            value: currency.format(payslip.grossPay)),
                        _PayrollRow(
                            label: 'Total deductions',
                            value: currency.format(payslip.totalDeductions)),
                        const Divider(height: 20),
                        _PayrollRow(
                          label: 'Net pay',
                          value: currency.format(payslip.netPay),
                          emphasized: true,
                        ),
                        if (payslip.pdfUrl == null) ...[
                          const SizedBox(height: 12),
                          const Text(
                            'PDF download is not available for this record yet.',
                            style: TextStyle(
                                color: Color(0xFF78869A), fontSize: 12),
                          ),
                        ],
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

class _PayrollRow extends StatelessWidget {
  const _PayrollRow(
      {required this.label, required this.value, this.emphasized = false});

  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
        color: PremiumTheme.navy,
        fontWeight: emphasized ? FontWeight.w800 : FontWeight.w500);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Text(label, style: style), Text(value, style: style)],
      ),
    );
  }
}
