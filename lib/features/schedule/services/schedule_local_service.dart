 import 'dart:convert';

import 'package:intl/intl.dart';

import '../../../core/services/storage_service.dart';
import '../models/course_session.dart';

class ScheduleLocalService {
  ScheduleLocalService({StorageService? storageService})
    : _storageService = storageService ?? StorageService();

  static const String _notesKey = 'schedule_notes_v1';
  final StorageService _storageService;

  Future<List<CourseSession>> loadSessionsForDate(DateTime day) async {
    final normalized = DateTime(day.year, day.month, day.day);
    final weekday = normalized.weekday;

    if (weekday == DateTime.saturday || weekday == DateTime.sunday) {
      return _buildSessions(normalized, _weekendTemplates);
    }

    return _buildSessions(normalized, _weekdayTemplates);
  }

  Future<Map<String, String>> loadNotes() async {
    final raw = await _storageService.readString(_notesKey);
    if (raw == null || raw.isEmpty) {
      return <String, String>{};
    }

    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      return <String, String>{};
    }

    return decoded.map((key, value) => MapEntry(key, value?.toString() ?? ''));
  }

  Future<void> saveNote(String sessionId, String note) async {
    final notes = await loadNotes();
    if (note.trim().isEmpty) {
      notes.remove(sessionId);
    } else {
      notes[sessionId] = note.trim();
    }
    await _storageService.writeString(_notesKey, jsonEncode(notes));
  }

  List<CourseSession> _buildSessions(DateTime day, List<_SessionTemplate> templates) {
    final dateKey = DateFormat('yyyyMMdd').format(day);
    return templates
        .map(
          (template) => CourseSession(
            id: '$dateKey-${template.code}',
            title: template.title,
            chapter: template.chapter,
            room: template.room,
            teacher: template.teacher,
            teacherAvatar: template.teacherAvatar,
            startAt: _mergeDateAndTime(day, template.startTime),
            endAt: _mergeDateAndTime(day, template.endTime),
          ),
        )
        .toList(growable: false);
  }

  DateTime _mergeDateAndTime(DateTime day, String hhmm) {
    final parts = hhmm.split(':');
    return DateTime(
      day.year,
      day.month,
      day.day,
      int.parse(parts[0]),
      int.parse(parts[1]),
    );
  }
}

class _SessionTemplate {
  const _SessionTemplate({
    required this.code,
    required this.title,
    required this.chapter,
    required this.room,
    required this.teacher,
    required this.teacherAvatar,
    required this.startTime,
    required this.endTime,
  });

  final String code;
  final String title;
  final String chapter;
  final String room;
  final String teacher;
  final String teacherAvatar;
  final String startTime;
  final String endTime;
}

const List<_SessionTemplate> _weekdayTemplates = <_SessionTemplate>[
  _SessionTemplate(
    code: 'math',
    title: 'Mathematics',
    chapter: 'Chapter 1: Introduction',
    room: 'Room 6-205',
    teacher: 'Brooklyn Williamson',
    teacherAvatar: 'https://i.pravatar.cc/150?img=68',
    startTime: '08:00',
    endTime: '09:30',
  ),
  _SessionTemplate(
    code: 'bio',
    title: 'Biology',
    chapter: 'Chapter 3: Animal Kingdom',
    room: 'Room 2-168',
    teacher: 'Julie Watson',
    teacherAvatar: 'https://i.pravatar.cc/150?img=47',
    startTime: '10:00',
    endTime: '11:30',
  ),
  _SessionTemplate(
    code: 'geo',
    title: 'Geography',
    chapter: 'Chapter 2: Economy USA',
    room: 'Room 1-403',
    teacher: 'Jenny Alexander',
    teacherAvatar: 'https://i.pravatar.cc/150?img=12',
    startTime: '13:15',
    endTime: '14:45',
  ),
  _SessionTemplate(
    code: 'eng',
    title: 'English',
    chapter: 'Chapter 5: Writing Lab',
    room: 'Room 4-221',
    teacher: 'Esther Howard',
    teacherAvatar: 'https://i.pravatar.cc/150?img=32',
    startTime: '15:15',
    endTime: '16:30',
  ),
];

const List<_SessionTemplate> _weekendTemplates = <_SessionTemplate>[
  _SessionTemplate(
    code: 'self-study',
    title: 'Self Study',
    chapter: 'Review and Weekly Exercises',
    room: 'Learning Hub',
    teacher: 'Mentor Desk',
    teacherAvatar: 'https://i.pravatar.cc/150?img=15',
    startTime: '09:00',
    endTime: '10:30',
  ),
];
