// lib/providers/scan_provider.dart
import 'package:flutter/material.dart';
import '../models/soil_scan.dart';
import '../services/api_service.dart';

class ScanProvider with ChangeNotifier {
  List<SoilScan> _scans = [];
  bool _isLoading = false;
  String? _error;
  
  // ✅ Create an instance of ApiService
  final ApiService _api = ApiService();

  // Getters
  List<SoilScan> get scans => _scans;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // Load all scans ✅ Instance call
  Future<void> loadScans() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _scans = await _api.getScans(); // ✅ Instance method call
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Create scan ✅ Instance call
  Future<void> addScan(SoilScan scan) async {
    await _api.createScan(scan);
    await loadScans();
  }

  // Update scan ✅ Instance call
  Future<void> editScan(SoilScan scan) async {
    await _api.updateScan(scan);
    await loadScans();
  }

  // Delete scan ✅ Instance call
  Future<void> removeScan(int id) async {
    await _api.deleteScan(id);
    await loadScans();
  }

  // Helper: Get scan by ID
  SoilScan? getScanById(int id) {
    try {
      return _scans.firstWhere((scan) => scan.id == id);
    } catch (_) {
      return null;
    }
  }

  // Helper: Clear data
  void clear() {
    _scans.clear();
    _isLoading = false;
    _error = null;
    notifyListeners();
  }
}