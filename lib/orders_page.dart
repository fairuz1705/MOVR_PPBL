import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'services/language_service.dart';
import 'services/checkout_service.dart';
import 'payment_pages.dart';
import 'tracking_page.dart';

class OrdersPage extends StatefulWidget {
  final int initialIndex;
  const OrdersPage({super.key, this.initialIndex = 0});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  final Color themeColor = const Color(0xFF63A2BB);
  final Color bgColor = const Color(0xFFF9F8F5);

  String _formatRupiah(int amount) {
    return NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(amount);
  }

  String _formatImageUrl(String? rawImage) {
    if (rawImage == null || rawImage.isEmpty) {
      return "https://via.placeholder.com/150";
    }
    const String baseUrl = "http://10.0.2.2:8000";
    String image = rawImage.trim();
    
    if (image.startsWith('http')) {
      return image
          .replaceAll('localhost', '10.0.2.2')
          .replaceAll('127.0.0.1', '10.0.2.2');
    } else {
      if (image.startsWith('/')) {
        image = image.substring(1);
      }
      image = "$baseUrl/storage/$image";
    }
    
    return image
        .replaceAll('/storage/storage/', '/storage/')
        .replaceAll('/products/products/', '/products/')
        .replaceAll('/storage/products/products/', '/storage/products/');
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      initialIndex: widget.initialIndex,
      child: Scaffold(
        backgroundColor: bgColor,
        appBar: AppBar(
          backgroundColor: bgColor,
          elevation: 0,
          centerTitle: true,
          title: Text(
            AppLocalizations.translate('my_orders'),
            style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 18),
          ),
          bottom: TabBar(
            isScrollable: true,
            labelColor: themeColor,
            unselectedLabelColor: Colors.grey,
            indicatorColor: themeColor,
            indicatorWeight: 3,
            labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.normal, fontSize: 14),
            tabs: [
              Tab(text: AppLocalizations.translate('unpaid')),
              Tab(text: AppLocalizations.translate('shipping')),
              Tab(text: AppLocalizations.translate('completed')),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildOrderTabList(status: "unpaid"),
            _buildOrderTabList(status: "shipping"),
            _buildOrderTabList(status: "completed"),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderTabList({required String status}) {
    return FutureBuilder<List<dynamic>>(
      future: CheckoutService().getOrders(status),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 48, color: Colors.red.shade400),
                  const SizedBox(height: 16),
                  Text(
                    snapshot.error.toString().replaceAll("Exception: ", ""),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.black54),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => setState(() {}),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.black),
                    child: const Text("Coba Lagi", style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            ),
          );
        }

        final orders = snapshot.data ?? [];
        if (orders.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.receipt_long_outlined, size: 60, color: Colors.grey[400]),
                const SizedBox(height: 16),
                Text(
                  AppLocalizations.translate('no_orders'),
                  style: TextStyle(color: Colors.grey[600], fontSize: 15, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            setState(() {});
          },
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            itemCount: orders.length,
            itemBuilder: (context, index) {
              final order = orders[index];
              return _buildOrderCard(order, status);
            },
          ),
        );
      },
    );
  }

  Widget _buildOrderCard(Map<String, dynamic> order, String tabStatus) {
    final int totalBelanja = order['total_harga'] ?? 0;
    final String statusDb = order['status'] ?? '';
    final String kodeTransaksi = order['kode_transaksi']?.toString() ?? '';
    
    // Status text translation
    String displayStatusText = statusDb;
    Color statusColor = Colors.grey;
    if (statusDb == 'menunggu_pembayaran') {
      displayStatusText = "Menunggu Pembayaran";
      statusColor = Colors.amber.shade700;
    } else if (statusDb == 'diproses') {
      displayStatusText = "Sedang Diproses";
      statusColor = Colors.blue.shade700;
    } else if (statusDb == 'dikirim') {
      displayStatusText = "Sedang Dikirim";
      statusColor = Colors.purple.shade700;
    } else if (statusDb == 'selesai') {
      displayStatusText = "Selesai";
      statusColor = Colors.green.shade700;
    } else if (statusDb == 'dibatalkan') {
      displayStatusText = "Dibatalkan";
      statusColor = Colors.red.shade700;
    }

    final firstItem = order['first_item'];
    final int otherItemsCount = order['other_items_count'] ?? 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => _showOrderDetailsBottomSheet(context, kodeTransaksi),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // HEADER: Store Name & Status
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: themeColor.withOpacity(0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.storefront, size: 14, color: themeColor),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'MOVR Official',
                            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: Colors.black87),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          displayStatusText,
                          style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, thickness: 1, color: Color(0xFFF5F5F5)),

                // BODY: Product Details Preview
                if (firstItem != null)
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            width: 72,
                            height: 72,
                            color: Colors.grey.shade100,
                            child: (firstItem['image_url'] != null && firstItem['image_url'].toString().isNotEmpty)
                                ? Image.network(
                                    _formatImageUrl(firstItem['image_url']),
                                    fit: BoxFit.cover,
                                    errorBuilder: (c, e, s) => const Icon(Icons.image, color: Colors.grey),
                                  )
                                : const Icon(Icons.image, color: Colors.grey),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                firstItem['product_name'] ?? 'Produk',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (firstItem['variation'] != null && firstItem['variation'].toString().isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  "${AppLocalizations.translate('variation')}: ${firstItem['variation']}",
                                  style: TextStyle(color: Colors.grey.shade500, fontSize: 11),
                                ),
                              ],
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    _formatRupiah(firstItem['price'] ?? 0),
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
                                  ),
                                  Text(
                                    "x${firstItem['qty'] ?? 1}",
                                    style: TextStyle(color: Colors.grey.shade500, fontSize: 12, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                              if (otherItemsCount > 0) ...[
                                const SizedBox(height: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade100,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    "+$otherItemsCount produk lain",
                                    style: TextStyle(color: Colors.grey.shade600, fontSize: 10, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF5F5F5)),

          // FOOTER: Total Order & Action Button
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppLocalizations.translate('total_order'),
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade400, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _formatRupiah(totalBelanja),
                      style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: themeColor),
                    ),
                  ],
                ),
                _buildActionButton(context, order, tabStatus),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(BuildContext context, Map<String, dynamic> order, String tabStatus) {
    final String statusDb = order['status'] ?? '';
    final String kodeTransaksi = order['kode_transaksi'] ?? '';

    if (statusDb == 'menunggu_pembayaran') {
      return SizedBox(
        height: 38,
        child: ElevatedButton(
          onPressed: () {
            final pembayaran = order['pembayaran'];
            final metode = order['metode_pembayaran'];
            final akun = order['akun_pembayaran'];
            
            final String payType = metode?['jenis']?.toString().toLowerCase() ?? 'va';
            final String bankName = metode?['metode'] ?? 'Bank';
            
            final int subtotal = order['subtotal'] ?? 0;
            final int shipping = order['ongkos_kirim'] ?? 0;
            final int total = order['total_harga'] ?? 0;
            final String? expiredAt = pembayaran?['expired_at'];
            final int? kodeUnik = pembayaran?['kode_unik'];

            if (payType == 'qris') {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => QrisPaymentPage(
                    totalAmount: total,
                    orderId: kodeTransaksi,
                    subtotal: subtotal,
                    shipping: shipping,
                    expiredAt: expiredAt,
                  ),
                ),
              ).then((_) => setState(() {}));
            } else {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => VaPaymentPage(
                    totalAmount: total,
                    orderId: kodeTransaksi,
                    bankName: bankName,
                    accountNumber: akun?['nomor_akun'] ?? '-',
                    accountName: akun?['nama_akun'] ?? '-',
                    subtotal: subtotal,
                    shipping: shipping,
                    paymentType: payType,
                    expiredAt: expiredAt,
                    kodeUnik: kodeUnik,
                  ),
                ),
              ).then((_) => setState(() {}));
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.black,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            padding: const EdgeInsets.symmetric(horizontal: 16),
          ),
          child: const Text(
            "Bayar Sekarang",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
          ),
        ),
      );
    } else if (statusDb == 'dikirim') {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 38,
            child: OutlinedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => TrackingPage(orderId: kodeTransaksi),
                  ),
                );
              },
              style: OutlinedButton.styleFrom(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                side: const BorderSide(color: Colors.black12),
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
              child: const Text(
                "Lacak",
                style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            height: 38,
            child: ElevatedButton(
              onPressed: () {
                _showCompleteOrderDialog(context, kodeTransaksi);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: themeColor,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
              child: const Text(
                "Pesanan Selesai",
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ),
          ),
        ],
      );
    } else if (statusDb == 'diproses') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          "Proses Penjual",
          style: TextStyle(color: Colors.grey.shade600, fontWeight: FontWeight.bold, fontSize: 11),
        ),
      );
    } else if (statusDb == 'selesai') {
      return SizedBox(
        height: 38,
        child: OutlinedButton(
          onPressed: () {
            // Can detail or show tracking history
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => TrackingPage(orderId: kodeTransaksi),
              ),
            );
          },
          style: OutlinedButton.styleFrom(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            side: const BorderSide(color: Colors.black12),
            padding: const EdgeInsets.symmetric(horizontal: 16),
          ),
          child: const Text(
            "Detail Lacak",
            style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 12),
          ),
        ),
      );
    } else {
      return const SizedBox.shrink();
    }
  }

  void _showCompleteOrderDialog(BuildContext context, String orderId) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(
            "Konfirmasi Selesai",
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: const Text(
            "Apakah Anda yakin ingin menyelesaikan pesanan ini? Pastikan produk telah Anda terima dengan baik.",
            style: TextStyle(fontSize: 14, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text("Batal", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(dialogContext); // Tutup dialog konfirmasi
                
                // Tampilkan loading
                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (context) => const Center(child: CircularProgressIndicator()),
                );

                try {
                  await CheckoutService().completeOrder(orderId);
                  if (!context.mounted) return;
                  Navigator.pop(context); // Tutup loading
                  
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Pesanan berhasil diselesaikan!'),
                      backgroundColor: Colors.green,
                    ),
                  );

                  setState(() {}); // Segarkan daftar pesanan
                } catch (e) {
                  if (!context.mounted) return;
                  Navigator.pop(context); // Tutup loading
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(e.toString().replaceAll("Exception: ", "")),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: themeColor,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text("Ya, Selesai", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  void _showOrderDetailsBottomSheet(BuildContext context, String kodeTransaksi) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: DraggableScrollableSheet(
            initialChildSize: 0.6,
            minChildSize: 0.4,
            maxChildSize: 0.9,
            expand: false,
            builder: (context, scrollController) {
              return FutureBuilder<Map<String, dynamic>>(
                future: CheckoutService().getOrderTracking(kodeTransaksi),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: Padding(
                      padding: EdgeInsets.all(40.0),
                      child: CircularProgressIndicator(),
                    ));
                  }
                  if (snapshot.hasError) {
                    return Center(child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Text("Gagal memuat produk: ${snapshot.error}"),
                    ));
                  }
                  final details = snapshot.data?['details'] as List<dynamic>? ?? [];
                  
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const Text(
                        "Produk yang Dicheckout",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: ListView.separated(
                          controller: scrollController,
                          itemCount: details.length,
                          separatorBuilder: (context, index) => const Divider(height: 24),
                          itemBuilder: (context, index) {
                            final detail = details[index];
                            final String prodName = detail['product_name'] ?? 'Produk';
                            final String imgUrl = detail['image_url'] ?? '';
                            final int qty = detail['jumlah'] ?? 0;
                            final int price = detail['harga_satuan'] ?? 0;
                            final String? size = detail['ukuran'];
                            final String? color = detail['warna'];

                            String variation = '';
                            if (size != null && size.isNotEmpty) {
                              variation += size;
                            }
                            if (color != null && color.isNotEmpty) {
                              variation += (variation.isNotEmpty ? ' • ' : '') + color;
                            }

                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Container(
                                    width: 64,
                                    height: 64,
                                    color: Colors.grey.shade100,
                                    child: imgUrl.isNotEmpty
                                        ? Image.network(
                                            _formatImageUrl(imgUrl),
                                            fit: BoxFit.cover,
                                            errorBuilder: (c, e, s) => const Icon(Icons.image, color: Colors.grey),
                                          )
                                        : const Icon(Icons.image, color: Colors.grey),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        prodName,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87),
                                      ),
                                      if (variation.isNotEmpty) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          variation,
                                          style: TextStyle(color: Colors.grey.shade500, fontSize: 11),
                                        ),
                                      ],
                                      const SizedBox(height: 6),
                                      Text(
                                        "$qty x ${_formatRupiah(price)}",
                                        style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  _formatRupiah(qty * price),
                                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: themeColor),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        );
      },
    );
  }
}