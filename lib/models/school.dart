import 'package:cloud_firestore/cloud_firestore.dart';

enum SchoolStatus {
  active,
  archived,
}

class School {
  final String id;
  final String name;
  final String code;
  final String createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;
  final SchoolSettings settings;
  final SchoolStatus status;
  final String? domain;
  final String? city;

  School({
    required this.id,
    required this.name,
    required this.code,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
    SchoolSettings? settings,
    SchoolStatus? status,
    this.domain,
    this.city,
  })  : settings = settings ?? SchoolSettings(),
        status = status ?? SchoolStatus.active;

  // Convert from Firestore document
  factory School.fromMap(Map<String, dynamic> map, String id) {
    return School(
      id: id,
      name: map['name'] as String,
      code: map['code'] as String,
      createdBy: map['createdBy'] as String,
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      updatedAt: (map['updatedAt'] as Timestamp).toDate(),
      settings: map['settings'] != null
          ? SchoolSettings.fromMap(map['settings'] as Map<String, dynamic>)
          : null,
      status: _parseStatus(map['status'] as String?),
      domain: map['domain'] as String?,
      city: map['city'] as String?,
    );
  }

  static SchoolStatus _parseStatus(String? status) {
    if (status == null) return SchoolStatus.active;
    switch (status) {
      case 'active':
        return SchoolStatus.active;
      case 'archived':
        return SchoolStatus.archived;
      default:
        return SchoolStatus.active;
    }
  }

  // Convert to Firestore document
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'code': code,
      'createdBy': createdBy,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'settings': settings.toMap(),
      'status': status.name,
      if (domain != null) 'domain': domain,
      if (city != null) 'city': city,
    };
  }

  School copyWith({
    String? id,
    String? name,
    String? code,
    String? createdBy,
    DateTime? createdAt,
    DateTime? updatedAt,
    SchoolSettings? settings,
    SchoolStatus? status,
    String? domain,
    String? city,
  }) {
    return School(
      id: id ?? this.id,
      name: name ?? this.name,
      code: code ?? this.code,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      settings: settings ?? this.settings,
      status: status ?? this.status,
      domain: domain ?? this.domain,
      city: city ?? this.city,
    );
  }
}

class SchoolSettings {
  final bool allowPublicJoin;
  final bool requireApproval;

  SchoolSettings({
    this.allowPublicJoin = true,
    this.requireApproval = false,
  });

  factory SchoolSettings.fromMap(Map<String, dynamic> map) {
    return SchoolSettings(
      allowPublicJoin: map['allowPublicJoin'] as bool? ?? true,
      requireApproval: map['requireApproval'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'allowPublicJoin': allowPublicJoin,
      'requireApproval': requireApproval,
    };
  }
}

