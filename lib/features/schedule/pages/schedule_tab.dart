import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:iconsax/iconsax.dart';

import '../../auth/providers/auth_provider.dart';
import '../../home/models/child_profile.dart';
import '../../home/models/robot.dart';
import '../../home/providers/children_provider.dart';
import '../../home/providers/robots_provider.dart';
import '../../../shared/widgets/retry_error_state.dart';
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
  final DateFormat _dateTimeFormat = DateFormat('dd/MM/yyyy • HH:mm');

  DateTime _focusedDay = DateUtils.dateOnly(DateTime.now());
  DateTime _selectedDay = DateUtils.dateOnly(DateTime.now());
  DateTime _now = DateTime.now();

  List<Reminder> _dayReminders = const <Reminder>[];
  bool _isLoading = true;
  String? _error;
  Timer? _clockTimer;

  // Bảng màu mới - Đồng bộ với trang Management
  final Color pageBgTop = const Color(0xFFF8FAFC);
  final Color pageBgBottom = const Color(0xFFF1F5F9);
  final Color accentBlue = const Color(0xFF3B82F6);
  final Color textDark = const Color(0xFF1E293B);
  final Color textMuted = const Color(0xFF64748B);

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
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        builder: (ctx) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Reminders at ${_timeFormat.format(slotStart)}',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: textDark,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...slotReminders.map(
                    (item) => Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        title: Text(
                          item.title,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          _dateTimeFormat.format(item.scheduleAt),
                          style: TextStyle(color: textMuted, fontSize: 12),
                        ),
                        trailing: _StatusBadge(status: item.status),
                        onTap: () async {
                          Navigator.of(ctx).pop();
                          await _openDetail(item);
                        },
                      ),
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
    return _asBangkok(DateTime.now());
  }

  bool _isFutureBangkok(DateTime scheduleAt) {
    return _asBangkok(scheduleAt).isAfter(_bangkokNow());
  }

  DateTime _asBangkok(DateTime value) {
    return (value.isUtc ? value : value.toUtc()).add(const Duration(hours: 7));
  }
  // --- KẾT THÚC GIỮ NGUYÊN LOGIC ---

  // LÀM MỚI BOTTOM SHEETS
  Future<DateTime?> _openDateTimePickerSheet(
    BuildContext context,
    DateTime initial,
  ) {
    DateTime draft = initial;
    final now = _bangkokNow();

    return showModalBottomSheet<DateTime>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                24,
                16,
                24,
                MediaQuery.of(sheetContext).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Select Date & Time',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Iconsax.clock, size: 16, color: accentBlue),
                      const SizedBox(width: 8),
                      Text(
                        'Current (BKK): ${_dateTimeFormat.format(now)}',
                        style: TextStyle(
                          color: accentBlue,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Center(
                      child: Text(
                        _dateTimeFormat.format(draft),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                          color: textDark,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 200,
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
                      onDateTimeChanged: (value) =>
                          setSheetState(() => draft = value),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(sheetContext).pop(),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            side: const BorderSide(color: Color(0xFFE2E8F0)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: Text(
                            'Close',
                            style: TextStyle(
                              color: textMuted,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: () =>
                              Navigator.of(sheetContext).pop(draft),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            backgroundColor: accentBlue,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Text(
                            'Apply Time',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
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
      _show('Current account has no valid userId to create reminder.');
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
    if (robotId != null && !robots.any((e) => e.id == robotId)) robotId = null;
    if (childId != null && !children.any((e) => e.id == childId))
      childId = null;
    bool isSubmitting = false;
    String? error;

    final created = await showModalBottomSheet<Reminder>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setModal) {
            Future<void> submit() async {
              if (title.text.trim().isEmpty) {
                setModal(() => error = 'Title is required.');
                return;
              }
              if (!_isFutureBangkok(scheduleAt)) {
                setModal(() => error = 'Time must be in the future.');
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

            // Design Input chuẩn Tailwind
            InputDecoration fieldDeco(String label, IconData icon) {
              return InputDecoration(
                labelText: label,
                labelStyle: TextStyle(
                  color: textMuted,
                  fontWeight: FontWeight.w500,
                ),
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                prefixIcon: Icon(
                  icon,
                  size: 20,
                  color: const Color(0xFF94A3B8),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: accentBlue, width: 2),
                ),
                contentPadding: const EdgeInsets.all(16),
              );
            }

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  24,
                  16,
                  24,
                  MediaQuery.of(ctx).viewInsets.bottom + 24,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE2E8F0),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(
                              Iconsax.add_square,
                              color: accentBlue,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'New Reminder',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: textDark,
                                ),
                              ),
                              Text(
                                'Schedule a task for robot or child',
                                style: TextStyle(
                                  color: textMuted,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      TextField(
                        controller: title,
                        decoration: fieldDeco('Task Title *', Iconsax.edit),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: message,
                        minLines: 2,
                        maxLines: 4,
                        decoration: fieldDeco(
                          'Additional Message',
                          Iconsax.document_text,
                        ),
                      ),
                      const SizedBox(height: 16),
                      InkWell(
                        onTap: isSubmitting
                            ? null
                            : () async {
                                final selected = await _openDateTimePickerSheet(
                                  ctx,
                                  scheduleAt,
                                );
                                if (selected == null || !ctx.mounted) return;
                                setModal(() => scheduleAt = selected);
                              },
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Iconsax.calendar_tick,
                                color: accentBlue,
                                size: 20,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                _dateTimeFormat.format(scheduleAt),
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: textDark,
                                  fontSize: 15,
                                ),
                              ),
                              const Spacer(),
                              Icon(Icons.chevron_right, color: textMuted),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String?>(
                              initialValue: childId,
                              decoration: fieldDeco(
                                'Child',
                                Iconsax.profile_2user,
                              ),
                              isExpanded: true,
                              icon: const Icon(
                                Icons.keyboard_arrow_down_rounded,
                              ),
                              items: [
                                const DropdownMenuItem(
                                  value: null,
                                  child: Text('None'),
                                ),
                                ...children.map(
                                  (c) => DropdownMenuItem(
                                    value: c.id,
                                    child: Text(c.name),
                                  ),
                                ),
                              ],
                              onChanged: isSubmitting
                                  ? null
                                  : (v) => setModal(() => childId = v),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: DropdownButtonFormField<String?>(
                              initialValue: robotId,
                              decoration: fieldDeco('Robot', Iconsax.smart_car),
                              isExpanded: true,
                              icon: const Icon(
                                Icons.keyboard_arrow_down_rounded,
                              ),
                              items: [
                                const DropdownMenuItem(
                                  value: null,
                                  child: Text('None'),
                                ),
                                ...robots.map(
                                  (r) => DropdownMenuItem(
                                    value: r.id,
                                    child: Text(r.name.isEmpty ? r.id : r.name),
                                  ),
                                ),
                              ],
                              onChanged: isSubmitting
                                  ? null
                                  : (v) => setModal(() => robotId = v),
                            ),
                          ),
                        ],
                      ),
                      if (error != null) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Iconsax.warning_2,
                                color: Color(0xFFEF4444),
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  error!,
                                  style: const TextStyle(
                                    color: Color(0xFF991B1B),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 32),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: isSubmitting
                                  ? null
                                  : () => Navigator.of(sheetCtx).pop(),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 16,
                                ),
                                side: const BorderSide(
                                  color: Color(0xFFE2E8F0),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              child: Text(
                                'Cancel',
                                style: TextStyle(
                                  color: textMuted,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: FilledButton(
                              onPressed: isSubmitting ? null : submit,
                              style: FilledButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 16,
                                ),
                                backgroundColor: accentBlue,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              child: isSubmitting
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text(
                                      'Create Reminder',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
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
            );
          },
        );
      },
    );

    if (!mounted || created == null) return;
    _show('Reminder created successfully.', icon: Iconsax.tick_circle);
    await _loadDay(_selectedDay);
  }

  DateTime _quickCreateStartTime() {
    final now = DateTime.now();
    final today = DateUtils.dateOnly(now);
    final selected = DateUtils.dateOnly(_selectedDay);

    if (selected.isBefore(today)) {
      return _roundToNextQuarterHour(now.add(const Duration(minutes: 10)));
    }
    if (DateUtils.isSameDay(selected, today)) {
      return _roundToNextQuarterHour(now.add(const Duration(minutes: 10)));
    }

    return DateTime(selected.year, selected.month, selected.day, 9);
  }

  DateTime _roundToNextQuarterHour(DateTime value) {
    final shifted = value.add(const Duration(minutes: 14));
    final minute = (shifted.minute ~/ 15) * 15;
    return DateTime(
      shifted.year,
      shifted.month,
      shifted.day,
      shifted.hour,
      minute,
    );
  }

  Future<void> _openDetail(Reminder reminder) async {
    Reminder detail = reminder;
    bool loading = false;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModal) {
            // ... (Giữ nguyên logic cancelReminder và executeData) ...
            Future<void> cancelReminder() async {
              if (!detail.canCancel) return;
              final confirmed = await showDialog<bool>(
                context: ctx,
                builder: (d) => AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  title: const Text(
                    'Cancel reminder?',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  content: const Text(
                    'Do you want to cancel this scheduled reminder?',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(d).pop(false),
                      child: const Text(
                        'Keep it',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFEF4444),
                      ),
                      onPressed: () => Navigator.of(d).pop(true),
                      child: const Text('Cancel Reminder'),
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
                _show('Reminder cancelled.', icon: Iconsax.info_circle);
              } on ReminderRequestException catch (e) {
                if (!ctx.mounted) return;
                setModal(() => loading = false);
                _show(
                  e.code == 'REMINDER_ALREADY_DONE'
                      ? 'Already DONE.'
                      : e.message,
                  onRetry: e.code == 'REMINDER_ALREADY_DONE'
                      ? null
                      : cancelReminder,
                );
              } catch (_) {
                if (!ctx.mounted) return;
                setModal(() => loading = false);
                _show('Cancel failed.', onRetry: cancelReminder);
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
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    title: const Text(
                      'Payload Data',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    content: Text(
                      'ID: ${data.reminderId}\n'
                      'Title: ${data.title}\n'
                      'Msg: ${data.message ?? '-'}\n'
                      'Robot: ${data.robotId ?? '-'}\n'
                      'Child: ${data.childId ?? '-'}\n'
                      'Time: ${_dateTimeFormat.format(data.scheduleAt)}',
                      style: const TextStyle(height: 1.5),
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
                _show(e.message, onRetry: executeData);
              } catch (_) {
                if (!ctx.mounted) return;
                setModal(() => loading = false);
                _show('Cannot fetch execute data.', onRetry: executeData);
              }
            }

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE2E8F0),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            detail.title,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: textDark,
                            ),
                          ),
                        ),
                        _StatusBadge(status: detail.status),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Iconsax.clock, size: 18, color: textMuted),
                              const SizedBox(width: 8),
                              Text(
                                _dateTimeFormat.format(detail.scheduleAt),
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: textDark,
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 24, color: Color(0xFFE2E8F0)),
                          Row(
                            children: [
                              Icon(
                                Iconsax.document_text,
                                size: 18,
                                color: textMuted,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  (detail.message ?? '').isEmpty
                                      ? 'No additional message'
                                      : detail.message!,
                                  style: TextStyle(color: textMuted),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: const Color(0xFFE2E8F0),
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Robot',
                                  style: TextStyle(
                                    color: textMuted,
                                    fontSize: 12,
                                  ),
                                ),
                                Text(
                                  detail.robotId ?? 'None',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: textDark,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: const Color(0xFFE2E8F0),
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Child',
                                  style: TextStyle(
                                    color: textMuted,
                                    fontSize: 12,
                                  ),
                                ),
                                Text(
                                  detail.childId ?? 'None',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: textDark,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    if (loading)
                      const Center(child: CircularProgressIndicator())
                    else
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: executeData,
                              icon: const Icon(Iconsax.code),
                              label: const Text('Payload'),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                side: const BorderSide(
                                  color: Color(0xFFE2E8F0),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                            ),
                          ),
                          if (detail.canCancel) ...[
                            const SizedBox(width: 12),
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: cancelReminder,
                                icon: const Icon(Iconsax.close_circle),
                                label: const Text('Cancel Task'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFFEF4444),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                  ],
                ),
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

  void _show(String message, {IconData? icon, VoidCallback? onRetry}) {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      try {
        final messenger = ScaffoldMessenger.maybeOf(context);
        if (messenger == null) return;
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          SnackBar(
            content: Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    message,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
            behavior: SnackBarBehavior.floating,
            backgroundColor: textDark,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            action: onRetry == null
                ? null
                : SnackBarAction(
                    label: 'Retry',
                    textColor: accentBlue,
                    onPressed: onRetry,
                  ),
          ),
        );
      } catch (_) {}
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

  List<Robot> _uniqueRobots(List<Robot> robots) =>
      _uniqueById<Robot>(robots, (item) => item.id);
  List<ChildProfile> _uniqueChildren(List<ChildProfile> children) =>
      _uniqueById<ChildProfile>(children, (item) => item.id);

  // --- UI CHÍNH LỘT XÁC ---
  @override
  Widget build(BuildContext context) {
    final dayNumber = DateFormat('d', 'en_US').format(_selectedDay);
    final dayShort = DateFormat(
      'EEEE',
      'en_US',
    ).format(_selectedDay); // Đổi thành thứ đầy đủ
    final monthYear = DateFormat('MMMM yyyy', 'en_US').format(_selectedDay);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openCreateSheet(_quickCreateStartTime()),
        icon: const Icon(Iconsax.add_square),
        label: const Text('New reminder'),
        backgroundColor: accentBlue,
        foregroundColor: Colors.white,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF3369FF), Color(0xFF1A4BCC)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            dayShort,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.88),
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                dayNumber,
                                style: const TextStyle(
                                  fontSize: 42,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  height: 1.0,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  monthYear,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 18,
                                    color: Colors.white.withValues(alpha: 0.85),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    InkWell(
                      onTap: () => _loadDay(DateTime.now()),
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Iconsax.calendar_1,
                              size: 16,
                              color: accentBlue,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Today',
                              style: TextStyle(
                                color: textDark,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _buildCalendar(),
              ),
              const SizedBox(height: 24),
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(32),
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(32),
                    ),
                    child: Column(
                      children: [
                        const SizedBox(height: 20),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Row(
                            children: [
                              Text(
                                'Timeline',
                                style: TextStyle(
                                  color: textDark,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE2E8F0),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  _itemsCountStr(),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: textMuted,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              IconButton(
                                onPressed: _openManagement,
                                icon: const Icon(Iconsax.menu_board5),
                                color: textMuted,
                                style: IconButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  shadowColor: Colors.black.withValues(
                                    alpha: 0.05,
                                  ),
                                  elevation: 2,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: RetryErrorState(
                              message: _error!,
                              onRetry: () => _loadDay(_selectedDay),
                              retryLabel: 'Retry',
                              compact: true,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        Expanded(child: _buildTimeline()),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _itemsCountStr() {
    if (_dayReminders.isEmpty) return 'No tasks';
    return '${_dayReminders.length} tasks';
  }

  Widget _buildCalendar() {
    return TableCalendar<dynamic>(
      firstDay: DateTime.utc(2020, 1, 1),
      lastDay: DateTime.utc(2030, 12, 31),
      focusedDay: _focusedDay,
      rowHeight: 85, // Tăng chiều cao để render lịch đẹp hơn
      calendarFormat: CalendarFormat.week,
      startingDayOfWeek: StartingDayOfWeek.monday,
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
          isToday: true,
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
    bool isToday = false,
  }) {
    final dayOfWeek = DateFormat('E').format(day).substring(0, 3);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      decoration: BoxDecoration(
        gradient: isSelected
            ? const LinearGradient(
                colors: [Color(0xFF60A5FA), Color(0xFF3B82F6)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: isSelected
            ? null
            : (isToday ? Colors.white : Colors.transparent),
        borderRadius: BorderRadius.circular(20), // Bo góc sâu dạng viên thuốc
        border: isToday && !isSelected
            ? Border.all(
                color: Colors.white.withValues(alpha: 0.45),
                width: 1.5,
              )
            : null,
        boxShadow: isSelected
            ? [
                BoxShadow(
                  color: accentBlue.withValues(alpha: 0.4),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ]
            : [],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            dayOfWeek,
            style: TextStyle(
              color: isSelected
                  ? Colors.white.withValues(alpha: 0.9)
                  : (isToday
                        ? textMuted
                        : Colors.white.withValues(alpha: 0.82)),
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${day.day}',
            style: TextStyle(
              color: isSelected
                  ? Colors.white
                  : (isToday
                        ? textDark
                        : (isOutside
                              ? Colors.white.withValues(alpha: 0.5)
                              : Colors.white)),
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 4),
          // Dấu chấm nhỏ báo hiệu có task trong ngày (Chỉ fake UI cho đẹp, bạn có thể map data thật vào đây)
          Container(
            width: 4,
            height: 4,
            decoration: BoxDecoration(
              color: isSelected
                  ? Colors.white
                  : Colors.transparent, // Chỉ hiển thị chấm trắng khi đang chọn
              shape: BoxShape.circle,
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
      padding: const EdgeInsets.only(bottom: 104, top: 8),
      itemBuilder: (context, index) {
        final start = slots[index];
        final end = start.add(const Duration(hours: 1));
        final reminders = _slotReminders(start);
        final first = reminders.isNotEmpty ? reminders.first : null;

        final isLive =
            DateUtils.isSameDay(_selectedDay, DateTime.now()) &&
            !start.isAfter(_now) &&
            end.isAfter(_now);
        final isPast =
            end.isBefore(_now) &&
            DateUtils.isSameDay(_selectedDay, DateTime.now());

        final reminderVisual = first != null
            ? _reminderCardVisual(first.status, isLive: isLive)
            : const _ReminderCardVisualData(
                background: Color(0xFFF8FAFC),
                border: Color(0xFFE2E8F0),
                shadow: Colors.transparent,
              ); // Card trống màu xám nhạt

        return IntrinsicHeight(
          child: InkWell(
            onTap: () => _onTapSlot(start),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // CỘT TRÁI: GIỜ & TRỤC TIMELINE
                  SizedBox(
                    width: 50,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const SizedBox(height: 24), // Căn giờ cho khớp với chấm
                        Text(
                          _timeFormat.format(start),
                          style: TextStyle(
                            fontWeight: isLive
                                ? FontWeight.w800
                                : FontWeight.w700,
                            fontSize: isLive ? 15 : 14,
                            color: isLive
                                ? accentBlue
                                : (isPast
                                      ? const Color(0xFFCBD5E1)
                                      : textMuted),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // TRỤC GIỮA: NODE TIMELINE
                  SizedBox(
                    width: 32,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Đường kẻ sọc
                        Container(width: 2, color: const Color(0xFFE2E8F0)),
                        // Chấm tròn (Node)
                        Positioned(
                          top: 26,
                          child: Container(
                            width: isLive ? 14 : 10,
                            height: isLive ? 14 : 10,
                            decoration: BoxDecoration(
                              color: isLive
                                  ? accentBlue
                                  : (first != null ? textDark : Colors.white),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isLive
                                    ? accentBlue.withValues(alpha: 0.3)
                                    : const Color(0xFFCBD5E1),
                                width: isLive ? 4 : 2,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // CỘT PHẢI: THẺ NỘI DUNG (CARD)
                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 16, top: 8),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: reminderVisual.background,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: reminderVisual.border,
                          width: first == null ? 1 : 1.5,
                        ), // Empty card có viền mỏng hơn
                        boxShadow: first == null
                            ? []
                            : [
                                BoxShadow(
                                  color: reminderVisual.shadow,
                                  blurRadius: 16,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                      ),
                      child: first == null
                          ? Row(
                              children: [
                                Icon(
                                  Iconsax.add_circle,
                                  color: const Color(
                                    0xFF94A3B8,
                                  ).withValues(alpha: 0.7),
                                  size: 20,
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  'Tap to schedule',
                                  style: TextStyle(
                                    color: const Color(0xFF94A3B8),
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        first.title,
                                        style: TextStyle(
                                          color: isLive
                                              ? Colors.white
                                              : textDark,
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          height: 1.3,
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    _StatusBadge(
                                      status: first.status,
                                      inverse: isLive,
                                    ),
                                  ],
                                ),
                                if ((first.message ?? '').isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    first.message!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: isLive
                                          ? Colors.white.withValues(alpha: 0.8)
                                          : textMuted,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Icon(
                                      Iconsax.clock,
                                      size: 14,
                                      color: isLive ? Colors.white : accentBlue,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '${_timeFormat.format(first.scheduleAt)} - ${_timeFormat.format(end)}',
                                      style: TextStyle(
                                        color: isLive
                                            ? Colors.white
                                            : accentBlue,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
                                      ),
                                    ),
                                    if (reminders.length > 1) ...[
                                      const Spacer(),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isLive
                                              ? Colors.white.withValues(
                                                  alpha: 0.2,
                                                )
                                              : const Color(0xFFF1F5F9),
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                        ),
                                        child: Text(
                                          '+${reminders.length - 1} more',
                                          style: TextStyle(
                                            color: isLive
                                                ? Colors.white
                                                : textDark,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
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

// --- THAY ĐỔI MÀU SẮC BADGE & CARD ---
class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status, this.inverse = false});

  final ReminderStatus status;
  final bool inverse;

  @override
  Widget build(BuildContext context) {
    final visual = _statusVisual(status, inverse: inverse);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: visual.background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        visual.label,
        style: TextStyle(
          color: visual.foreground,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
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
      background: Color(0xFF3B82F6), // Blue 500
      border: Color(0xFF2563EB), // Blue 600
      shadow: Color(0x403B82F6),
    );
  }
  switch (status) {
    case ReminderStatus.active:
      return const _ReminderCardVisualData(
        background: Colors.white,
        border: Color(0xFFE2E8F0),
        shadow: Color(0x0A000000),
      );
    case ReminderStatus.done:
      return const _ReminderCardVisualData(
        background: Color(0xFFF8FAFC),
        border: Color(0xFFE2E8F0),
        shadow: Colors.transparent,
      );
    case ReminderStatus.cancelled:
      return const _ReminderCardVisualData(
        background: Color(0xFFFEF2F2),
        border: Color(0xFFFECACA),
        shadow: Colors.transparent,
      );
    case ReminderStatus.unknown:
      return const _ReminderCardVisualData(
        background: Colors.white,
        border: Color(0xFFF1F5F9),
        shadow: Color(0x0A000000),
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
        background: Color(0xFFDCFCE7),
        foreground: Color(0xFF16A34A),
      );
    case ReminderStatus.done:
      return const _StatusVisualData(
        label: 'DONE',
        background: Color(0xFFE2E8F0),
        foreground: Color(0xFF475569),
      );
    case ReminderStatus.cancelled:
      return const _StatusVisualData(
        label: 'CANCELLED',
        background: Color(0xFFFEE2E2),
        foreground: Color(0xFFDC2626),
      );
    case ReminderStatus.unknown:
      return const _StatusVisualData(
        label: 'UNKNOWN',
        background: Color(0xFFF1F5F9),
        foreground: Color(0xFF64748B),
      );
  }
}
