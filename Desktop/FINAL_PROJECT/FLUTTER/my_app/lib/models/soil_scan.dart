class SoilScan {
  final int id;
  final String location;
  final String scanDate;
  final double phLevel;
  final double? nitrogen, phosphorus, potassium;
  final String status;
  final String? notes;

  SoilScan({
    required this.id,
    required this.location,
    required this.scanDate,
    required this.phLevel,
    this.nitrogen,
    this.phosphorus,
    this.potassium,
    required this.status,
    this.notes,
  });

  factory SoilScan.fromJson(Map<String, dynamic> json) => SoilScan(
        id: json['id'] ?? 0,
        location: json['location'] ?? '',
        scanDate: json['scan_date'] ?? DateTime.now().toIso8601String(),
        phLevel: (json['ph_level'] as num?)?.toDouble() ?? 7.0,
        nitrogen: json['nitrogen']?.toDouble(),
        phosphorus: json['phosphorus']?.toDouble(),
        potassium: json['potassium']?.toDouble(),
        status: json['status'] ?? 'Pending',
        notes: json['notes'],
      );

  Map<String, dynamic> toJson() => {
        'location': location,
        'ph_level': phLevel,
        'nitrogen': nitrogen,
        'phosphorus': phosphorus,
        'potassium': potassium,
        'status': status,
        'notes': notes,
      };
}