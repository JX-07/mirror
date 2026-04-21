import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:kakitravel/core/services/auth_service.dart';
import 'package:kakitravel/core/services/supabase_service.dart';

class NewTrip extends StatefulWidget {
  final int? stateId;
  const NewTrip({super.key, this.stateId});

  @override
  State<NewTrip> createState() => _NewTripState();
}

class _NewTripState extends State<NewTrip> {
  bool _isLoading = false;
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _tripNameCtrl = TextEditingController();
  final TextEditingController _dateCtrl = TextEditingController();
  final TextEditingController _stateCtrl = TextEditingController();

  DateTime? _selectedDate;
  int? _selectedStateId;
  List<Map<String, dynamic>> _states = [];

  @override
  void initState() {
    super.initState();
    _fetchStates().then((_) {
      if (widget.stateId != null) {
        final state = _states.firstWhere((s) => s['id'] == widget.stateId, orElse: () => {});
        if (state.isNotEmpty) {
          setState(() {
            _selectedStateId = state['id'];
            _stateCtrl.text = state['state_name'];
          });
        }
      }
    });
  }

  Future<void> _fetchStates() async {
    try {
      final response = await SupabaseService.client
          .from('states')
          .select('id, state_name')
          .order('state_name');
      setState(() {
        _states = List<Map<String, dynamic>>.from(response);
      });
    } catch (e) {
      debugPrint('Error fetching states: $e');
    }
  }

  Future<void> _selectDate() async {
    final DateTime now = DateTime.now();
    final DateTime firstDate = DateTime(now.year, now.month, now.day).add(const Duration(days: 1));
    
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: firstDate,
      firstDate: firstDate,
      lastDate: DateTime(now.year + 5),
    );

    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
        _dateCtrl.text = DateFormat('dd MMMM yyyy').format(picked);
      });
    }
  }

  void _showStatePicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _StateSearchSheet(
        states: _states,
        onSelected: (state) {
          setState(() {
            _selectedStateId = state['id'];
            _stateCtrl.text = state['state_name'];
          });
        },
      ),
    );
  }



  Future<void> _newTrip() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      final userId = AuthService.currentUserId;
      if (userId == null) throw 'User not found';

      await SupabaseService.client.from('trip').insert({
        'title': _tripNameCtrl.text,
        'trip_date': _selectedDate!.toIso8601String(),
        'state': _selectedStateId,
        'user': userId,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Trip created successfully!')),
        );
        context.pushReplacement('/trips');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildLabel(String label, {bool isRequired = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: RichText(
        text: TextSpan(
          text: label,
          style: Theme.of(context).textTheme.bodyLarge,
          children: [
            if (isRequired)
              TextSpan(
                text: ' *',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: TextButton(
          onPressed: () => context.pop(),
          child: const Icon(Icons.chevron_left_rounded, size: 28),
        ),
        title: const Text('Add Trip'),
        actions: [
          TextButton(
            onPressed: _isLoading ? null : _newTrip,
            child: _isLoading
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Done', style: TextStyle(fontWeight: FontWeight.bold)),
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 16,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildLabel('Trip Name', isRequired: true),
                  TextFormField(
                    controller: _tripNameCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Enter trip name',
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter a trip name';
                      }
                      return null;
                    },
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildLabel('Trip Date', isRequired: true),
                  TextFormField(
                    controller: _dateCtrl,
                    readOnly: true,
                    onTap: _selectDate,
                    decoration: const InputDecoration(
                      hintText: 'Select Date',
                      suffixIcon: Icon(Icons.calendar_month_rounded),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'A date must be selected';
                      }
                      return null;
                    },
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildLabel('Visiting State', isRequired: true),
                  TextFormField(
                    controller: _stateCtrl,
                    readOnly: true,
                    onTap: _showStatePicker,
                    decoration: const InputDecoration(
                      hintText: 'Select State',
                      suffixIcon: Icon(Icons.search_rounded),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'A state must be chosen';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ],
          ),
        )
      ),
    );
  }
}

class _StateSearchSheet extends StatefulWidget {
  final List<Map<String, dynamic>> states;
  final Function(Map<String, dynamic>) onSelected;

  const _StateSearchSheet({
    required this.states,
    required this.onSelected,
  });

  @override
  State<_StateSearchSheet> createState() => _StateSearchSheetState();
}

class _StateSearchSheetState extends State<_StateSearchSheet> {
  late List<Map<String, dynamic>> _filteredStates;
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _filteredStates = widget.states;
    _searchCtrl.addListener(_filterStates);
  }

  void _filterStates() {
    setState(() {
      _filteredStates = widget.states
          .where((state) => state['state_name']
              .toString()
              .toLowerCase()
              .contains(_searchCtrl.text.toLowerCase()))
          .toList();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        spacing: 16,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Select State',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          TextField(
            controller: _searchCtrl,
            decoration: const InputDecoration(
              hintText: 'Search states...',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
          Expanded(
            child: _filteredStates.isEmpty
                ? const Center(child: Text('No states found'))
                : ListView.builder(
                    itemCount: _filteredStates.length,
                    itemBuilder: (context, index) {
                      final state = _filteredStates[index];
                      return ListTile(
                        title: Text(state['state_name'].trim()),
                        onTap: () {
                          widget.onSelected(state);
                          Navigator.pop(context);
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
