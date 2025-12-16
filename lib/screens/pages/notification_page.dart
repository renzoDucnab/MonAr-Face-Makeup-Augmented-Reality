import 'package:flutter/material.dart';
import '../../services/order_service.dart';

class NotificationPage extends StatefulWidget {
  final String token;

  const NotificationPage({super.key, required this.token});

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  final OrderService _orderService = OrderService();
  List<Map<String, dynamic>> notifications = [];
  List<Map<String, dynamic>> filteredNotifications = [];
  bool _isLoading = true;
  String searchQuery = "";

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() => _isLoading = true);
    try {
      final data = await _orderService.fetchNotifications(widget.token);
      // Make sure your service method fetchNotifications exists
      notifications = List<Map<String, dynamic>>.from(data);
      _applySearch();
    } catch (e) {
      debugPrint("Error loading notifications: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Failed to load notifications")),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _applySearch() {
    if (searchQuery.isEmpty) {
      filteredNotifications = notifications;
    } else {
      final query = searchQuery.toLowerCase();
      filteredNotifications = notifications.where((notif) {
        final title = (notif['title'] ?? '').toString().toLowerCase();
        final message = (notif['message'] ?? '').toString().toLowerCase();
        final status = (notif['status'] ?? '').toString().toLowerCase();
        return title.contains(query) ||
            message.contains(query) ||
            status.contains(query);
      }).toList();
    }
    setState(() {});
  }

  Future<void> _markAsRead(int notificationId) async {
    try {
      final result = await _orderService.markNotificationRead(
        token: widget.token,
        notificationId: notificationId,
      );
      if (result['success'] == true) {
        setState(() {
          final notif =
              notifications.firstWhere((n) => n['id'] == notificationId);
          notif['status'] = 'read';
          _applySearch();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Notification marked as read")),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(result['message'] ?? "Failed to mark as read")),
        );
      }
    } catch (e) {
      debugPrint("Mark as read error: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Error marking notification as read")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Notifications")),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: "Search by title, message, status...",
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onChanged: (value) {
                      searchQuery = value;
                      _applySearch();
                    },
                  ),
                ),
                Expanded(
                  child: filteredNotifications.isEmpty
                      ? const Center(child: Text("No notifications found"))
                      : ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: filteredNotifications.length,
                          itemBuilder: (context, index) {
                            final notif = filteredNotifications[index];
                            final status = notif['status'] ?? 'pending';
                            return Card(
                              margin: const EdgeInsets.symmetric(vertical: 6),
                              child: ListTile(
                                title: Text(notif['title'] ?? ''),
                                subtitle: Text(notif['message'] ?? ''),
                                trailing: status.toLowerCase() == 'pending'
                                    ? ElevatedButton(
                                        onPressed: () =>
                                            _markAsRead(notif['id']),
                                        child: const Text("Mark as Read"),
                                      )
                                    : Text(
                                        status
                                            .toUpperCase(), // shows READ or any other status
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: status.toLowerCase() == 'read'
                                              ? Colors
                                                  .grey // read notifications in grey
                                              : Colors
                                                  .green, // other statuses in green
                                        ),
                                      ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}
