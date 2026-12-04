import 'package:cloud_firestore/cloud_firestore.dart';

enum PropertyStatus { pending, approved, rejected }

class Property {
  const Property({
    required this.houseId,
    required this.latitude,
    required this.longitude,
    required this.village,
    required this.section,
    required this.propertyClass,
    this.houseType,
    this.propertyType,
    required this.occupancyType,
    required this.ownerPresent,
    required this.ownerName,
    this.status = PropertyStatus.pending,
    this.createdBy,
    this.createdAt,
    this.rejectReason,
    this.pendingWrite = false,
  });

  final String houseId;
  final double latitude;
  final double longitude;
  final String village;
  final String section;
  final String propertyClass;
  final String? houseType;
  final String? propertyType;
  final String occupancyType;
  final bool ownerPresent;
  final String ownerName;
  final PropertyStatus status;
  final String? createdBy;
  final DateTime? createdAt;
  final String? rejectReason;
  final bool pendingWrite;

  Map<String, dynamic> toCreateMap(String uid) => {
    'houseId': houseId,
    'gps': GeoPoint(latitude, longitude),
    'village': village,
    'section': section,
    'propertyClass': propertyClass,
    if (houseType != null) 'houseType': houseType,
    if (propertyType != null) 'propertyType': propertyType,
    'occupancyType': occupancyType,
    'ownerPresent': ownerPresent,
    'ownerName': ownerName,
    'status': 'pending',
    'createdBy': uid,
    'createdAt': FieldValue.serverTimestamp(),
  };

  factory Property.fromMap(
    String id,
    Map<String, dynamic> m, {
    bool pendingWrite = false,
  }) {
    final gps = m['gps'] as GeoPoint?;
    return Property(
      houseId: id,
      latitude: gps?.latitude ?? 0,
      longitude: gps?.longitude ?? 0,
      village: (m['village'] as String?) ?? '',
      section: (m['section'] as String?) ?? '',
      propertyClass: (m['propertyClass'] as String?) ?? '',
      houseType: m['houseType'] as String?,
      propertyType: m['propertyType'] as String?,
      occupancyType: (m['occupancyType'] as String?) ?? '',
      ownerPresent: (m['ownerPresent'] as bool?) ?? false,
      ownerName: (m['ownerName'] as String?) ?? '',
      status: PropertyStatus.values.firstWhere(
        (s) => s.name == m['status'],
        orElse: () => PropertyStatus.pending,
      ),
      createdBy: m['createdBy'] as String?,
      createdAt: (m['createdAt'] as Timestamp?)?.toDate(),
      rejectReason: m['rejectReason'] as String?,
      pendingWrite: pendingWrite,
    );
  }
}
