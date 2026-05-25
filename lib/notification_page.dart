import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'services/checkout_service.dart';
import 'orders_page.dart';

class NotificationPage extends StatefulWidget {
  const NotificationPage({super.key});

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  final Color themeColor = const Color(0xFF63A2BB);
  final Color bgColor = const Color(0xFFF9F8F5);

  List<dynamic> _notifications = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchNotifications();
  }

  Future<void> _fetchNotifications() async {
    setState(() => _isLoading = true);
    try {
      final data = await CheckoutService().getNotifications();
      setState(() {
        _notifications = data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Gagal mengambil notifikasi: $e"),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _markAsRead(int id, String urlRedirect, String jenis) async {
    try {
      await CheckoutService().markNotificationAsRead(id);
    } catch (e) {
      debugPrint("Gagal menandai dibaca: $e");
    }

    // Determine OrdersPage tab index
    int tabIndex = 0; // Default to 'Belum Bayar'
    final String redirect = urlRedirect.toLowerCase();
    final String type = jenis.toLowerCase();

    if (redirect == 'shipping' || type == 'shipping' || type == 'payment') {
      tabIndex = 1; // Tab 'Dikirim'
    } else if (redirect == 'completed' || type == 'completed') {
      tabIndex = 2; // Tab 'Selesai'
    } else if (redirect == 'unpaid' || type == 'checkout') {
      tabIndex = 0; // Tab 'Belum Bayar'
    }

    if (!mounted) return;
    // Navigate to OrdersPage with specific initial index
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => OrdersPage(initialIndex: tabIndex),
      ),
    ).then((_) => _fetchNotifications());
  }

  Future<void> _markAllAsRead() async {
    try {
      await CheckoutService().markAllNotificationsAsRead();
      _fetchNotifications();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Semua notifikasi telah ditandai sebagai dibaca"),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Gagal menandai semua dibaca: $e"),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  String _formatDateTime(String? isoString) {
    if (isoString == null || isoString.isEmpty) return '';
    try {
      final DateTime dt = DateTime.parse(isoString).toLocal();
      final DateFormat formatter = DateFormat('dd MMM yyyy, HH:mm');
      return formatter.format(dt);
    } catch (e) {
      return isoString;
    }
  }

  IconData _getIcon(String jenis) {
    switch (jenis.toLowerCase()) {
      case 'checkout':
        return Icons.shopping_bag_outlined;
      case 'payment':
        return Icons.credit_card_outlined;
      case 'shipping':
        return Icons.local_shipping_outlined;
      case 'completed':
        return Icons.check_circle_outline;
      default:
        return Icons.notifications_outlined;
    }
  }

  Color _getIconBgColor(String jenis) {
    switch (jenis.toLowerCase()) {
      case 'checkout':
        return Colors.orange.shade50;
      case 'payment':
        return Colors.green.shade50;
      case 'shipping':
        return Colors.purple.shade50;
      case 'completed':
        return Colors.blue.shade50;
      default:
        return Colors.grey.shade100;
    }
  }

  Color _getIconColor(String jenis) {
    switch (jenis.toLowerCase()) {
      case 'checkout':
        return Colors.orange.shade700;
      case 'payment':
        return Colors.green.shade700;
      case 'shipping':
        return Colors.purple.shade700;
      case 'completed':
        return Colors.blue.shade700;
      default:
        return Colors.grey.shade700;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool hasUnread = _notifications.any((n) => n['is_read'] == false);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Notifikasi",
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 18),
        ),
        actions: [
          if (hasUnread)
            IconButton(
              icon: Icon(Icons.mark_chat_read_outlined, color: themeColor),
              tooltip: "Tandai Semua Dibaca",
              onPressed: _markAllAsRead,
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _fetchNotifications,
        color: themeColor,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _notifications.isEmpty
                ? ListView(
                    children: [
                      SizedBox(height: MediaQuery.of(context).size.height * 0.25),
                      Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.02),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  )
                                ],
                              ),
                              child: Icon(Icons.notifications_none, size: 64, color: Colors.grey.shade300),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              "Belum Ada Notifikasi",
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              "Semua info penting dari transaksi Anda akan muncul di sini.",
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    itemCount: _notifications.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final notif = _notifications[index];
                      final bool isRead = notif['is_read'] == true;
                      final String jenis = notif['jenis'] ?? '';
                      final String title = notif['judul'] ?? 'Notifikasi';
                      final String message = notif['pesan'] ?? '';
                      final String timeStr = _formatDateTime(notif['created_at']);
                      final int id = notif['id'];
                      final String redirect = notif['url_redirect'] ?? '';

                      return GestureDetector(
                        onTap: () => _markAsRead(id, redirect, jenis),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: isRead
                                ? null
                                : Border.all(color: themeColor.withValues(alpha: 0.3), width: 1.5),
                            boxShadow: [
                              BoxShadow(
                                color: isRead
                                    ? Colors.black.withValues(alpha: 0.01)
                                    : themeColor.withValues(alpha: 0.05),
                                blurRadius: 8,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Visual Category Icon
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: _getIconBgColor(jenis),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  _getIcon(jenis),
                                  color: _getIconColor(jenis),
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 14),
                              // Text Content
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            title,
                                            style: TextStyle(
                                              fontWeight: isRead ? FontWeight.bold : FontWeight.w900,
                                              fontSize: 14,
                                              color: Colors.black87,
                                            ),
                                          ),
                                        ),
                                        if (!isRead)
                                          Container(
                                            width: 8,
                                            height: 8,
                                            decoration: BoxDecoration(
                                              color: themeColor,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      message,
                                      style: TextStyle(
                                        color: isRead ? Colors.grey.shade600 : Colors.black87,
                                        fontSize: 12,
                                        height: 1.4,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      timeStr,
                                      style: TextStyle(
                                        color: Colors.grey.shade400,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}
