import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';

class TipsManager extends StatefulWidget {
  const TipsManager({super.key});

  @override
  State<TipsManager> createState() => _TipsManagerState();
}

class _TipsManagerState extends State<TipsManager> {
  final ApiService _api = ApiService();
  final ImagePicker _picker = ImagePicker();
  
  List<Map<String, dynamic>> _tips = [];
  bool _loading = true;
  bool _submitting = false;
  final _searchController = TextEditingController();
  String? _selectedCategory;
  final List<String> _categories = ['All', 'Planting', 'Harvesting', 'Pests', 'Soil', 'Weather'];

  @override
  void initState() {
    super.initState();
    _fetchTips();
  }

  Future<void> _fetchTips() async {
    if (!mounted) return;
    setState(() => _loading = true);
    
    try {
      final result = await _api.getAllTips(category: _selectedCategory == 'All' ? null : _selectedCategory);
      if (mounted && result['success'] == true) {
        setState(() {
          _tips = List<Map<String, dynamic>>.from(result['tips'] ?? result['data'] ?? []);
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        _showError('Failed to load tips');
      }
    }
  }

  Future<void> _deleteTip(dynamic id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Tip'),
        content: const Text('Are you sure you want to delete this tip? This action cannot be undone.'),
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red[400], foregroundColor: Colors.white),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    
    if (confirm == true && mounted) {
      try {
        final result = await _api.deleteTip(id is int ? id : int.tryParse(id.toString()) ?? 0);
        if (result['success'] == true) {
          _showSuccess('Tip deleted successfully');
          _fetchTips();
        } else {
          _showError(result['message'] ?? 'Delete failed');
        }
      } catch (e) {
        _showError('Connection error: $e');
      }
    }
  }

  Future<void> _showTipForm({Map<String, dynamic>? tip}) async {
    final titleController = TextEditingController(text: tip?['title'] ?? '');
    final contentController = TextEditingController(text: tip?['content'] ?? '');
    final categoryController = TextEditingController(text: tip?['category'] ?? 'General');
    File? _selectedImage;
    String? _imageUrl;
    final _formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(tip == null ? '✨ Add New Tip' : '✏️ Edit Tip'),
          content: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Image Preview
                  if (_selectedImage != null || (tip?['image_url'] != null && _imageUrl == null))
                    Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(
                            _selectedImage!,
                            height: 120,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                    )
                  else if (tip?['image_url'] != null)
                    Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            _api.getFullImageUrl(tip?['image_url']),
                            height: 120,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            loadingBuilder: (context, child, progress) =>
                                progress == null ? child : const CircularProgressIndicator(),
                            errorBuilder: (context, error, stack) =>
                                Container(height: 120, color: Colors.grey[200], child: const Icon(Icons.image_not_supported)),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ),
                  
                  // Image Upload Button
                  ElevatedButton.icon(
                    onPressed: () async {
                      final picked = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
                      if (picked != null) {
                        setDialogState(() => _selectedImage = File(picked.path));
                      }
                    },
                    icon: const Icon(Icons.image),
                    label: const Text('Upload Image'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF366000),
                      foregroundColor: Colors.white,
                    ),
                  ),
                  if (_selectedImage != null)
                    TextButton(
                      onPressed: () => setDialogState(() => _selectedImage = null),
                      child: const Text('Remove Image', style: TextStyle(color: Colors.red)),
                    ),
                  const SizedBox(height: 16),
                  
                  // Form Fields
                  TextFormField(
                    controller: titleController,
                    decoration: const InputDecoration(labelText: 'Title *', border: OutlineInputBorder()),
                    validator: (v) => v == null || v.isEmpty ? 'Title is required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: categoryController,
                    decoration: const InputDecoration(labelText: 'Category *', border: OutlineInputBorder()),
                    validator: (v) => v == null || v.isEmpty ? 'Category is required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: contentController,
                    decoration: const InputDecoration(labelText: 'Content *', border: OutlineInputBorder(), alignLabelWithHint: true),
                    validator: (v) => v == null || v.isEmpty ? 'Content is required' : null,
                    maxLines: 5,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: _submitting ? null : () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: _submitting
                  ? null
                  : () async {
                      if (_formKey.currentState!.validate()) {
                        setDialogState(() => _submitting = true);
                        
                        try {
                          final result = tip == null
                              ? await _api.createTip(
                                  title: titleController.text,
                                  content: contentController.text,
                                  category: categoryController.text,
                                  imageFile: _selectedImage,
                                )
                              : await _api.updateTip(
                                  tipId: tip['id'] ?? tip['_id'],
                                  title: titleController.text,
                                  content: contentController.text,
                                  category: categoryController.text,
                                  imageFile: _selectedImage,
                                );
                          
                          if (result['success'] == true) {
                            Navigator.pop(context);
                            _showSuccess(tip == null ? 'Tip created!' : 'Tip updated!');
                            _fetchTips();
                          } else {
                            _showError(result['message'] ?? 'Save failed');
                          }
                        } catch (e) {
                          _showError('Connection error: $e');
                        } finally {
                          if (mounted) setDialogState(() => _submitting = false);
                        }
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF366000),
                foregroundColor: Colors.white,
              ),
              child: _submitting
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Save'),
            ),
          ],
        ),
      ),
    );
    
    // Cleanup
    titleController.dispose();
    contentController.dispose();
    categoryController.dispose();
  }

  Future<void> _exportCSV() async {
    // Simple CSV export - you can enhance with csv package
    final csv = ['Title,Category,Created At'] +
        _tips.map((t) => '"${t['title'] ?? ''}","${t['category'] ?? ''}","${t['created_at'] ?? ''}"').toList();
    
    // For now, just show the CSV content - in production, use path_provider + share_plus
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('📄 Export CSV'),
        content: SingleChildScrollView(
          child: SelectableText(csv.join('\n'), style: const TextStyle(fontFamily: 'monospace', fontSize: 11)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
          ElevatedButton(
            onPressed: () {
              // Implement file save with path_provider + share_plus
              _showSuccess('CSV copied! (Implement file save in production)');
              Navigator.pop(context);
            },
            child: const Text('Copy'),
          ),
        ],
      ),
    );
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

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Header with Search + Actions
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'Search tips...',
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                      ),
                      onChanged: (val) {
                        // Implement client-side filtering or add search param to API
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Category Filter
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey[300]!),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedCategory ?? 'All',
                        items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                        onChanged: (val) {
                          setState(() => _selectedCategory = val);
                          _fetchTips();
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Add Button
                  ElevatedButton.icon(
                    onPressed: () => _showTipForm(),
                    icon: const Icon(Icons.add),
                    label: const Text('Add'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF366000),
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Export Button
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: _exportCSV,
                  icon: const Icon(Icons.download, size: 18),
                  label: const Text('Export CSV'),
                  style: TextButton.styleFrom(foregroundColor: const Color(0xFF366000)),
                ),
              ),
            ],
          ),
        ),

        // Tips List
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _tips.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.lightbulb_outline, size: 64, color: Colors.grey[400]),
                          const SizedBox(height: 16),
                          Text('No tips found', style: TextStyle(color: Colors.grey[600])),
                          const SizedBox(height: 8),
                          ElevatedButton.icon(
                            onPressed: () => _showTipForm(),
                            icon: const Icon(Icons.add),
                            label: const Text('Add First Tip'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF366000),
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _fetchTips,
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _tips.length,
                        itemBuilder: (context, index) {
                          final tip = _tips[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(12),
                              leading: tip['image_url'] != null
                                  ? ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.network(
                                        _api.getFullImageUrl(tip['image_url']),
                                        width: 60,
                                        height: 60,
                                        fit: BoxFit.cover,
                                        errorBuilder: (context, error, stack) =>
                                            Container(width: 60, color: Colors.grey[200], child: const Icon(Icons.image)),
                                      ),
                                    )
                                  : Container(
                                      width: 60,
                                      height: 60,
                                      color: const Color(0xFF366000).withOpacity(0.1),
                                      child: const Icon(Icons.lightbulb, color: Color(0xFF366000)),
                                    ),
                              title: Text(tip['title'] ?? 'Untitled', style: const TextStyle(fontWeight: FontWeight.w600)),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 4),
                                  Chip(
                                    label: Text(tip['category'] ?? 'General', style: const TextStyle(fontSize: 11)),
                                    padding: EdgeInsets.zero,
                                    visualDensity: VisualDensity.compact,
                                    backgroundColor: const Color(0xFF366000).withOpacity(0.1),
                                    labelStyle: const TextStyle(color: Color(0xFF366000)),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    tip['content'] ?? '',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(color: Colors.grey[600], fontSize: 13),
                                  ),
                                ],
                              ),
                              trailing: PopupMenuButton(
                                itemBuilder: (context) => [
                                  const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit, size: 18), SizedBox(width: 8), Text('Edit')])),
                                  const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete, size: 18, color: Colors.red), SizedBox(width: 8), Text('Delete', style: TextStyle(color: Colors.red))])),
                                ],
                                onSelected: (val) {
                                  if (val == 'edit') {
                                    _showTipForm(tip: tip);
                                  } else if (val == 'delete') {
                                    _deleteTip(tip['id'] ?? tip['_id']);
                                  }
                                },
                              ),
                              onTap: () => _showTipForm(tip: tip),
                            ),
                          );
                        },
                      ),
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