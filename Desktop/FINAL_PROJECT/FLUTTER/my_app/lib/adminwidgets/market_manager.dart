import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';

class MarketManager extends StatefulWidget {
  const MarketManager({super.key});

  @override
  State<MarketManager> createState() => _MarketManagerState();
}

class _MarketManagerState extends State<MarketManager> {
  final ApiService _api = ApiService();
  final ImagePicker _picker = ImagePicker();
  
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  bool _submitting = false;
  String? _selectedCategory;
  final List<String> _categories = ['All', 'Seeds', 'Fertilizers', 'Tools', 'Produce', 'Equipment'];

  @override
  void initState() {
    super.initState();
    _fetchItems();
  }

  Future<void> _fetchItems() async {
    if (!mounted) return;
    setState(() => _loading = true);
    
    try {
      final result = await _api.getMarketItems(category: _selectedCategory == 'All' ? null : _selectedCategory);
      if (mounted && result['success'] == true) {
        setState(() {
          _items = List<Map<String, dynamic>>.from(result['items'] ?? result['data'] ?? []);
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        _showError('Failed to load market items');
      }
    }
  }

  Future<void> _deleteItem(dynamic id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Item'),
        content: const Text('Remove this item from the marketplace?'),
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
        final result = await _api.deleteMarketItem(id is int ? id : int.tryParse(id.toString()) ?? 0);
        if (result['success'] == true) {
          _showSuccess('Item removed');
          _fetchItems();
        } else {
          _showError(result['message'] ?? 'Delete failed');
        }
      } catch (e) {
        _showError('Connection error: $e');
      }
    }
  }

  Future<void> _showItemForm({Map<String, dynamic>? item}) async {
    final nameController = TextEditingController(text: item?['name'] ?? '');
    final descController = TextEditingController(text: item?['description'] ?? '');
    final priceController = TextEditingController(text: item?['price']?.toString() ?? '');
    final categoryController = TextEditingController(text: item?['category'] ?? 'Produce');
    final unitController = TextEditingController(text: item?['unit'] ?? 'kg');
    final qtyController = TextEditingController(text: item?['quantity_available']?.toString() ?? '0');
    final sellerNameController = TextEditingController(text: item?['seller_name'] ?? '');
    final sellerPhoneController = TextEditingController(text: item?['seller_phone'] ?? '');
    final sellerLocationController = TextEditingController(text: item?['seller_location'] ?? '');
    
    File? _selectedImage;
    final _formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(item == null ? '🛒 Add Market Item' : '✏️ Edit Item'),
          content: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Image
                  if (_selectedImage != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(_selectedImage!, height: 120, width: double.infinity, fit: BoxFit.cover),
                    )
                  else if (item?['image_url'] != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        _api.getFullImageUrl(item?['image_url']),
                        height: 120,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, progress) =>
                            progress == null ? child : const CircularProgressIndicator(),
                        errorBuilder: (context, error, stack) =>
                            Container(height: 120, color: Colors.grey[200], child: const Icon(Icons.shopping_bag)),
                      ),
                    ),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    onPressed: () async {
                      final picked = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
                      if (picked != null) setDialogState(() => _selectedImage = File(picked.path));
                    },
                    icon: const Icon(Icons.image),
                    label: const Text('Upload Product Image'),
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
                  
                  // Form
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Item Name *', border: OutlineInputBorder()),
                    validator: (v) => v == null || v.isEmpty ? 'Name required' : null,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: priceController,
                          decoration: const InputDecoration(labelText: 'Price *', border: OutlineInputBorder(), prefixText: 'UGX '),
                          keyboardType: TextInputType.number,
                          validator: (v) => v == null || v.isEmpty ? 'Price required' : null,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: unitController,
                          decoration: const InputDecoration(labelText: 'Unit', border: OutlineInputBorder(), hintText: 'kg, piece, etc.'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: categoryController,
                    decoration: const InputDecoration(labelText: 'Category *', border: OutlineInputBorder()),
                    validator: (v) => v == null || v.isEmpty ? 'Category required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: qtyController,
                    decoration: const InputDecoration(labelText: 'Quantity Available', border: OutlineInputBorder()),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: descController,
                    decoration: const InputDecoration(labelText: 'Description', border: OutlineInputBorder(), alignLabelWithHint: true),
                    maxLines: 3,
                  ),
                  const Divider(height: 24),
                  const Text('Seller Information', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: sellerNameController,
                    decoration: const InputDecoration(labelText: 'Seller Name', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: sellerPhoneController,
                    decoration: const InputDecoration(labelText: 'Seller Phone', border: OutlineInputBorder()),
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: sellerLocationController,
                    decoration: const InputDecoration(labelText: 'Location', border: OutlineInputBorder()),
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
                          final price = double.tryParse(priceController.text) ?? 0;
                          final qty = int.tryParse(qtyController.text) ?? 0;
                          
                          final result = item == null
                              ? await _api.createMarketItem(
                                  name: nameController.text,
                                  category: categoryController.text,
                                  price: price,
                                  unit: unitController.text,
                                  quantityAvailable: qty,
                                  description: descController.text,
                                  sellerName: sellerNameController.text,
                                  sellerPhone: sellerPhoneController.text,
                                  sellerLocation: sellerLocationController.text,
                                  imageFile: _selectedImage,
                                )
                              : await _api.updateMarketItem(
                                  itemId: item['id'] ?? item['_id'],
                                  name: nameController.text,
                                  category: categoryController.text,
                                  price: price,
                                  unit: unitController.text,
                                  quantityAvailable: qty,
                                  description: descController.text,
                                  sellerName: sellerNameController.text,
                                  sellerPhone: sellerPhoneController.text,
                                  sellerLocation: sellerLocationController.text,
                                  imageFile: _selectedImage,
                                );
                          
                          if (result['success'] == true) {
                            Navigator.pop(context);
                            _showSuccess(item == null ? 'Item listed!' : 'Item updated!');
                            _fetchItems();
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
    [nameController, descController, priceController, categoryController, unitController, qtyController, sellerNameController, sellerPhoneController, sellerLocationController]
        .forEach((c) => c.dispose());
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
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey[300]!),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedCategory ?? 'All',
                      isExpanded: true,
                      items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                      onChanged: (val) {
                        setState(() => _selectedCategory = val);
                        _fetchItems();
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: () => _showItemForm(),
                icon: const Icon(Icons.add),
                label: const Text('Add Item'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF366000),
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _items.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.shopping_bag, size: 64, color: Colors.grey[400]),
                          const SizedBox(height: 16),
                          Text('No market items', style: TextStyle(color: Colors.grey[600])),
                          const SizedBox(height: 8),
                          ElevatedButton.icon(
                            onPressed: () => _showItemForm(),
                            icon: const Icon(Icons.add),
                            label: const Text('List First Item'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF366000),
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _fetchItems,
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _items.length,
                        itemBuilder: (context, index) {
                          final it = _items[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(12),
                              leading: it['image_url'] != null
                                  ? ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.network(
                                        _api.getFullImageUrl(it['image_url']),
                                        width: 60,
                                        height: 60,
                                        fit: BoxFit.cover,
                                        errorBuilder: (context, error, stack) =>
                                            Container(width: 60, color: Colors.grey[200], child: const Icon(Icons.shopping_bag)),
                                      ),
                                    )
                                  : Container(
                                      width: 60,
                                      height: 60,
                                      color: const Color(0xFF3498DB).withOpacity(0.1),
                                      child: const Icon(Icons.shopping_bag, color: Color(0xFF3498DB)),
                                    ),
                              title: Text(it['name'] ?? 'Untitled', style: const TextStyle(fontWeight: FontWeight.w600)),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 4),
                                  Text('UGX ${it['price']?.toStringAsFixed(0) ?? '0'} / ${it['unit'] ?? 'unit'}',
                                      style: const TextStyle(fontWeight: FontWeight.w500, color: Color(0xFF366000))),
                                  if (it['seller_location'] != null)
                                    Text('📍 ${it['seller_location']}', style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                                ],
                              ),
                              trailing: PopupMenuButton(
                                itemBuilder: (context) => [
                                  const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit, size: 18), SizedBox(width: 8), Text('Edit')])),
                                  const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete, size: 18, color: Colors.red), SizedBox(width: 8), Text('Delete', style: TextStyle(color: Colors.red))])),
                                ],
                                onSelected: (val) {
                                  if (val == 'edit') _showItemForm(item: it);
                                  else if (val == 'delete') _deleteItem(it['id'] ?? it['_id']);
                                },
                              ),
                              onTap: () => _showItemForm(item: it),
                            ),
                          );
                        },
                      ),
                    ),
        ),
      ],
    );
  }
}