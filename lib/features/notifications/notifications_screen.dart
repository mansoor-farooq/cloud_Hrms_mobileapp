import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/auth_state.dart';
import '../../core/brand.dart';
import '../../core/hrms_api.dart';
import '../../core/models/models.dart';
import '../../core/premium_ui.dart';
import '../../core/theme.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<AppNotification>? _items;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final employeeId = context.read<AuthState>().requiredEmployeeId;
      final items = await context.read<HrmsApi>().myNotifications(employeeId);
      items.sort(
        (a, b) => (b.sentAt ?? DateTime(0)).compareTo(a.sentAt ?? DateTime(0)),
      );
      if (mounted) setState(() => _items = items);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  Future<void> _markRead(AppNotification item) async {
    if (item.isRead) return;
    try {
      await context.read<HrmsApi>().markNotificationRead(item.id);
      await _load();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Unable to update notification status.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _items ?? const <AppNotification>[];
    final unread = items.where((item) => !item.isRead).length;
    final dateFmt = DateFormat('dd MMM, hh:mm a');

    return Scaffold(
      appBar: const PremiumAppBar(
        title: 'Notifications',
        subtitle: 'Updates from your workplace',
        icon: Icons.notifications_rounded,
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
          children: [
            PremiumSectionCard(
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF0E6),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(Icons.notifications_active_rounded,
                        color: Color(0xFFB86631)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Your inbox',
                            style: TextStyle(
                                color: PremiumTheme.navy,
                                fontSize: 19,
                                fontWeight: FontWeight.w800)),
                        const SizedBox(height: 4),
                        Text(
                          unread == 0
                              ? 'You are all caught up.'
                              : '$unread unread update${unread == 1 ? '' : 's'}',
                          style: const TextStyle(color: Color(0xFF738096)),
                        ),
                      ],
                    ),
                  ),
                  StatusPill('$unread unread',
                      color: unread == 0
                          ? const Color(0xFF16845A)
                          : PremiumTheme.blue),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (_error != null)
              PremiumErrorState(message: _error!, onRetry: _load)
            else if (_items == null)
              const Padding(
                padding: EdgeInsets.all(28),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (items.isEmpty)
              const PremiumEmptyState(
                icon: Icons.notifications_none_rounded,
                title: 'No notifications',
                message: 'Workplace updates will appear here.',
              )
            else
              ...items.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: PremiumSectionCard(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    child: InkWell(
                      onTap: () => _markRead(item),
                      borderRadius: BorderRadius.circular(18),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: item.isRead
                                  ? const Color(0xFFF0F3F8)
                                  : const Color(0xFFE7EEFF),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              item.isRead
                                  ? Icons.mark_email_read_outlined
                                  : Icons.mark_email_unread_rounded,
                              color: item.isRead
                                  ? const Color(0xFF7A879A)
                                  : PremiumTheme.blue,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item.channel,
                                    style: TextStyle(
                                        color: PremiumTheme.navy,
                                        fontWeight: item.isRead
                                            ? FontWeight.w600
                                            : FontWeight.w800)),
                                const SizedBox(height: 4),
                                Text(
                                  item.sentAt == null
                                      ? item.status
                                      : dateFmt.format(item.sentAt!.toLocal()),
                                  style: const TextStyle(
                                      color: Color(0xFF78869A), fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          Icon(Icons.chevron_right_rounded,
                              color: item.isRead
                                  ? const Color(0xFFB1BBC9)
                                  : PremiumTheme.blue),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
