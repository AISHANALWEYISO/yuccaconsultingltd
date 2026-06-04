import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/soil_scan.dart';
import '../providers/scan_provider.dart';

class ScanFormScreen extends StatefulWidget {
  final SoilScan? scan;
  const ScanFormScreen({super.key, this.scan});

  @override
  State<ScanFormScreen> createState() => _ScanFormScreenState();
}

class _ScanFormScreenState extends State<ScanFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _loc, _ph, _n, _p, _k, _status, _notes;
  bool _isEdit = false;

  @override
  void initState() {
    super.initState();
    _isEdit = widget.scan != null;
    _loc = TextEditingController(text: widget.scan?.location ?? '');
    _ph = TextEditingController(text: widget.scan?.phLevel.toString() ?? '');
    _n = TextEditingController(text: widget.scan?.nitrogen?.toString() ?? '');
    _p = TextEditingController(text: widget.scan?.phosphorus?.toString() ?? '');
    _k = TextEditingController(text: widget.scan?.potassium?.toString() ?? '');
    _status = TextEditingController(text: widget.scan?.status ?? 'Pending');
    _notes = TextEditingController(text: widget.scan?.notes ?? '');
  }

  @override
  void dispose() {
    [_loc, _ph, _n, _p, _k, _status, _notes].forEach((c) => c.dispose());
    super.dispose();
  }

  void _submit() async {
    if (_formKey.currentState!.validate()) {
      final scan = SoilScan(
        id: widget.scan?.id ?? 0,
        location: _loc.text.trim(),
        scanDate: DateTime.now().toIso8601String(),
        phLevel: double.parse(_ph.text),
        nitrogen: _n.text.isEmpty ? null : double.parse(_n.text),
        phosphorus: _p.text.isEmpty ? null : double.parse(_p.text),
        potassium: _k.text.isEmpty ? null : double.parse(_k.text),
        status: _status.text.trim(),
        notes: _notes.text.trim(),
      );

      final provider = context.read<ScanProvider>();

      // Show loading dialog
      showDialog(context: context, barrierDismissible: false, builder: (_) => const Center(child: CircularProgressIndicator()));

      try {
        if (_isEdit) {
          await provider.editScan(scan);
        } else {
          await provider.addScan(scan);
        }
        Navigator.pop(context); // Close loading
        Navigator.pop(context); // Close form
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isEdit ? '✅ Scan updated successfully!' : '✅ Scan added successfully!'),
            backgroundColor: const Color(0xFF52B788),
          ),
        );
      } catch (e) {
        Navigator.pop(context); // Close loading
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('❌ Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit Soil Scan' : 'Add New Soil Scan'),
        backgroundColor: const Color(0xFF2D6A4F),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildField('Location / Plot Name', _loc, required: true),
              const SizedBox(height: 16),
              _buildField('pH Level', _ph, required: true, isNumber: true),
              const SizedBox(height: 16),
              _buildField('Nitrogen (ppm)', _n, isNumber: true),
              const SizedBox(height: 16),
              _buildField('Phosphorus (ppm)', _p, isNumber: true),
              const SizedBox(height: 16),
              _buildField('Potassium (ppm)', _k, isNumber: true),
              const SizedBox(height: 16),
              _buildField('Status', _status),
              const SizedBox(height: 16),
              _buildField('Notes / Observations', _notes, maxLines: 3),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF52B788),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(_isEdit ? 'Update Scan' : 'Save Soil Scan', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField(String label, TextEditingController controller, {bool required = false, bool isNumber = false, int maxLines = 1}) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: isNumber ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
        fillColor: Colors.grey[50],
      ),
      validator: (v) {
        if (required && (v == null || v.trim().isEmpty)) return 'This field is required';
        if (isNumber && v != null && v.isNotEmpty && double.tryParse(v) == null) return 'Enter a valid number';
        return null;
      },
    );
  }
}