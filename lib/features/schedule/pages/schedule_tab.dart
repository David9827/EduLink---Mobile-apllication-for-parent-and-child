import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../auth/providers/auth_provider.dart';
import '../../home/models/child_profile.dart';
import '../../home/models/robot.dart';
import '../../home/providers/children_provider.dart';
import '../../home/providers/robots_provider.dart';
import '../models/reminder.dart';
import '../services/reminder_service.dart';
import 'reminders_management_page.dart';

class SchedulerTab extends StatefulWidget {
  const SchedulerTab({super.key});
  static const String routeName = "/schedule";

  @override
  State<SchedulerTab> createState() => _SchedulerTabState();
}

class _SchedulerTabState extends State<SchedulerTab> {
  final ReminderService _service = ReminderService();
  final DateFormat _timeFormat = DateFormat('HH:mm');
  final DateFormat _dateTimeFormat = DateFormat('dd/MM/yyyy HH:mm');

  DateTime _focusedDay = DateUtils.dateOnly(DateTime.now());
  DateTime _selectedDay = DateUtils.dateOnly(DateTime.now());
  DateTime _now = DateTime.now();

  List<Reminder> _dayReminders = const <Reminder>[];
  bool _isLoading = true;
  String? _error;
  Timer? _clockTimer;

  final Color orangeColor = const Color(0xFFFF7A51);
  final Color greenColor = const Color(0xFF4FB987);
  final Color lightGreyBg = const Color(0xFFF6F7F9);
  final Color textGrey = const Color(0xFF9E9E9E);
  final Color pageBgTop = const Color(0xFFF2F8FF);
  final Color pageBgBottom = const Color(0xFFFFFFFF);
  final Color cardStroke = const Color(0xFFE7EEF7);
  final Color accentBlue = const Color(0xFF3F8CFF);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadLinkedData();
      _loadDay(_selectedDay);
    });
    _clockTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (!mounted) return;
      setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadLinkedData() async {
    final robots = context.read<RobotsProvider>();
    final children = context.read<ChildrenProvider>();
    if (!robots.isLoading && robots.robots.isEmpty) {
      unawaited(robots.loadRobots());
    }
    if (!children.isLoading && children.children.isEmpty) {
      unawaited(children.loadChildren());
    }
  }

  String _currentUserId() {
    return context.read<AuthProvider>().currentUser?.id ?? '';
  }

  bool _isUuid(String value) {
    final v = value.trim();
    if (v.isEmpty) return false;
    final pattern = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    );
    return pattern.hasMatch(v);
  }

  Future<void> _loadDay(DateTime day) async {
    final normalized = DateUtils.dateOnly(day);
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final rawUserId = _currentUserId();
    if (!_isUuid(rawUserId)) {
      if (!mounted) return;
      setState(() {
        _focusedDay = normalized;
        _selectedDay = normalized;
        _dayReminders = const <Reminder>[];
        _isLoading = false;
        _error = 'userId is required (UUID). Please login again.';
      });
      return;
    }

    try {
      final page = await _service.listReminders(
        userId: rawUserId,
        page: 0,
        size: 100,
      );
      final items =
          page.items
              .where((e) => DateUtils.isSameDay(e.scheduleAt, normalized))
              .toList()
            ..sort((a, b) => a.scheduleAt.compareTo(b.scheduleAt));

      if (!mounted) return;
      setState(() {
        _focusedDay = normalized;
        _selectedDay = normalized;
        _dayReminders = items;
        _isLoading = false;
      });
    } on ReminderRequestException catch (e) {
      if (!mounted) return;
      setState(() {
        _focusedDay = normalized;
        _selectedDay = normalized;
        _dayReminders = const <Reminder>[];
        _isLoading = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _focusedDay = normalized;
        _selectedDay = normalized;
        _dayReminders = const <Reminder>[];
        _isLoading = false;
        _error = 'Failed to load reminders.';
      });
    }
  }

  List<DateTime> _slots() {
    return List<DateTime>.generate(
      17,
      (i) => DateTime(
        _selectedDay.year,
        _selectedDay.month,
        _selectedDay.day,
        i + 6,
      ),
      growable: false,
    );
  }

  List<Reminder> _slotReminders(DateTime slotStart) {
    final slotEnd = slotStart.add(const Duration(hours: 1));
    return _dayReminders
        .where(
          (r) =>
              !r.scheduleAt.isBefore(slotStart) &&
              r.scheduleAt.isBefore(slotEnd),
        )
        .toList()
      ..sort((a, b) => a.scheduleAt.compareTo(b.scheduleAt));
  }

  Future<void> _onTapSlot(DateTime slotStart) async {
    final slotReminders = _slotReminders(slotStart);
    if (slotReminders.isEmpty) {
      await _openCreateSheet(slotStart);
      return;
    }

    if (slotReminders.length > 1) {
      await showModalBottomSheet<void>(
        context: context,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (ctx) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Reminders at ${_timeFormat.format(slotStart)}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...slotReminders.map(
                    (item) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(item.title),
                      subtitle: Text(_dateTimeFormat.format(item.scheduleAt)),
                      trailing: _StatusBadge(status: item.status),
                      onTap: () async {
                        Navigator.of(ctx).pop();
                        await _openDetail(item);
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
      return;
    }

    await _openDetail(slotReminders.first);
  }

  DateTime _bangkokNow() {
    final now = DateTime.now().toUtc().add(const Duration(hours: 7));
    return DateTime(
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute,
      now.second,
    );
  }

  bool _isFutureBangkok(DateTime scheduleAt) {
    final input = DateTime(
      scheduleAt.year,
      scheduleAt.month,
      scheduleAt.day,
      scheduleAt.hour,
      scheduleAt.minute,
    );
    return input.isAfter(_bangkokNow());
  }

  Future<DateTime?> _openDateTimePickerSheet(
    BuildContext context,
    DateTime initial,
  ) {
    DateTime draft = initial;
    final now = _bangkokNow();

    return showModalBottomSheet<DateTime>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.of(sheetContext).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Select Date & Time',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.access_time,
                        size: 16,
                        color: Color(0xFF6B7280),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Current (Bangkok): ${_dateTimeFormat.format(now)}',
                        style: const TextStyle(
                          color: Color(0xFF6B7280),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF6F7F9),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _dateTimeFormat.format(draft),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 220,
                    child: CupertinoDatePicker(
                      mode: CupertinoDatePickerMode.dateAndTime,
                      initialDateTime: draft,
                      minimumDate: DateTime.now().subtract(
                        const Duration(days: 365),
                      ),
                      maximumDate: DateTime.now().add(
                        const Duration(days: 365 * 3),
                      ),
                      use24hFormat: true,
                      minuteInterval: 1,
                      onDateTimeChanged: (value) {
                        setSheetState(() => draft = value);
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(sheetContext).pop(),
                          child: const Text('Close'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton(
                          onPressed: () =>
                              Navigator.of(sheetContext).pop(draft),
                          child: const Text('Apply'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _openCreateSheet(DateTime slotStart) async {
    final userId = _currentUserId();
    if (!_isUuid(userId)) {
      _show('Tai khoan hien tai khong co userId hop le de tao nhac nho.');
      return;
    }

    final title = TextEditingController();
    final message = TextEditingController();
    final robots = _uniqueRobots(
      context
          .read<RobotsProvider>()
          .robots
          .where((e) => e.id.isNotEmpty)
          .toList(),
    );
    final children = _uniqueChildren(
      context
          .read<ChildrenProvider>()
          .children
          .where((e) => e.id.isNotEmpty)
          .toList(),
    );
    final selectedRobot = context.read<RobotsProvider>().selectedRobotId;

    DateTime scheduleAt = slotStart;
    String? robotId =
        selectedRobot ?? (robots.isNotEmpty ? robots.first.id : null);
    String? childId = children.isNotEmpty ? children.first.id : null;
    if (robotId != null && !robots.any((e) => e.id == robotId)) {
      robotId = null;
    }
    if (childId != null && !children.any((e) => e.id == childId)) {
      childId = null;
    }
    bool isSubmitting = false;
    String? error;

    final created = await showModalBottomSheet<Reminder>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setModal) {
            Future<void> submit() async {
              if (title.text.trim().isEmpty) {
                setModal(() => error = 'Title is required.');
                return;
              }
              if (!_isFutureBangkok(scheduleAt)) {
                setModal(
                  () => error = 'scheduleAt must be in future (Asia/Bangkok).',
                );
                return;
              }

              setModal(() {
                isSubmitting = true;
                error = null;
              });
              try {
                final reminder = await _service.createReminder(
                  userId: userId,
                  childId: childId,
                  robotId: robotId,
                  title: title.text.trim(),
                  message: message.text.trim(),
                  scheduleAt: scheduleAt,
                );
                if (!ctx.mounted) return;
                Navigator.of(sheetCtx).pop(reminder);
              } on ReminderRequestException catch (e) {
                if (!ctx.mounted) return;
                setModal(() {
                  isSubmitting = false;
                  error =
                      e.fieldErrors['title'] ??
                      e.fieldErrors['scheduleAt'] ??
                      e.message;
                });
              } catch (_) {
                if (!ctx.mounted) return;
                setModal(() {
                  isSubmitting = false;
                  error = 'Create reminder failed.';
                });
              }
            }

            InputDecoration fieldDecoration(String label, {IconData? icon}) {
              return InputDecoration(
                labelText: label,
                labelStyle: const TextStyle(
                  color: Color(0xFF6D7C92),
                  fontWeight: FontWeight.w600,
                ),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.92),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                prefixIcon: icon == null
                    ? null
                    : Icon(icon, size: 18, color: const Color(0xFF5E7AA3)),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFD8E3F4)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: accentBlue, width: 1.3),
                ),
              );
            }

            return Padding(
              padding: EdgeInsets.zero,
              child: Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFF3F8FF), Color(0xFFFFFFFF)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
                  border: Border.all(color: const Color(0xFFE1EAF8)),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF1B4670).withValues(alpha: 0.12),
                      blurRadius: 28,
                      offset: const Offset(0, -6),
                    ),
                  ],
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Center(
                            child: Container(
                              width: 44,
                              height: 5,
                              decoration: BoxDecoration(
                                color: const Color(0xFFCFDAEA),
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFE7F0FF), Color(0xFFF7FAFF)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFFD4E3FB),
                              ),
                            ),
                            child: Row(
                              children: const [
                                CircleAvatar(
                                  radius: 16,
                                  backgroundColor: Color(0xFFD9E9FF),
                                  child: Icon(
                                    Icons.notifications_active_outlined,
                                    color: Color(0xFF3F8CFF),
                                    size: 18,
                                  ),
                                ),
                                SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Create Reminder',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF2B4673),
                                        ),
                                      ),
                                      SizedBox(height: 2),
                                      Text(
                                        'Set time and assign child/robot',
                                        style: TextStyle(
                                          color: Color(0xFF6F7F96),
                                          fontWeight: FontWeight.w600,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: title,
                            decoration: fieldDecoration(
                              'Title *',
                              icon: Icons.title_rounded,
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: message,
                            minLines: 2,
                            maxLines: 4,
                            decoration: fieldDecoration(
                              'Message',
                              icon: Icons.notes_rounded,
                            ),
                          ),
                          const SizedBox(height: 10),
                          InkWell(
                            onTap: isSubmitting
                                ? null
                                : () async {
                                    final selected =
                                        await _openDateTimePickerSheet(
                                          ctx,
                                          scheduleAt,
                                        );
                                    if (selected == null || !ctx.mounted) {
                                      return;
                                    }
                                    setModal(() => scheduleAt = selected);
                                  },
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 14,
                              ),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFFEFF5FF),
                                    Color(0xFFF9FBFF),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: const Color(0xFFD8E4F7),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 28,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFDDEAFF),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                      Icons.schedule_rounded,
                                      size: 17,
                                      color: Color(0xFF3F76C5),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    _dateTimeFormat.format(scheduleAt),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF33465F),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          DropdownButtonFormField<String?>(
                            initialValue: childId,
                            decoration: fieldDecoration(
                              'Child',
                              icon: Icons.child_care_rounded,
                            ),
                            dropdownColor: Colors.white,
                            items: [
                              const DropdownMenuItem<String?>(
                                value: null,
                                child: Text('No child'),
                              ),
                              ...children.map(
                                (c) => DropdownMenuItem<String?>(
                                  value: c.id,
                                  child: Text(c.name),
                                ),
                              ),
                            ],
                            onChanged: isSubmitting
                                ? null
                                : (v) => setModal(() => childId = v),
                          ),
                          const SizedBox(height: 10),
                          DropdownButtonFormField<String?>(
                            initialValue: robotId,
                            decoration: fieldDecoration(
                              'Robot',
                              icon: Icons.smart_toy_outlined,
                            ),
                            dropdownColor: Colors.white,
                            items: [
                              const DropdownMenuItem<String?>(
                                value: null,
                                child: Text('No robot'),
                              ),
                              ...robots.map(
                                (r) => DropdownMenuItem<String?>(
                                  value: r.id,
                                  child: Text(r.name.isEmpty ? r.id : r.name),
                                ),
                              ),
                            ],
                            onChanged: isSubmitting
                                ? null
                                : (v) => setModal(() => robotId = v),
                          ),
                          if (error != null) ...[
                            const SizedBox(height: 12),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF1F2),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFFFCCED2),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.error_outline_rounded,
                                    color: Color(0xFFBE123C),
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      error!,
                                      style: const TextStyle(
                                        color: Color(0xFF9F1239),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: isSubmitting
                                      ? null
                                      : () {
                                          Navigator.of(sheetCtx).pop();
                                        },
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 13,
                                    ),
                                    foregroundColor: const Color(0xFF5D6C82),
                                    side: const BorderSide(
                                      color: Color(0xFFD2DDEC),
                                    ),
                                    backgroundColor: const Color(0xFFF7FAFF),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  child: const Text(
                                    'Close',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: FilledButton(
                                  onPressed: isSubmitting ? null : submit,
                                  style: FilledButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 13,
                                    ),
                                    backgroundColor: const Color(0xFF3F8CFF),
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  child: isSubmitting
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Text(
                                          'Create',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    await Future<void>.delayed(const Duration(milliseconds: 280));
    title.dispose();
    message.dispose();

    if (!mounted || created == null) return;
    _show('Reminder created.');
    await _loadDay(_selectedDay);
  }

  Future<void> _openDetail(Reminder reminder) async {
    Reminder detail = reminder;
    bool loading = false;

    await showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModal) {
            Future<void> cancelReminder() async {
              if (!detail.canCancel) return;
              final confirmed = await showDialog<bool>(
                context: ctx,
                builder: (d) => AlertDialog(
                  title: const Text('Cancel reminder?'),
                  content: const Text('Do you want to cancel this reminder?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(d).pop(false),
                      child: const Text('No'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.of(d).pop(true),
                      child: const Text('Cancel'),
                    ),
                  ],
                ),
              );
              if (confirmed != true) return;

              setModal(() => loading = true);
              try {
                final cancelled = await _service.cancelReminder(detail.id);
                if (!ctx.mounted) return;
                setModal(() {
                  detail = cancelled;
                  loading = false;
                });
                _replaceReminder(cancelled);
                _show('Reminder cancelled.');
              } on ReminderRequestException catch (e) {
                if (!ctx.mounted) return;
                setModal(() => loading = false);
                _show(
                  e.code == 'REMINDER_ALREADY_DONE'
                      ? 'Reminder already DONE.'
                      : e.message,
                );
              } catch (_) {
                if (!ctx.mounted) return;
                setModal(() => loading = false);
                _show('Cancel failed.');
              }
            }

            Future<void> executeData() async {
              setModal(() => loading = true);
              try {
                final data = await _service.getExecuteData(detail.id);
                if (!ctx.mounted) return;
                setModal(() => loading = false);
                await showDialog<void>(
                  context: ctx,
                  builder: (d) => AlertDialog(
                    title: const Text('Execute Data'),
                    content: Text(
                      'reminderId: ${data.reminderId}\n'
                      'title: ${data.title}\n'
                      'message: ${data.message ?? '-'}\n'
                      'robotId: ${data.robotId ?? '-'}\n'
                      'childId: ${data.childId ?? '-'}\n'
                      'scheduleAt: ${_dateTimeFormat.format(data.scheduleAt)}',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(d).pop(),
                        child: const Text('Close'),
                      ),
                    ],
                  ),
                );
              } on ReminderRequestException catch (e) {
                if (!ctx.mounted) return;
                setModal(() => loading = false);
                if (e.statusCode == 410 && e.code == 'REMINDER_CANCELLED') {
                  _show('Reminder is cancelled. Execute data is gone.');
                  return;
                }
                _show(e.message);
              } catch (_) {
                if (!ctx.mounted) return;
                setModal(() => loading = false);
                _show('Cannot fetch execute data.');
              }
            }

            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          detail.title,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      _StatusBadge(status: detail.status),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Schedule: ${_dateTimeFormat.format(detail.scheduleAt)}',
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Message: ${(detail.message ?? '').isEmpty ? '-' : detail.message!}',
                  ),
                  const SizedBox(height: 6),
                  Text('Robot ID: ${detail.robotId ?? '-'}'),
                  const SizedBox(height: 6),
                  Text('Child ID: ${detail.childId ?? '-'}'),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: loading ? null : executeData,
                        icon: const Icon(Icons.play_circle_outline),
                        label: const Text('Execute data'),
                      ),
                      if (detail.canCancel)
                        FilledButton.icon(
                          onPressed: loading ? null : cancelReminder,
                          icon: const Icon(Icons.cancel_outlined),
                          label: const Text('Cancel'),
                        ),
                    ],
                  ),
                  if (loading) ...[
                    const SizedBox(height: 12),
                    const Center(child: CircularProgressIndicator()),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _replaceReminder(Reminder updated) {
    setState(() {
      _dayReminders = _dayReminders
          .map((e) => e.id == updated.id ? updated : e)
          .toList();
    });
  }

  Future<void> _openManagement() async {
    final rawUserId = _currentUserId();
    if (!_isUuid(rawUserId)) {
      _show('userId is required (UUID). Please login again.');
      return;
    }

    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            RemindersManagementPage(userId: rawUserId, service: _service),
      ),
    );
    if (!mounted || changed != true) return;
    await _loadDay(_selectedDay);
  }

  void _show(String message) {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      try {
        final messenger = ScaffoldMessenger.maybeOf(context);
        if (messenger == null) return;
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(SnackBar(content: Text(message)));
      } catch (_) {
        return;
      }
    });
  }

  List<T> _uniqueById<T>(List<T> items, String Function(T item) idOf) {
    final seen = <String>{};
    final result = <T>[];
    for (final item in items) {
      final id = idOf(item).trim();
      if (id.isEmpty || seen.contains(id)) continue;
      seen.add(id);
      result.add(item);
    }
    return result;
  }

  List<Robot> _uniqueRobots(List<Robot> robots) {
    return _uniqueById<Robot>(robots, (item) => item.id);
  }

  List<ChildProfile> _uniqueChildren(List<ChildProfile> children) {
    return _uniqueById<ChildProfile>(children, (item) => item.id);
  }

  @override
  Widget build(BuildContext context) {
    final dayNumber = DateFormat('d', 'en_US').format(_selectedDay);
    final dayShort = DateFormat('EEE', 'en_US').format(_selectedDay);
    final monthYear = DateFormat('MMM yyyy', 'en_US').format(_selectedDay);

    return Scaffold(
      backgroundColor: pageBgBottom,
      body: SafeArea(
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [pageBgTop, pageBgBottom],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const SizedBox(width: 6),
                    Text(
                      dayNumber,
                      style: const TextStyle(
                        fontSize: 48,
                        fontWeight: FontWeight.w700,
                        color: Colors.black87,
                        height: 1.0,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          dayShort,
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.grey,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          monthYear,
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.grey,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F5F8),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.access_time_rounded,
                            size: 15,
                            color: Color(0xFF7C8798),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _timeFormat.format(_now),
                            style: const TextStyle(
                              color: Color(0xFF6B7280),
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () => _loadDay(DateTime.now()),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F5E9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Today',
                          style: TextStyle(
                            color: Color(0xFF4CAF50),
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: cardStroke),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF1B4670).withValues(alpha: 0.04),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: _buildCalendar(),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Text(
                      'Reminder Schedule',
                      style: TextStyle(
                        color: Color(0xFF3C4A5C),
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    FilledButton.tonalIcon(
                      onPressed: _openManagement,
                      icon: const Icon(Icons.list_alt_outlined, size: 18),
                      label: const Text('Manage'),
                      style: FilledButton.styleFrom(
                        foregroundColor: accentBlue,
                        backgroundColor: const Color(0xFFE8F1FF),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Tap empty slots to create, tap cards to view details',
                  style: TextStyle(
                    color: Color(0xFF8290A6),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF4E5),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          color: Color(0xFFB45309),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _error!,
                            style: const TextStyle(
                              color: Color(0xFF92400E),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => _loadDay(_selectedDay),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Expanded(child: _buildTimeline()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCalendar() {
    return TableCalendar<dynamic>(
      firstDay: DateTime.utc(2020, 1, 1),
      lastDay: DateTime.utc(2030, 12, 31),
      focusedDay: _focusedDay,
      rowHeight: 78,
      calendarFormat: CalendarFormat.week,
      startingDayOfWeek: StartingDayOfWeek.sunday,
      headerVisible: false,
      daysOfWeekVisible: false,
      selectedDayPredicate: (day) => DateUtils.isSameDay(_selectedDay, day),
      onDaySelected: (selectedDay, _) => _loadDay(selectedDay),
      calendarBuilders: CalendarBuilders(
        defaultBuilder: (context, day, focusedDay) =>
            _buildCalendarDay(day, isSelected: false),
        selectedBuilder: (context, day, focusedDay) =>
            _buildCalendarDay(day, isSelected: true),
        todayBuilder: (context, day, focusedDay) => _buildCalendarDay(
          day,
          isSelected: DateUtils.isSameDay(_selectedDay, day),
        ),
        outsideBuilder: (context, day, focusedDay) =>
            _buildCalendarDay(day, isSelected: false, isOutside: true),
      ),
    );
  }

  Widget _buildCalendarDay(
    DateTime day, {
    required bool isSelected,
    bool isOutside = false,
  }) {
    final dayOfWeek = DateFormat('E').format(day).substring(0, 1);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
      padding: const EdgeInsets.symmetric(vertical: 8),
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: isSelected
            ? const LinearGradient(
                colors: [Color(0xFFFF9B72), Color(0xFFFF7A51)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              )
            : null,
        color: isSelected ? null : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            dayOfWeek,
            style: TextStyle(
              color: isSelected ? Colors.white : const Color(0xFFA0AFC1),
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${day.day}',
            style: TextStyle(
              color: isSelected
                  ? Colors.white
                  : (isOutside
                        ? const Color(0xFFC2CCD9)
                        : const Color(0xFF28384D)),
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeline() {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    final slots = _slots();
    return ListView.builder(
      itemCount: slots.length,
      padding: const EdgeInsets.only(bottom: 20),
      itemBuilder: (context, index) {
        final start = slots[index];
        final end = start.add(const Duration(hours: 1));
        final reminders = _slotReminders(start);
        final first = reminders.isNotEmpty ? reminders.first : null;
        final isLive =
            DateUtils.isSameDay(_selectedDay, DateTime.now()) &&
            !start.isAfter(_now) &&
            end.isAfter(_now);
        final reminderVisual = first != null
            ? _reminderCardVisual(first.status, isLive: isLive)
            : const _ReminderCardVisualData(
                background: Colors.white,
                border: Color(0xFFEAECEF),
                shadow: Color(0x141B4670),
              );

        return IntrinsicHeight(
          child: InkWell(
            onTap: () => _onTapSlot(start),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 4, 2, 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 68,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 10),
                        Text(
                          _timeFormat.format(start),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            color: Color(0xFF344357),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _timeFormat.format(end),
                          style: const TextStyle(
                            color: Color(0xFF9AA6B6),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: VerticalDivider(
                      color: const Color(0xFFDCE6F2),
                      thickness: 1.4,
                      width: 14,
                    ),
                  ),
                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: reminderVisual.background,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: first == null
                              ? cardStroke
                              : reminderVisual.border,
                          width: 1.1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: reminderVisual.shadow,
                            blurRadius: 10,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: first == null
                          ? Row(
                              children: [
                                Container(
                                  width: 26,
                                  height: 26,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEAF1FA),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    Icons.add_alarm_rounded,
                                    color: Color(0xFF55789F),
                                    size: 17,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                const Text(
                                  'Tap to create reminder',
                                  style: TextStyle(
                                    color: Color(0xFF5F7086),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        first.title,
                                        style: TextStyle(
                                          color: isLive
                                              ? Colors.white
                                              : const Color(0xFF243248),
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    _StatusBadge(
                                      status: first.status,
                                      inverse: isLive,
                                    ),
                                  ],
                                ),
                                if ((first.message ?? '').isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    first.message!,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: isLive
                                          ? Colors.white
                                          : const Color(0xFF5D6B7E),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 8),
                                Text(
                                  _timeFormat.format(first.scheduleAt),
                                  style: TextStyle(
                                    color: isLive
                                        ? Colors.white.withValues(alpha: 0.95)
                                        : const Color(0xFF74849A),
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                                if (reminders.length > 1) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    '+${reminders.length - 1} more reminders',
                                    style: TextStyle(
                                      color: isLive
                                          ? Colors.white
                                          : const Color(0xFFE9784A),
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status, this.inverse = false});

  final ReminderStatus status;
  final bool inverse;

  @override
  Widget build(BuildContext context) {
    final visual = _statusVisual(status, inverse: inverse);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: visual.background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: inverse
              ? Colors.white.withValues(alpha: 0.28)
              : visual.foreground.withValues(alpha: 0.12),
        ),
      ),
      child: Text(
        visual.label,
        style: TextStyle(
          color: visual.foreground,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _StatusVisualData {
  const _StatusVisualData({
    required this.label,
    required this.background,
    required this.foreground,
  });
  final String label;
  final Color background;
  final Color foreground;
}

class _ReminderCardVisualData {
  const _ReminderCardVisualData({
    required this.background,
    required this.border,
    required this.shadow,
  });

  final Color background;
  final Color border;
  final Color shadow;
}

_ReminderCardVisualData _reminderCardVisual(
  ReminderStatus status, {
  required bool isLive,
}) {
  if (isLive) {
    return const _ReminderCardVisualData(
      background: Color(0xFF4FB987),
      border: Color(0xFF42AA7B),
      shadow: Color(0x244FB987),
    );
  }

  switch (status) {
    case ReminderStatus.active:
      return const _ReminderCardVisualData(
        background: Color(0xFFEAF7EF),
        border: Color(0xFFC7E7D5),
        shadow: Color(0x1A1F9D57),
      );
    case ReminderStatus.done:
      return const _ReminderCardVisualData(
        background: Color(0xFFEDF4FF),
        border: Color(0xFFCFE0FF),
        shadow: Color(0x1A2A64F6),
      );
    case ReminderStatus.cancelled:
      return const _ReminderCardVisualData(
        background: Color(0xFFFAEFEF),
        border: Color(0xFFEACFCF),
        shadow: Color(0x1ADB3A34),
      );
    case ReminderStatus.unknown:
      return const _ReminderCardVisualData(
        background: Color(0xFFF7F8FA),
        border: Color(0xFFE6E9EE),
        shadow: Color(0x141B4670),
      );
  }
}

_StatusVisualData _statusVisual(
  ReminderStatus status, {
  required bool inverse,
}) {
  if (inverse) {
    return _StatusVisualData(
      label: status.label,
      background: Colors.white.withValues(alpha: 0.2),
      foreground: Colors.white,
    );
  }

  switch (status) {
    case ReminderStatus.active:
      return const _StatusVisualData(
        label: 'ACTIVE',
        background: Color(0xFFDFF3E8),
        foreground: Color(0xFF1F9D57),
      );
    case ReminderStatus.done:
      return const _StatusVisualData(
        label: 'DONE',
        background: Color(0xFFDEEAFE),
        foreground: Color(0xFF2A64F6),
      );
    case ReminderStatus.cancelled:
      return const _StatusVisualData(
        label: 'CANCELLED',
        background: Color(0xFFF8E2E2),
        foreground: Color(0xFFDB3A34),
      );
    case ReminderStatus.unknown:
      return const _StatusVisualData(
        label: 'UNKNOWN',
        background: Color(0xFFEDEDED),
        foreground: Color(0xFF727272),
      );
  }
}
