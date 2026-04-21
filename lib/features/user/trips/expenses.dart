import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kakitravel/core/services/supabase_service.dart';
import 'package:kakitravel/core/services/auth_service.dart';
import 'package:kakitravel/features/user/trips/itinerary_widgets.dart';
import 'package:kakitravel/core/services/trip_service.dart';

class AddExpenseScreen extends StatefulWidget {
  final int tripId;
  final List<Map<String, dynamic>> members;
  final Map<String, dynamic>? expenseData;

  const AddExpenseScreen({
    super.key,
    required this.tripId,
    required this.members,
    this.expenseData,
  });

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  bool _isLoading = false;

  String _selectedCategory = 'Accommodation';
  final List<String> _categories = [
    'Accommodation',
    'Transports',
    'Food',
    'Phone Bill',
    'Entertainment',
  ];

  late List<Map<String, dynamic>> _splitMembers;

  @override
  void initState() {
    super.initState();

    final isEditing = widget.expenseData != null;

    if (isEditing) {
      _nameController.text = widget.expenseData!['name'] ?? '';
      _amountController.text = (widget.expenseData!['amount'] ?? 0).toStringAsFixed(2);
      _selectedCategory = widget.expenseData!['paid_for'] ?? 'Accommodation';
      _notesController.text = widget.expenseData!['notes'] ?? '';
    }

    // Initialize split members with all trip members
    _splitMembers = widget.members.asMap().entries.map((entry) {
      final index = entry.key;
      final m = entry.value;
      final user = m['user'];
      final memberId = m['id'];

      bool isSelected = false;
      double amountPay = 0.0;

      if (isEditing) {
        final List existingSplits = widget.expenseData!['expense_member'] ?? [];
        final split = existingSplits.firstWhere((s) => s['trip_member'] == memberId, orElse: () => null);
        if (split != null) {
          isSelected = true;
          amountPay = (split['amount_pay'] ?? 0).toDouble();
        }
      } else {
        isSelected = (index == 0);
      }

      return {
        'memberId': memberId,
        'userId': user?['id'],
        'username': user?['username'] ?? 'Unknown',
        'profile_pic': user?['profile_pic'],
        'is_selected': isSelected,
        'controller': TextEditingController(text: amountPay.toStringAsFixed(2)),
      };
    }).toList();

    _amountController.addListener(_onAmountChanged);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    _notesController.dispose();
    for (var m in _splitMembers) {
      m['controller'].dispose();
    }
    super.dispose();
  }

  void _onAmountChanged() {
    final totalAmount = double.tryParse(_amountController.text) ?? 0.0;
    _recalculateSplits(totalAmount);
  }

  void _recalculateSplits(double totalAmount) {
    final selectedCount = _splitMembers.where((m) => m['is_selected'] == true).length;
    if (selectedCount == 0) {
      for (var member in _splitMembers) {
        member['controller'].text = '0.00';
      }
      return;
    }

    final splitAmount = totalAmount / selectedCount;
    for (var member in _splitMembers) {
      if (member['is_selected'] == true) {
        member['controller'].text = splitAmount.toStringAsFixed(2);
      } else {
        member['controller'].text = '0.00';
      }
    }
  }

  Future<void> _saveExpense() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    final bool isEditing = widget.expenseData != null;

    try {
      int? expenseId;
      int? detailId;

      if (isEditing) {
        detailId = widget.expenseData!['id'];
        expenseId = widget.expenseData!['expense'];

        await SupabaseService.client.from('expense_detail').update({
          'name': _nameController.text.trim(),
          'amount': double.parse(_amountController.text),
          'paid_for': _selectedCategory,
          'notes': _notesController.text.trim(),
        }).eq('id', detailId!);

        // Delete existing split members to re-insert
        await SupabaseService.client.from('expense_member').delete().eq('expense_detail', detailId);
      } else {
        // Trace expenseId based on tripId
        final expenseResponse = await SupabaseService.client
            .from('expense')
            .select('id')
            .eq('trip', widget.tripId)
            .maybeSingle();

        if (expenseResponse == null) {
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Expense record not found for this trip.')));
          return;
        }

        expenseId = expenseResponse['id'];

        // Find the trip_member id for the current user
        final myMember = widget.members.firstWhere(
          (m) => m['user']?['id'].toString() == AuthService.currentUserId,
          orElse: () => throw Exception('Current user is not a member of this trip'),
        );
        final int myMemberId = myMember['id'];

        // Insert into expense_detail
        final detailResponse = await SupabaseService.client.from('expense_detail').insert({
          'expense': expenseId,
          'name': _nameController.text.trim(),
          'amount': double.parse(_amountController.text),
          'paid_for': _selectedCategory,
          'notes': _notesController.text.trim(),
          'paid_by': myMemberId,
        }).select('id').single();

        detailId = detailResponse['id'];
      }

      // Batch insert into expense_member (for both new and edit)
      final List<Map<String, dynamic>> memberSplits = _splitMembers
          .where((m) => m['is_selected'] == true)
          .map((m) => {
                'expense_detail': detailId,
                'trip_member': m['memberId'],
                'amount_pay': double.parse(m['controller'].text),
              })
          .toList();

      if (memberSplits.isNotEmpty) {
        await SupabaseService.client.from('expense_member').insert(memberSplits);
      }

      // Update the total in expense table
      if (expenseId != null) {
        await TripService.refreshExpenseTotal(expenseId);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(isEditing ? 'Expense updated successfully!' : 'Expense added successfully!')));
        context.pop();
      }
    } catch (e) {
      debugPrint('Error saving expense: $e');
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to save expense: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _onMemberAmountChanged(Map<String, dynamic> member, String value) {
    if (!member['is_selected']) {
      setState(() => member['is_selected'] = true);
    }

    double typedAmount = double.tryParse(value) ?? 0.0;
    final totalAmount = double.tryParse(_amountController.text) ?? 0.0;

    // Do not allow user to pay more than the total amount
    if (typedAmount > totalAmount) {
      typedAmount = totalAmount;
      member['controller'].text = typedAmount.toStringAsFixed(2);
      member['controller'].selection = TextSelection.fromPosition(
        TextPosition(offset: member['controller'].text.length),
      );
    }

    final otherSelectedMembers = _splitMembers.where((m) => m['is_selected'] == true && m != member).toList();

    if (otherSelectedMembers.isNotEmpty) {
      final remainder = totalAmount - typedAmount;
      final splitAmount = remainder / otherSelectedMembers.length;

      for (var other in otherSelectedMembers) {
        other['controller'].text = splitAmount < 0 ? '0.00' : splitAmount.toStringAsFixed(2);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: TextButton(
          onPressed: () => context.pop(),
          child: const Icon(Icons.chevron_left_rounded, size: 28),
        ),
        title: Text(widget.expenseData != null ? 'Edit Expenses' : 'Add Expenses'),
        actions: [
          TextButton(
            onPressed: _isLoading ? null : _saveExpense,
            child: _isLoading
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Done', style: TextStyle(fontWeight: FontWeight.bold)),
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 24,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  _buildLabel('Name', required: true),
                  _buildTextField(
                    controller: _nameController,
                    hintText: 'e.g Maple Abode',
                    validator: (val) => val == null || val.isEmpty ? 'Required' : null,
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  _buildLabel('Amount', required: true),
                  _buildTextField(
                    controller: _amountController,
                    hintText: '000.00',
                    prefixText: 'RM ',
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    validator: (val) {
                      if (val == null || val.isEmpty) return 'Required';
                      if (double.tryParse(val) == null) return 'Invalid number';
                      return null;
                    },
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  _buildLabel('Paid For', required: true),
                  _buildDropdown(),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  _buildLabel('Split With', required: true),
                  Column(
                    spacing: 12,
                    children: _splitMembers.map((member) => _buildMemberRow(member)).toList(),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  _buildLabel('Notes'),
                  _buildTextField(
                    controller: _notesController,
                    hintText: 'notes...',
                    maxLines: 3,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text, {bool required = false}) {
    return RichText(
      text: TextSpan(
        text: text,
        style: Theme.of(context).textTheme.titleMedium,
        children: [
          if (required)
            TextSpan(
              text: ' *',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    String? prefixText,
    TextInputType? keyboardType,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      validator: validator,
      decoration: InputDecoration(
        hintText: hintText,
        prefixText: prefixText,
        prefixStyle: Theme.of(context).textTheme.labelLarge,
      ),
    );
  }

  Widget _buildDropdown() {
    return ButtonTheme(
      alignedDropdown: true,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButtonFormField<String>(
            initialValue: _selectedCategory,
            isExpanded: true,
            decoration: InputDecoration(
              prefixIconConstraints: const BoxConstraints(minWidth: 56),
              prefixIcon: Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Icon(getCategoryIcon(_selectedCategory)),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
            icon: const Padding(
              padding: EdgeInsets.only(right: 12),
              child: Icon(Icons.arrow_drop_down),
            ),
            items: _categories.map((String category) {
              return DropdownMenuItem<String>(
                value: category,
                child: Text(
                  category, style: Theme.of(context).textTheme.labelLarge,
                ),
              );
            }).toList(),
            onChanged: (String? newValue) {
              if (newValue != null) {
                setState(() {
                  _selectedCategory = newValue;
                });
              }
            },
          ),
        ),
      ),
    );
  }

  Widget _buildMemberRow(Map<String, dynamic> member) {
    return Row(
      spacing: 12,
      children: [
        Checkbox(
          value: member['is_selected'],
          activeColor:  Theme.of(context).colorScheme.primary,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          onChanged: (val) {
            setState(() {
              member['is_selected'] = val;
              _recalculateSplits(double.tryParse(_amountController.text) ?? 0.0);
            });
          },
        ),
        CircleAvatar(
          radius: 18,
          backgroundImage: member['profile_pic'] != null
              ? NetworkImage(member['profile_pic'])
              : const AssetImage('assets/images/default_profile.png'),
        ),
        Expanded(
          child: Text(
            member['username'],
            style: Theme.of(context).textTheme.headlineLarge,
          ),
        ),
        Container(
          width: 100,
          decoration: BoxDecoration(
            color: Colors.grey.withAlpha(50),
            borderRadius: BorderRadius.circular(12),
          ),
          child: TextField(
            controller: member['controller'],
            textAlign: TextAlign.right,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (value) => _onMemberAmountChanged(member, value),
            style: Theme.of(context).textTheme.bodyLarge,
            decoration: InputDecoration(
              prefixText: 'RM',
              prefixStyle: Theme.of(context).textTheme.bodyLarge,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              isDense: true,
            ),
          ),
        ),
      ],
    );
  }
}
