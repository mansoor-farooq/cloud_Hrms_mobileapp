import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/auth_state.dart';
import '../../core/hrms_api.dart';
import '../../core/models/models.dart';
import '../../core/premium_ui.dart';

/// NOTE: receipt photo upload is NOT wired up yet — HRMS.API's
/// POST /expense-claims/{id}/receipts only accepts an already-hosted file's
/// URL (UploadExpenseReceiptRequest(string FileUrl)); there is no binary
/// file-upload endpoint anywhere in the API today. A receipt-photo picker
/// has nowhere to send the image until a real upload endpoint exists
/// server-side, so this form only submits the claim itself (category,
/// amount, date, description).
class SubmitExpenseScreen extends StatefulWidget {
  const SubmitExpenseScreen({super.key});

  @override
  State<SubmitExpenseScreen> createState() => _SubmitExpenseScreenState();
}

class _SubmitExpenseScreenState extends State<SubmitExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _description = TextEditingController();
  DateTime _date = DateTime.now();
  bool _submitting = false;

  List<ExpenseCategory>? _categories;
  String? _categoriesError;
  String? _selectedCategoryId;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    setState(() => _categoriesError = null);
    try {
      // Swagger currently has no GET /expense-categories endpoint. Use the
      // employee's real claim history to discover categories without inventing
      // a local catalog. A dedicated backend catalog is still preferred.
      final employeeId = context.read<AuthState>().requiredEmployeeId;
      final claims = await context.read<HrmsApi>().myExpenseClaims(employeeId);
      final byId = <String, ExpenseCategory>{};
      for (final claim in claims) {
        if (claim.expenseCategoryId.isNotEmpty) {
          byId[claim.expenseCategoryId] = ExpenseCategory(
            id: claim.expenseCategoryId,
            name: claim.expenseCategoryName,
          );
        }
      }
      final categories = byId.values.toList()
        ..sort((a, b) => a.name.compareTo(b.name));
      if (categories.isEmpty) {
        throw ApiException(
          'No expense categories are available from the employee claims API. Backend should expose GET /expense-categories for a complete new-claim form.',
        );
      }
      if (mounted) setState(() => _categories = categories);
    } on ApiException catch (e) {
      if (mounted) setState(() => _categoriesError = e.message);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategoryId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please pick a category.')));
      return;
    }
    setState(() => _submitting = true);
    try {
      final employeeId = context.read<AuthState>().requiredEmployeeId;
      await context.read<HrmsApi>().submitExpenseClaim(
            employeeId: employeeId,
            expenseCategoryId: _selectedCategoryId!,
            amount: double.parse(_amount.text.trim()),
            expenseDate: _date,
            description: _description.text.trim().isEmpty
                ? null
                : _description.text.trim(),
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
        title: 'New expense claim',
        subtitle: 'Submit a work expense',
        icon: Icons.post_add_rounded,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_categoriesError != null) ...[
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
                          _categoriesError!,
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
                    onPressed: _loadCategories,
                    child: const Text('Retry'),
                  ),
                ),
              ] else if (_categories == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else
                DropdownButtonFormField<String>(
                  value: _selectedCategoryId,
                  decoration: const InputDecoration(
                    labelText: 'Expense Category',
                    border: OutlineInputBorder(),
                  ),
                  items: _categories!
                      .map(
                        (c) =>
                            DropdownMenuItem(value: c.id, child: Text(c.name)),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _selectedCategoryId = v),
                  validator: (v) =>
                      v == null ? 'Please select a category' : null,
                ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Amount',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty)
                    return 'Amount is required';
                  if (double.tryParse(v.trim()) == null)
                    return 'Enter a valid number';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: _pickDate,
                child: Text(
                  'Expense date: ${'${_date.toLocal()}'.split(' ').first}',
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _description,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _submitting || _categories == null ? null : _submit,
                child: _submitting
                    ? const CircularProgressIndicator()
                    : const Text('Submit Claim'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
