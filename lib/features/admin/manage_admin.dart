import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kakitravel/core/services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ManageAdmin extends StatefulWidget {
  const ManageAdmin({super.key});

  @override
  State<ManageAdmin> createState() => _ManageAdminState();
}

class _ManageAdminState extends State<ManageAdmin> {
  final _formKey = GlobalKey<FormState>();
  final SupabaseClient _client = SupabaseService.client;
  
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();

  List<Map<String, dynamic>> _admins = [];
  List<Map<String, dynamic>> _filteredAdmins = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchAdmins();
  }

  Future<void> _fetchAdmins() async {
    setState(() => _isLoading = true);
    try {
      final response = await _client
          .from('user')
          .select()
          .eq('is_admin', true)
          .order('username');
      setState(() {
        _admins = List<Map<String, dynamic>>.from(response);
        _filteredAdmins = _admins;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error fetching admins: $e')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _filterAdmins(String query) {
    setState(() {
      _filteredAdmins = _admins
          .where((admin) =>
              admin['username'].toString().toLowerCase().contains(query.toLowerCase()) ||
              admin['email'].toString().toLowerCase().contains(query.toLowerCase()))
          .toList();
    });
  }

  Future<void> _upsertAdmin({int? id}) async {
    if (!_formKey.currentState!.validate()) return;

    final data = {
      'username': _usernameController.text.trim(),
      'email': _emailController.text.trim(),
      'password': _passwordController.text.trim(),
      'is_admin': true,
    };

    try {
      if (id == null) {
        await _client.from('user').insert(data);
      } else {
        await _client.from('user').update(data).eq('id', id);
      }
      if (mounted) Navigator.pop(context);
      _fetchAdmins();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving admin: $e')),
        );
      }
    }
  }

  Future<void> _deleteAdmin(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Delete'),
        content: const Text('Are you sure you want to remove this admin?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _client.from('user').delete().eq('id', id);
        _fetchAdmins();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error deleting admin: $e')),
          );
        }
      }
    }
  }

  void _showAdminDialog({Map<String, dynamic>? admin}) {
    if (admin != null) {
      _usernameController.text = admin['username'] ?? '';
      _emailController.text = admin['email'] ?? '';
      _passwordController.text = admin['password'] ?? '';
    } else {
      _usernameController.clear();
      _emailController.clear();
      _passwordController.clear();
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(admin == null ? 'Add New Admin' : 'Edit Admin'),
        content: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 15,
              children: [
                _buildTextField('Username', _usernameController),
                _buildTextField('Email', _emailController),
                _buildTextField('Password', _passwordController, isPassword: true),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => _upsertAdmin(id: admin?['id']),
            child: Text(admin == null ? 'Add' : 'Save'),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, {bool isPassword = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 5,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        TextFormField(
          controller: controller,
          obscureText: isPassword,
          decoration: InputDecoration(
            hintText: 'Enter $label',
            filled: true,
            fillColor: Colors.grey[200],
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
          ),
          validator: (val) => val == null || val.isEmpty ? 'Required' : null,
        ),
      ],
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
        title: const Text('Manage Admins'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
            child: TextField(
              controller: _searchController,
              onChanged: _filterAdmins,
              decoration: InputDecoration(
                hintText: 'Search by username or email...',
                prefixIcon: const Icon(Icons.search),
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredAdmins.isEmpty
                    ? const Center(child: Text('No admin accounts found.'))
                    : ListView.separated(
                        padding: const EdgeInsets.only(right: 16, left: 16, top: 8, bottom: 68),
                        itemCount: _filteredAdmins.length,
                        separatorBuilder: (context, index) => const Divider(),
                        itemBuilder: (context, index) {
                          final admin = _filteredAdmins[index];
                          return Padding(
                            padding: const EdgeInsets.all(4),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                                radius: 24,
                                child: Text(admin['username'][0].toUpperCase()),
                              ),
                              title: Text(
                                admin['username'],
                                style: Theme.of(context).textTheme.headlineLarge,
                              ),
                              subtitle: Text(
                                admin['email'],
                                style: Theme.of(context).textTheme.bodyLarge,
                              ),
                              trailing: PopupMenuButton<String>(
                                // The vertical dots icon
                                icon: const Icon(Icons.more_vert_rounded),
                                style: IconButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  shadowColor: Colors.transparent,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  shape: null,
                                  padding: EdgeInsets.zero,
                                ),
                                onSelected: (value) {
                                  // Handle the selection
                                  if (value == 'edit') {
                                    _showAdminDialog(admin: admin);
                                  } else if (value == 'delete') {
                                    _deleteAdmin(admin['id']);
                                  }
                                },
                                itemBuilder: (BuildContext context) => [
                                  const PopupMenuItem<String>(
                                    value: 'edit',
                                    child: Row(
                                      spacing: 12,
                                      children: [
                                        Icon(
                                          Icons.edit_rounded,
                                          size: 20
                                        ),
                                        Text('Edit'),
                                      ],
                                    ),
                                  ),
                                  PopupMenuItem<String>(
                                    value: 'delete',
                                    child: Row(
                                      spacing: 12,
                                      children: [
                                        Icon(
                                          Icons.delete_rounded,
                                          color: Theme.of(context).colorScheme.error,
                                          size: 20
                                        ),
                                        Text('Delete', style: TextStyle(color: Theme.of(context).colorScheme.error)),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAdminDialog(),
        child: Icon(Icons.add_rounded, size: 26),
      ),
    );
  }
}
