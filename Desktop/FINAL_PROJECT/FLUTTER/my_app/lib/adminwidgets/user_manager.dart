import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/api_service.dart';

class UserManager extends StatefulWidget {
  const UserManager({super.key});

  @override
  State<UserManager> createState() => _UserManagerState();
}

class _UserManagerState extends State<UserManager> {
  final ApiService _api = ApiService();
  
  List<Map<String, dynamic>> _users = [];
  bool _loading = true;
  bool _submitting = false;
  final _searchController = TextEditingController();
  String? _selectedRole;
  final List<String> _roles = ['All', 'farmer', 'admin', 'superadmin'];
  int _page = 1;
  final int _limit = 20;

  @override
  void initState() {
    super.initState();
    _fetchUsers();
  }

  Future<void> _fetchUsers() async {
    if (!mounted) return;
    setState(() => _loading = true);
    
    try {
      final result = await _api.getAllUsers(
        search: _searchController.text.isEmpty ? null : _searchController.text,
        role: _selectedRole == 'All' ? null : _selectedRole,
        page: _page,
        limit: _limit,
      );
      if (mounted && result['success'] == true) {
        setState(() {
          _users = List<Map<String, dynamic>>.from(result['users'] ?? result['data'] ?? []);
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        _showError('Failed to load users');
      }
    }
  }

  Future<void> _updateUserRole(String userId, String newRole) async {
    // Validate role
    if (!['farmer', 'admin', 'superadmin'].contains(newRole)) {
      _showError('Invalid role: $newRole');
      return;
    }
    
    if (!mounted) return;
    setState(() => _submitting = true);
    
    try {
      final result = await _api.updateUserRole(userId: userId, newRole: newRole);
      if (mounted) {
        if (result['success'] == true) {
          _showSuccess('Role updated to $newRole');
          _fetchUsers();
        } else {
          _showError(result['message'] ?? 'Update failed');
        }
      }
    } catch (e) {
      if (mounted) _showError('Connection error: $e');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _deactivateUser(String userId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Deactivate User'),
        content: const Text('This user will no longer be able to log in. Continue?'),
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange[400], foregroundColor: Colors.white),
            child: const Text('Deactivate'),
          ),
        ],
      ),
    );
    
    if (confirm == true && mounted) {
      try {
        final result = await _api.deactivateUser(userId);
        if (result['success'] == true) {
          _showSuccess('User deactivated');
          _fetchUsers();
        } else {
          _showError(result['message'] ?? 'Action failed');
        }
      } catch (e) {
        _showError('Connection error: $e');
      }
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('❌ $message'), backgroundColor: Colors.red[400]),
    );
  }

  void _showSuccess(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('✅ $message'), backgroundColor: const Color(0xFF366000)),
    );
  }

  Color _roleColor(String? role) {
    switch (role?.toLowerCase()) {
      case 'admin':
      case 'superadmin':
        return Colors.purple;
      case 'farmer':
        return const Color(0xFF366000);
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Filters
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search users...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                  ),
                  onSubmitted: (_) {
                    _page = 1;
                    _fetchUsers();
                  },
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey[300]!),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedRole ?? 'All',
                    items: _roles.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
                    onChanged: (val) {
                      setState(() {
                        _selectedRole = val;
                        _page = 1;
                      });
                      _fetchUsers();
                    },
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () {
                  _page = 1;
                  _fetchUsers();
                },
                tooltip: 'Refresh',
              ),
            ],
          ),
        ),

        // Users List
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _users.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.people, size: 64, color: Colors.grey[400]),
                          const SizedBox(height: 16),
                          Text('No users found', style: TextStyle(color: Colors.grey[600])),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: () async {
                        _page = 1;
                        await _fetchUsers();
                      },
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _users.length,
                        itemBuilder: (context, index) {
                          final user = _users[index];
                          final role = user['role'] ?? user['user_role'] ?? 'farmer';
                          final isActive = user['is_active'] ?? user['active'] ?? true;
                          
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(12),
                              leading: CircleAvatar(
                                backgroundColor: _roleColor(role).withOpacity(0.15),
                                child: Text(
                                  (user['name'] ?? 'U')[0].toUpperCase(),
                                  style: TextStyle(color: _roleColor(role), fontWeight: FontWeight.w600),
                                ),
                              ),
                              title: Text(user['name'] ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.w600)),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 4),
                                  Text(user['email'] ?? '', style: TextStyle(fontSize: 13, color: Colors.grey[600])),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Chip(
                                        label: Text(role, style: const TextStyle(fontSize: 11, color: Colors.white)),
                                        backgroundColor: _roleColor(role),
                                        padding: EdgeInsets.zero,
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      const SizedBox(width: 8),
                                      if (!isActive)
                                        Chip(
                                          label: const Text('Inactive', style: TextStyle(fontSize: 11)),
                                          backgroundColor: Colors.grey[300],
                                          padding: EdgeInsets.zero,
                                          visualDensity: VisualDensity.compact,
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                              // ✅ FIXED PopupMenuButton with explicit types
                              trailing: PopupMenuButton<String>(
                                itemBuilder: (context) => <PopupMenuEntry<String>>[
                                  // Header (non-selectable)
                                  const PopupMenuItem<String>(
                                    enabled: false,
                                    child: Text('Change Role', style: TextStyle(color: Colors.grey, fontSize: 12)),
                                  ),
                                  // Role options
                                  ...['farmer', 'admin', 'superadmin']
                                      .where((r) => r != role)
                                      .map((r) => PopupMenuItem<String>(
                                            value: r,
                                            child: Row(children: [
                                              const Icon(Icons.person, size: 18),
                                              const SizedBox(width: 8),
                                              Text('Make $r'),
                                            ]),
                                          )),
                                  const PopupMenuDivider(),
                                  // Toggle active/inactive
                                  PopupMenuItem<String>(
                                    value: 'toggle_active',
                                    child: Row(
                                      children: [
                                        Icon(
                                          isActive ? Icons.block : Icons.check_circle, 
                                          size: 18, 
                                          color: isActive ? Colors.orange : Colors.green,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          isActive ? 'Deactivate' : 'Activate', 
                                          style: TextStyle(color: isActive ? Colors.orange : Colors.green),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                                onSelected: (String? val) {
                                  if (val == null) return;
                                  final userId = user['id'] ?? user['_id'];
                                  if (userId == null) return;
                                  
                                  if (val == 'toggle_active') {
                                    _deactivateUser(userId);
                                  } else {
                                    _updateUserRole(userId, val);
                                  }
                                },
                              ),
                            ),
                          );
                        },
                      ),
                    ),
        ),

        // Pagination
        if (_users.length == _limit)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton(
                  onPressed: _page <= 1 ? null : () {
                    setState(() => _page--);
                    _fetchUsers();
                  },
                  child: const Text('Previous'),
                ),
                const SizedBox(width: 16),
                Text('Page $_page', style: const TextStyle(fontWeight: FontWeight.w500)),
                const SizedBox(width: 16),
                ElevatedButton(
                  onPressed: () {
                    setState(() => _page++);
                    _fetchUsers();
                  },
                  child: const Text('Next'),
                ),
              ],
            ),
          ),
      ],
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}