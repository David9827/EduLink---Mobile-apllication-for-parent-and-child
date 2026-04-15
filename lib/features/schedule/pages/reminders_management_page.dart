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
  final DateFormat _dateTimeFormat = DateFormat('dd/MM/yyyy • HH:mm'); // Thêm dấu chấm cho thanh lịch

  // Bảng màu nền thanh lịch (Xanh xám nhạt -> Trắng)
  final Color pageBgTop = const Color(0xFFF1F5F9);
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

  // ... (Giữ nguyên các hàm _loadFirstPage, _loadMore, _cancel của bạn)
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
        status: null,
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
      _showMessage(error.message, onRetry: _loadFirstPage);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showMessage('Cannot load reminder list.', onRetry: _loadFirstPage);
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
        status: null,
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
      _showMessage(error.message, onRetry: _loadMore);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingMore = false);
      _showMessage('Cannot load more reminders.', onRetry: _loadMore);
    }
  }

  Future<void> _cancel(Reminder reminder) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Cancel reminder?', style: TextStyle(fontWeight: FontWeight.w700)),
          content: const Text('Do you want to cancel this scheduled reminder?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('No, keep it', style: TextStyle(color: Colors.grey)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Cancel It'),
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
      _showMessage('Reminder cancelled successfully.');
    } on ReminderRequestException catch (error) {
      _showMessage(error.message, onRetry: () => _cancel(reminder));
    } catch (_) {
      _showMessage('Cannot cancel reminder.', onRetry: () => _cancel(reminder));
    }
  }

  ReminderStatus _effectiveStatus(Reminder reminder) {
    if (reminder.cancelledAt != null) {
      return ReminderStatus.cancelled;
    }
    if (reminder.doneAt != null) {
      return ReminderStatus.done;
    }
    if (reminder.status != ReminderStatus.unknown) {
      return reminder.status;
    }
    // Fallback for payloads where status is missing/unknown.
    return reminder.scheduleAt.isBefore(DateTime.now())
        ? ReminderStatus.done
        : ReminderStatus.active;
  }

  List<Reminder> _filteredItems() {
    if (_statusFilter == null) {
      return _items;
    }
    return _items
        .where((item) => _effectiveStatus(item) == _statusFilter)
        .toList();
  }
  // ... (Kết thúc giữ nguyên logic)

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageBgBottom,
      extendBodyBehindAppBar: true, // Cho phép nền gradient đẩy lên tận thanh trạng thái
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'My Reminders',
          style: TextStyle(
            color: Color(0xFF1E293B),
            fontWeight: FontWeight.w800,
            fontSize: 22,
          ),
        ),
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.8),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              onPressed: () => Navigator.of(context).pop(_didChange),
              icon: const Icon(Icons.arrow_back_ios_new, size: 18, color: Color(0xFF1E293B)),
            ),
          ),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [pageBgTop, pageBgBottom],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [0.0, 0.3], // Gradient chỉ mượt ở phần trên
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _buildSummaryCard(),
              ),
              const SizedBox(height: 24),
              _buildFilters(),
              const SizedBox(height: 16),
              Expanded(
                child: RefreshIndicator(
                  color: const Color(0xFF3B82F6),
                  onRefresh: _loadFirstPage,
                  child: _buildList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF3B82F6), Color(0xFF6366F1)], // Xanh dương sang Tím nhạt
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF3B82F6).withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.notifications_active_rounded, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Total Reminders',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${_items.length}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  height: 1.0,
                ),
              ),
            ],
          ),
          const Spacer(),
          // Hình họa tiết trang trí (Watermark)
          Icon(
            Icons.access_time_filled,
            size: 60,
            color: Colors.white.withValues(alpha: 0.1),
          )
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
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: statuses.map((status) {
          final selected = _statusFilter == status;
          final label = status == null ? 'All' : _statusVisual(status).label;

          return Padding(
            padding: const EdgeInsets.only(right: 12),
            child: GestureDetector(
              onTap: () {
                setState(() => _statusFilter = status);
                _loadFirstPage();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: selected ? const Color(0xFF1E293B) : Colors.white,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: selected ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
                  ),
                  boxShadow: selected
                      ? [
                    BoxShadow(
                      color: const Color(0xFF1E293B).withValues(alpha: 0.2),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    )
                  ]
                      : [],
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    color: selected ? Colors.white : const Color(0xFF64748B),
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildList() {
    final visibleItems = _filteredItems();

    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF3B82F6)),
      );
    }

    if (visibleItems.isEmpty && !_hasNext) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 100),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.inbox_rounded, size: 60, color: Color(0xFFCBD5E1)),
                ),
                const SizedBox(height: 16),
                const Text(
                  'No reminders found',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF475569),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Your list is empty. Relax and enjoy your day!',
                  style: TextStyle(color: Color(0xFF94A3B8)),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      itemCount: visibleItems.length + (_hasNext ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == visibleItems.length) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.only(top: 16.0),
              child: FilledButton.tonal(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFEFF6FF),
                  foregroundColor: const Color(0xFF3B82F6),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                ),
                onPressed: _isLoadingMore ? null : _loadMore,
                child: _isLoadingMore
                    ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
                    : const Text('Load More', style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
          );
        }
        return _buildItem(visibleItems[index]);
      },
    );
  }

  Widget _buildItem(Reminder reminder) {
    final effectiveStatus = _effectiveStatus(reminder);
    final statusVisual = _statusVisual(effectiveStatus);
    final rowVisual = _rowVisual(effectiveStatus);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: rowVisual.background,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: rowVisual.border, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF94A3B8).withValues(alpha: 0.1),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Thanh viền màu mỏng tinh tế bên trái
              Container(
                width: 6,
                color: statusVisual.foreground,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              reminder.title,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1E293B),
                                height: 1.3,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _StatusChip(status: effectiveStatus),
                        ],
                      ),
                      if ((reminder.message ?? '').isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          reminder.message!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 14,
                            height: 1.4,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      // Hiển thị thời gian có icon
                      Row(
                        children: [
                          Icon(Icons.access_time_rounded, size: 16, color: statusVisual.foreground),
                          const SizedBox(width: 6),
                          Text(
                            _dateTimeFormat.format(reminder.scheduleAt),
                            style: TextStyle(
                              color: statusVisual.foreground,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              // Nút Cancel thiết kế tinh tế hơn
              if (effectiveStatus == ReminderStatus.active)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0),
                  child: Center(
                    child: Material(
                      color: Colors.transparent,
                      child: IconButton(
                        onPressed: () => _cancel(reminder),
                        icon: const Icon(Icons.cancel_outlined),
                        color: const Color(0xFF94A3B8),
                        splashRadius: 24,
                        tooltip: 'Cancel this reminder',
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

  void _showMessage(String message, {VoidCallback? onRetry}) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontWeight: FontWeight.w500)),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF1E293B),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        action: onRetry == null
            ? null
            : SnackBarAction(
          label: 'Retry',
          textColor: const Color(0xFF60A5FA),
          onPressed: onRetry,
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final ReminderStatus status;

  @override
  Widget build(BuildContext context) {
    final visual = _statusVisual(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: visual.background,
        borderRadius: BorderRadius.circular(8), // Bo góc vừa phải cho badge
      ),
      child: Text(
        visual.label,
        style: TextStyle(
          color: visual.foreground,
          fontSize: 11,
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

class _ReminderRowVisualData {
  const _ReminderRowVisualData({
    required this.background,
    required this.border,
  });

  final Color background;
  final Color border;
}

// Bảng màu đã được hiệu chỉnh lại sang tone màu Pastel hiện đại (Tailwind Colors)
_ReminderRowVisualData _rowVisual(ReminderStatus status) {
  switch (status) {
    case ReminderStatus.active:
      return const _ReminderRowVisualData(
        background: Color(0xFFFFFFFF),
        border: Color(0xFFE2E8F0),
      );
    case ReminderStatus.done:
      return const _ReminderRowVisualData(
        background: Color(0xFFF8FAFC), // Xám xanh rất nhẹ
        border: Color(0xFFE2E8F0),
      );
    case ReminderStatus.cancelled:
      return const _ReminderRowVisualData(
        background: Color(0xFFFEF2F2), // Đỏ rất nhẹ
        border: Color(0xFFFECACA),
      );
    case ReminderStatus.unknown:
      return const _ReminderRowVisualData(
        background: Color(0xFFFFFFFF),
        border: Color(0xFFF1F5F9),
      );
  }
}

_StatusVisualData _statusVisual(ReminderStatus status) {
  switch (status) {
    case ReminderStatus.active:
      return const _StatusVisualData(
        label: 'ACTIVE',
        background: Color(0xFFDCFCE7), // Green 100
        foreground: Color(0xFF16A34A), // Green 600
      );
    case ReminderStatus.done:
      return const _StatusVisualData(
        label: 'DONE',
        background: Color(0xFFE0E7FF), // Indigo 100
        foreground: Color(0xFF3F8CFF), // Indigo 600
      );
    case ReminderStatus.cancelled:
      return const _StatusVisualData(
        label: 'CANCELLED',
        background: Color(0xFFFEE2E2), // Red 100
        foreground: Color(0xFFDC2626), // Red 600
      );
    case ReminderStatus.unknown:
      return const _StatusVisualData(
        label: 'UNKNOWN',
        background: Color(0xFFF1F5F9), // Slate 100
        foreground: Color(0xFF64748B), // Slate 500
      );
  }
}
