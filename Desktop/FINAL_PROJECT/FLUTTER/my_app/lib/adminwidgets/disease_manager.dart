import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';

class DiseaseManager extends StatefulWidget {
  const DiseaseManager({super.key});

  @override
  State<DiseaseManager> createState() => _DiseaseManagerState();
}

class _DiseaseManagerState extends State<DiseaseManager> {
  final ApiService _api = ApiService();
  final ImagePicker _picker = ImagePicker();
  
  List<Map<String, dynamic>> _diseases = [];
  bool _loading = true;
  bool _submitting = false;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchDiseases();
  }

  Future<void> _fetchDiseases() async {
    if (!mounted) return;
    setState(() => _loading = true);
    
    try {
      final result = await _api.getDiseases(search: _searchController.text.isEmpty ? null : _searchController.text);
      if (mounted && result['success'] == true) {
        setState(() {
          _diseases = List<Map<String, dynamic>>.from(result['diseases'] ?? result['data'] ?? []);
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        _showError('Failed to load diseases');
      }
    }
  }

  Future<void> _deleteDisease(dynamic id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Disease'),
        content: const Text('Are you sure? This will permanently remove the disease entry.'),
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
        final result = await _api.deleteDisease(id is int ? id : int.tryParse(id.toString()) ?? 0);
        if (result['success'] == true) {
          _showSuccess('Disease deleted');
          _fetchDiseases();
        } else {
          _showError(result['message'] ?? 'Delete failed');
        }
      } catch (e) {
        _showError('Connection error: $e');
      }
    }
  }

  Future<void> _showDiseaseForm({Map<String, dynamic>? disease}) async {
    final nameController = TextEditingController(text: disease?['name'] ?? '');
    final descController = TextEditingController(text: disease?['description'] ?? '');
    final signsController = TextEditingController(text: disease?['signs'] ?? '');
    final preventionController = TextEditingController(text: disease?['prevention'] ?? '');
    final treatmentController = TextEditingController(text: disease?['treatment'] ?? '');
    File? _selectedImage;
    final _formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(disease == null ? '🦠 Add Disease' : '✏️ Edit Disease'),
          content: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Image Section
                  if (_selectedImage != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(_selectedImage!, height: 120, width: double.infinity, fit: BoxFit.cover),
                    )
                  else if (disease?['image_url'] != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        _api.getFullImageUrl(disease?['image_url']),
                        height: 120,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, progress) =>
                            progress == null ? child : const CircularProgressIndicator(),
                        errorBuilder: (context, error, stack) =>
                            Container(height: 120, color: Colors.grey[200], child: const Icon(Icons.bug_report)),
                      ),
                    ),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    onPressed: () async {
                      final picked = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
                      if (picked != null) setDialogState(() => _selectedImage = File(picked.path));
                    },
                    icon: const Icon(Icons.image),
                    label: const Text('Upload Disease Image'),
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
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Disease Name *', border: OutlineInputBorder()),
                    validator: (v) => v == null || v.isEmpty ? 'Name is required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: descController,
                    decoration: const InputDecoration(labelText: 'Description', border: OutlineInputBorder(), alignLabelWithHint: true),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: signsController,
                    decoration: const InputDecoration(labelText: 'Signs & Symptoms', border: OutlineInputBorder(), alignLabelWithHint: true),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: preventionController,
                    decoration: const InputDecoration(labelText: 'Prevention Methods', border: OutlineInputBorder(), alignLabelWithHint: true),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: treatmentController,
                    decoration: const InputDecoration(labelText: 'Treatment Options', border: OutlineInputBorder(), alignLabelWithHint: true),
                    maxLines: 3,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: _submitting ? null : () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: _submitting
                  ? null
                  : () async {
                      if (_formKey.currentState!.validate()) {
                        setDialogState(() => _submitting = true);
                        try {
                          final result = disease == null
                              ? await _api.createDisease(
                                  name: nameController.text,
                                  description: descController.text,
                                  signs: signsController.text,
                                  prevention: preventionController.text,
                                  treatment: treatmentController.text,
                                  imageFile: _selectedImage,
                                )
                              : await _api.updateDisease(
                                  diseaseId: disease['id'] ?? disease['_id'],
                                  name: nameController.text,
                                  description: descController.text,
                                  signs: signsController.text,
                                  prevention: preventionController.text,
                                  treatment: treatmentController.text,
                                  imageFile: _selectedImage,
                                );
                          
                          if (result['success'] == true) {
                            Navigator.pop(context);
                            _showSuccess(disease == null ? 'Disease added!' : 'Disease updated!');
                            _fetchDiseases();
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
    
    nameController.dispose();
    descController.dispose();
    signsController.dispose();
    preventionController.dispose();
    treatmentController.dispose();
  }

  Future<void> _exportCSV() async {
    final csv = ['Name,Description,Signs,Prevention,Treatment'] +
        _diseases.map((d) => '"${d['name'] ?? ''}","${d['description'] ?? ''}","${d['signs'] ?? ''}","${d['prevention'] ?? ''}","${d['treatment'] ?? ''}"')
            .toList();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('📄 Export Diseases CSV'),
        content: SingleChildScrollView(
          child: SelectableText(csv.join('\n'), style: const TextStyle(fontFamily: 'monospace', fontSize: 10)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
          ElevatedButton(
            onPressed: () {
              _showSuccess('CSV copied! (Implement file save with path_provider + share_plus)');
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
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search diseases...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                  ),
                  onSubmitted: (_) => _fetchDiseases(),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: () => _showDiseaseForm(),
                icon: const Icon(Icons.add),
                label: const Text('Add'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF366000),
                  foregroundColor: Colors.white,
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: _exportCSV,
                icon: const Icon(Icons.download),
                tooltip: 'Export CSV',
              ),
            ],
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _diseases.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.bug_report, size: 64, color: Colors.grey[400]),
                          const SizedBox(height: 16),
                          Text('No diseases found', style: TextStyle(color: Colors.grey[600])),
                          const SizedBox(height: 8),
                          ElevatedButton.icon(
                            onPressed: () => _showDiseaseForm(),
                            icon: const Icon(Icons.add),
                            label: const Text('Add First Disease'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF366000),
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _fetchDiseases,
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _diseases.length,
                        itemBuilder: (context, index) {
                          final d = _diseases[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(12),
                              leading: d['image_url'] != null
                                  ? ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.network(
                                        _api.getFullImageUrl(d['image_url']),
                                        width: 60,
                                        height: 60,
                                        fit: BoxFit.cover,
                                        errorBuilder: (context, error, stack) =>
                                            Container(width: 60, color: Colors.grey[200], child: const Icon(Icons.bug_report)),
                                      ),
                                    )
                                  : Container(
                                      width: 60,
                                      height: 60,
                                      color: Colors.red[400]!.withOpacity(0.1),
                                      child: const Icon(Icons.bug_report, color: Colors.red),
                                    ),
                              title: Text(d['name'] ?? 'Unknown Disease', style: const TextStyle(fontWeight: FontWeight.w600)),
                              subtitle: Text(d['description'] ?? '', maxLines: 2, overflow: TextOverflow.ellipsis),
                              trailing: PopupMenuButton(
                                itemBuilder: (context) => [
                                  const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit, size: 18), SizedBox(width: 8), Text('Edit')])),
                                  const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete, size: 18, color: Colors.red), SizedBox(width: 8), Text('Delete', style: TextStyle(color: Colors.red))])),
                                ],
                                onSelected: (val) {
                                  if (val == 'edit') _showDiseaseForm(disease: d);
                                  else if (val == 'delete') _deleteDisease(d['id'] ?? d['_id']);
                                },
                              ),
                              onTap: () => _showDiseaseForm(disease: d),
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