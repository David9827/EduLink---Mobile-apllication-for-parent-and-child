enum ReminderStatus {
  active,
  cancelled,
  done,
  unknown,
}

extension ReminderStatusX on ReminderStatus {
  static ReminderStatus fromApi(String? value) {
    switch (value) {
      case 'ACTIVE':
        return ReminderStatus.active;
      case 'CANCELLED':
        return ReminderStatus.cancelled;
      case 'DONE':
        return ReminderStatus.done;
      default:
        return ReminderStatus.unknown;
    }
  }

  String toApi() {
    switch (this) {
      case ReminderStatus.active:
        return 'ACTIVE';
      case ReminderStatus.cancelled:
        return 'CANCELLED';
      case ReminderStatus.done:
        return 'DONE';
      case ReminderStatus.unknown:
        return 'UNKNOWN';
    }
  }

  String get label {
    switch (this) {
      case ReminderStatus.active:
        return 'ACTIVE';
      case ReminderStatus.cancelled:
        return 'CANCELLED';
      case ReminderStatus.done:
        return 'DONE';
      case ReminderStatus.unknown:
        return 'UNKNOWN';
    }
  }
}

class Reminder {
  const Reminder({
    required this.id,
    required this.userId,
    required this.childId,
    required this.robotId,
    required this.title,
    required this.message,
    required this.scheduleAt,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    required this.cancelledAt,
    required this.doneAt,
  });

  final String id;
  final String userId;
  final String? childId;
  final String? robotId;
  final String title;
  final String? message;
  final DateTime scheduleAt;
  final ReminderStatus status;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? cancelledAt;
  final DateTime? doneAt;

  bool get canCancel => status == ReminderStatus.active;

  factory Reminder.fromJson(Map<String, dynamic> json) {
    return Reminder(
      id: _readString(json, const ['id']),
      userId: _readString(json, const ['userId']),
      childId: _readNullableString(json, const ['childId']),
      robotId: _readNullableString(json, const ['robotId']),
      title: _readString(json, const ['title']),
      message: _readNullableString(json, const ['message']),
      scheduleAt: _parseDateTime(json['scheduleAt']) ?? DateTime.now(),
      status: ReminderStatusX.fromApi(json['status'] as String?),
      createdAt: _parseDateTime(json['createdAt']),
      updatedAt: _parseDateTime(json['updatedAt']),
      cancelledAt: _parseDateTime(json['cancelledAt']),
      doneAt: _parseDateTime(json['doneAt']),
    );
  }
}

class ReminderExecuteData {
  const ReminderExecuteData({
    required this.reminderId,
    required this.robotId,
    required this.childId,
    required this.title,
    required this.message,
    required this.scheduleAt,
  });

  final String reminderId;
  final String? robotId;
  final String? childId;
  final String title;
  final String? message;
  final DateTime scheduleAt;

  factory ReminderExecuteData.fromJson(Map<String, dynamic> json) {
    return ReminderExecuteData(
      reminderId: _readString(json, const ['reminderId']),
      robotId: _readNullableString(json, const ['robotId']),
      childId: _readNullableString(json, const ['childId']),
      title: _readString(json, const ['title']),
      message: _readNullableString(json, const ['message']),
      scheduleAt: _parseDateTime(json['scheduleAt']) ?? DateTime.now(),
    );
  }
}

class ReminderPage {
  const ReminderPage({
    required this.items,
    required this.page,
    required this.size,
    required this.totalElements,
    required this.totalPages,
    required this.hasNext,
  });

  final List<Reminder> items;
  final int page;
  final int size;
  final int totalElements;
  final int totalPages;
  final bool hasNext;

  factory ReminderPage.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final items = rawItems is List
        ? rawItems.whereType<Map<String, dynamic>>().map(Reminder.fromJson).toList()
        : const <Reminder>[];

    return ReminderPage(
      items: items,
      page: (json['page'] as num?)?.toInt() ?? 0,
      size: (json['size'] as num?)?.toInt() ?? 20,
      totalElements: (json['totalElements'] as num?)?.toInt() ?? items.length,
      totalPages: (json['totalPages'] as num?)?.toInt() ?? 1,
      hasNext: json['hasNext'] == true,
    );
  }
}

String _readString(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key];
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }
  }
  return '';
}

String? _readNullableString(Map<String, dynamic> json, List<String> keys) {
  final value = _readString(json, keys);
  if (value.isEmpty) {
    return null;
  }
  return value;
}

DateTime? _parseDateTime(dynamic raw) {
  if (raw is! String || raw.trim().isEmpty) {
    return null;
  }
  return DateTime.tryParse(raw.trim());
}
