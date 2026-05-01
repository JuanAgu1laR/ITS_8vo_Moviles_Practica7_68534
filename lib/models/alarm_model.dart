import 'dart:convert';

class AlarmModel {
  final int id;
  final DateTime time;
  final String cancelCommand;
  final String snoozeCommand;
  final bool isActive;
  final List<int> activeDays; // 1 = Monday, 7 = Sunday

  final int snoozeDuration; // in minutes

  AlarmModel({
    required this.id,
    required this.time,
    this.cancelCommand = 'apagar',
    this.snoozeCommand = 'posponer',
    this.isActive = true,
    this.activeDays = const [],
    this.snoozeDuration = 5,
  });

  AlarmModel copyWith({
    int? id,
    DateTime? time,
    String? cancelCommand,
    String? snoozeCommand,
    bool? isActive,
    List<int>? activeDays,
    int? snoozeDuration,
  }) {
    return AlarmModel(
      id: id ?? this.id,
      time: time ?? this.time,
      cancelCommand: cancelCommand ?? this.cancelCommand,
      snoozeCommand: snoozeCommand ?? this.snoozeCommand,
      isActive: isActive ?? this.isActive,
      activeDays: activeDays ?? this.activeDays,
      snoozeDuration: snoozeDuration ?? this.snoozeDuration,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'time': time.toIso8601String(),
      'cancelCommand': cancelCommand,
      'snoozeCommand': snoozeCommand,
      'isActive': isActive,
      'activeDays': activeDays,
      'snoozeDuration': snoozeDuration,
    };
  }

  factory AlarmModel.fromMap(Map<String, dynamic> map) {
    return AlarmModel(
      id: map['id']?.toInt() ?? 0,
      time: DateTime.parse(map['time']),
      cancelCommand: map['cancelCommand'] ?? 'apagar',
      snoozeCommand: map['snoozeCommand'] ?? 'posponer',
      isActive: map['isActive'] ?? false,
      activeDays: List<int>.from(map['activeDays'] ?? []),
      snoozeDuration: map['snoozeDuration']?.toInt() ?? 5,
    );
  }

  String toJson() => json.encode(toMap());

  factory AlarmModel.fromJson(String source) => AlarmModel.fromMap(json.decode(source));
}
