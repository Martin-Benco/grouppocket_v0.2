import 'package:cloud_firestore/cloud_firestore.dart';
import 'fee_config.dart';

enum PocketStatus {
  active,
  archived,
  completed,
}

class PocketData {
  final String id;
  final String schoolId;
  final String title;
  final String? description;
  final double? targetAmount;
  final String currency;
  final PocketStatus status;
  final String createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;
  final PocketSettings settings;
  final FeeConfig? feeConfig;

  PocketData({
    required this.id,
    required this.schoolId,
    required this.title,
    this.description,
    this.targetAmount,
    this.currency = 'EUR',
    PocketStatus? status,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
    PocketSettings? settings,
    this.feeConfig,
  })  : status = status ?? PocketStatus.active,
        settings = settings ?? PocketSettings();

  // Convert from Firestore document
  factory PocketData.fromMap(Map<String, dynamic> map, String id) {
    return PocketData(
      id: id,
      schoolId: map['schoolId'] as String,
      title: map['title'] as String,
      description: map['description'] as String?,
      targetAmount: (map['targetAmount'] as num?)?.toDouble(),
      currency: map['currency'] as String? ?? 'EUR',
      status: _parseStatus(map['status'] as String?),
      createdBy: map['createdBy'] as String,
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      updatedAt: (map['updatedAt'] as Timestamp).toDate(),
      settings: map['settings'] != null
          ? PocketSettings.fromMap(map['settings'] as Map<String, dynamic>)
          : null,
      feeConfig: map['feeConfig'] != null
          ? FeeConfig.fromMap(map['feeConfig'] as Map<String, dynamic>)
          : null,
    );
  }

  // Convert to Firestore document
  Map<String, dynamic> toMap() {
    return {
      'schoolId': schoolId,
      'title': title,
      'description': description,
      'targetAmount': targetAmount,
      'currency': currency,
      'status': status.name,
      'createdBy': createdBy,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'settings': settings.toMap(),
      'feeConfig': feeConfig?.toMap(),
    };
  }

  static PocketStatus _parseStatus(String? status) {
    switch (status) {
      case 'active':
        return PocketStatus.active;
      case 'archived':
        return PocketStatus.archived;
      case 'completed':
        return PocketStatus.completed;
      default:
        return PocketStatus.active;
    }
  }

  PocketData copyWith({
    String? id,
    String? schoolId,
    String? title,
    String? description,
    double? targetAmount,
    String? currency,
    PocketStatus? status,
    String? createdBy,
    DateTime? createdAt,
    DateTime? updatedAt,
    PocketSettings? settings,
    FeeConfig? feeConfig,
  }) {
    return PocketData(
      id: id ?? this.id,
      schoolId: schoolId ?? this.schoolId,
      title: title ?? this.title,
      description: description ?? this.description,
      targetAmount: targetAmount ?? this.targetAmount,
      currency: currency ?? this.currency,
      status: status ?? this.status,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      settings: settings ?? this.settings,
      feeConfig: feeConfig ?? this.feeConfig,
    );
  }
}

class PocketSettings {
  final bool allowContributions;
  final bool allowObligations;
  final bool autoGeneratePayMe;

  PocketSettings({
    this.allowContributions = true,
    this.allowObligations = true,
    this.autoGeneratePayMe = true,
  });

  factory PocketSettings.fromMap(Map<String, dynamic> map) {
    return PocketSettings(
      allowContributions: map['allowContributions'] as bool? ?? true,
      allowObligations: map['allowObligations'] as bool? ?? true,
      autoGeneratePayMe: map['autoGeneratePayMe'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'allowContributions': allowContributions,
      'allowObligations': allowObligations,
      'autoGeneratePayMe': autoGeneratePayMe,
    };
  }
}

