import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/reminder.dart';
import '../services/reminder_service.dart';

class RemindersManagementPage extends StatefulWidget {
  const RemindersManagementPage({
    super.key,
    required this.userId,
    required this.service,
  });

  final String userId;
  final ReminderService service;

  @override
  State<RemindersManagementPage> createState() => _RemindersManagementPageState();
}

class _RemindersManagementPageState extends State<RemindersManagementPage> {
  final DateFormat _dateTimeFormat = DateFormat('dd/MM/yyyy HH:mm');
  final Color pageBgTop = const Color(0xFFF2F8FF);
  final Color pageBgBottom = const Color(0xFFFFFFFF);

  List<Reminder> _items = const <Reminder>[];
  ReminderStatus? _statusFilter;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasNext = false;
  int _page = 0;
  bool _didChange = false;

  @override
  void initState() {
    super.initState();
    _loadFirstPage();
  }

  bool _isUuid(String value) {
    final v = value.trim();
    if (v.isEmpty) return false;
    final pattern = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    );
    return pattern.hasMatch(v);
  }

  Future<void> _loadFirstPage() async {
    if (!_isUuid(widget.userId)) {
      setState(() {
        _isLoading = false;
        _items = const <Reminder>[];
        _hasNext = false;
      });
      _showMessage('userId is required (UUID).');
      return;
    }

    setState(() {
      _isLoading = true;
      _page = 0;
    });

    try {
      final result = await widget.service.listReminders(
        userId: widget.userId,
        status: _statusFilter,
        page: 0,
        size: 20,
      );
      if (!mounted) return;
      setState(() {
        _items = result.items;
        _hasNext = result.hasNext;
        _isLoading = false;
      });
    } on ReminderRequestException catch (error) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showMessage(error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showMessage('Cannot load reminder list.');
    }
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore || !_hasNext) return;
    if (!_isUuid(widget.userId)) return;
    setState(() => _isLoadingMore = true);

    try {
      final nextPage = _page + 1;
      final result = await widget.service.listReminders(
        userId: widget.userId,
        status: _statusFilter,
        page: nextPage,
        size: 20,
      );
      if (!mounted) return;
      setState(() {
        _items = <Reminder>[..._items, ...result.items];
        _page = nextPage;
        _hasNext = result.hasNext;
        _isLoadingMore = false;
      });
    } on ReminderRequestException catch (error) {
      if (!mounted) return;
      setState(() => _isLoadingMore = false);
      _showMessage(error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingMore = false);
      _showMessage('Cannot load more reminders.');
    }
  }

  Future<void> _cancel(Reminder reminder) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Cancel reminder?'),
          content: const Text('Do you want to cancel this reminder?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('No'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Cancel'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      final updated = await widget.service.cancelReminder(reminder.id);
      if (!mounted) return;
      setState(() {
        _items = _items.map((item) => item.id == updated.id ? updated : item).toList();
        _didChange = true;
      });
      _showMessage('Reminder cancelled.');
    } on ReminderRequestException catch (error) {
      _showMessage(error.message);
    } catch (_) {
      _showMessage('Cannot cancel reminder.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageBgBottom,
      appBar: AppBar(
        title: const Text('Manage Reminders'),
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(_didChange),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [pageBgTop, pageBgBottom],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildSummaryCard(),
            ),
            const SizedBox(height: 10),
            _buildFilters(),
            const SizedBox(height: 8),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadFirstPage,
                child: _buildList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE3EBF6)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1B4670).withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF1FF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.notifications_active_outlined, color: Color(0xFF3F8CFF)),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Total reminders',
                style: TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '${_items.length}',
                style: const TextStyle(
                  color: Color(0xFF27364D),
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    final statuses = <ReminderStatus?>[
      null,
      ReminderStatus.active,
      ReminderStatus.done,
      ReminderStatus.cancelled,
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: statuses.map((status) {
          final selected = _statusFilter == status;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(status == null ? 'ALL' : status.label),
              selected: selected,
              selectedColor: const Color(0xFFE8F1FF),
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: selected ? const Color(0xFFBDD6FF) : const Color(0xFFE4ECF6),
                ),
              ),
              onSelected: (_) {
                setState(() => _statusFilter = status);
                _loadFirstPage();
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildList() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 150),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE5EDF7)),
              ),
              child: const Text(
                'No reminders',
                style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF64748B)),
              ),
            ),
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
      children: [
        ..._items.map(_buildItem),
        const SizedBox(height: 8),
        if (_hasNext)
          Center(
            child: OutlinedButton(
              onPressed: _isLoadingMore ? null : _loadMore,
              child: _isLoadingMore
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Load more'),
            ),
          ),
      ],
    );
  }

  Widget _buildItem(Reminder reminder) {
    final rowVisual = _rowVisual(reminder.status);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(0, 14, 14, 14),
      decoration: BoxDecoration(
        color: rowVisual.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: rowVisual.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 5,
            height: 74,
            margin: const EdgeInsets.only(right: 12),
            decoration: BoxDecoration(
              color: _statusVisual(reminder.status).foreground.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        reminder.title,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                    ),
                    _StatusChip(status: reminder.status),
                  ],
                ),
                if ((reminder.message ?? '').isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    reminder.message!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  _dateTimeFormat.format(reminder.scheduleAt),
                  style: TextStyle(color: Colors.grey.shade600, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          if (reminder.canCancel) ...[
            const SizedBox(width: 10),
            IconButton(
              onPressed: () => _cancel(reminder),
              icon: const Icon(Icons.cancel_outlined),
              tooltip: 'Cancel',
            ),
          ],
        ],
      ),
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final ReminderStatus status;

  @override
  Widget build(BuildContext context) {
    final visual = _statusVisual(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: visual.background,
        borderRadius: BorderRadius.circular(999),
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

class _ReminderRowVisualData {
  const _ReminderRowVisualData({
    required this.background,
    required this.border,
  });

  final Color background;
  final Color border;
}

_ReminderRowVisualData _rowVisual(ReminderStatus status) {
  switch (status) {
    case ReminderStatus.active:
      return const _ReminderRowVisualData(
        background: Color(0xFFEEF8F2),
        border: Color(0xFFD4ECDC),
      );
    case ReminderStatus.done:
      return const _ReminderRowVisualData(
        background: Color(0xFFEFF5FF),
        border: Color(0xFFD5E4FF),
      );
    case ReminderStatus.cancelled:
      return const _ReminderRowVisualData(
        background: Color(0xFFFAF0F0),
        border: Color(0xFFEAD6D6),
      );
    case ReminderStatus.unknown:
      return const _ReminderRowVisualData(
        background: Color(0xFFFFFFFF),
        border: Color(0xFFE5EDF7),
      );
  }
}

_StatusVisualData _statusVisual(ReminderStatus status) {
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
