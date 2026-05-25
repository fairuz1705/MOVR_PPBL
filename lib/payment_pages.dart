import 'dart:io';
import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'services/profile_service.dart';
import 'services/checkout_service.dart';

// --- FUNGSI GLOBAL UNTUK MENAMPILKAN DIALOG RATING TOKO ---
void showStoreRatingDialog(BuildContext context) {
  final ProfileService profileService = ProfileService();
  int selectedRating = 5;
  TextEditingController reviewController = TextEditingController();
  final Color themeColor = const Color(0xFF63A2BB);

  showDialog(
    context: context,
    barrierDismissible:
        false, // User tidak bisa asal klik di luar kotak untuk menutup (harus pilih aksi)
    builder: (context) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Column(
          children: [
            Icon(Icons.stars, color: themeColor, size: 50),
            const SizedBox(height: 16),
            const Text(
              "Beri Rating Toko",
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "Bagaimana pengalaman Anda belanja di MOVR?",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 13),
            ),
            const SizedBox(height: 20),
            // Bintang Interaktif
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                5,
                (index) => IconButton(
                  icon: Icon(
                    index < selectedRating ? Icons.star : Icons.star_border,
                    color: Colors.amber,
                    size: 36,
                  ),
                  onPressed: () =>
                      setDialogState(() => selectedRating = index + 1),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Input Review/Ulasan
            TextField(
              controller: reviewController,
              maxLines: 2,
              decoration: InputDecoration(
                hintText: "Tulis masukan Anda (opsional)...",
                hintStyle: const TextStyle(fontSize: 12),
                filled: true,
                fillColor: Colors.grey.shade100,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              // Jika tekan "Nanti Saja", langsung kembali ke Home
              Navigator.popUntil(context, (route) => route.isFirst);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    "Pembayaran Berhasil! Pesanan sedang diproses.",
                  ),
                ),
              );
            },
            child: Text(
              "Nanti Saja",
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              // Kirim Rating ke API Laravel
              await profileService.postStoreRating(
                selectedRating,
                reviewController.text,
              );
              if (!context.mounted) return;

              // Kembali ke Home setelah berhasil
              Navigator.popUntil(context, (route) => route.isFirst);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text("Terima kasih atas penilaian Anda!"),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: themeColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
            child: const Text(
              "Kirim Rating",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

// --- HALAMAN PEMBAYARAN QRIS ---
class QrisPaymentPage extends StatefulWidget {
  final int totalAmount;
  final String orderId;
  final int subtotal;
  final int shipping;
  final String? expiredAt;

  const QrisPaymentPage({
    super.key,
    required this.totalAmount,
    required this.orderId,
    required this.subtotal,
    required this.shipping,
    this.expiredAt,
  });

  @override
  State<QrisPaymentPage> createState() => _QrisPaymentPageState();
}

class _QrisPaymentPageState extends State<QrisPaymentPage> {
  final Color themeColor = const Color(0xFF63A2BB);
  final Color bgColor = const Color(0xFFF9F8F5);
  Timer? _countdownTimer;
  String _countdownText = "00:00:00";
  String _expiryDateText = "-";

  String _formatRupiah(int amount) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(amount);
  }

  @override
  void initState() {
    super.initState();
    _initTimer();
  }

  void _initTimer() {
    DateTime? expiryTime;
    if (widget.expiredAt != null) {
      try {
        expiryTime = DateTime.parse(widget.expiredAt!).toLocal();
      } catch (e) {
        debugPrint("Error parsing expiry: $e");
      }
    }
    expiryTime ??= DateTime.now().add(const Duration(hours: 24));
    
    final String formattedDate = DateFormat('dd MMM yyyy, HH:mm').format(expiryTime);
    _expiryDateText = "$formattedDate WIB";

    _startTimer(expiryTime);
  }

  void _startTimer(DateTime expiry) {
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      final duration = expiry.difference(DateTime.now());
      if (duration.isNegative) {
        setState(() {
          _countdownText = "00:00:00";
          timer.cancel();
        });
      } else {
        final hours = duration.inHours.toString().padLeft(2, '0');
        final minutes = (duration.inMinutes % 60).toString().padLeft(2, '0');
        final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
        setState(() {
          _countdownText = "$hours:$minutes:$seconds";
        });
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        centerTitle: true,
        leading: Padding(
          padding: const EdgeInsets.only(left: 8.0),
          child: IconButton(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: const Icon(Icons.arrow_back, color: Colors.black, size: 18),
            ),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        title: const Text(
          'Pembayaran QRIS',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 18),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Total yang harus dibayar Box
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: themeColor,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: themeColor.withOpacity(0.2),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  )
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Total yang harus dibayar",
                    style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatRupiah(widget.totalAmount),
                    style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 2. Kode Transaksi & Countdown Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "KODE TRANSAKSI",
                            style: TextStyle(color: Colors.grey.shade400, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.orderId,
                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Colors.black87),
                          ),
                        ],
                      ),
                      TextButton(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: widget.orderId));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Kode transaksi disalin!'), duration: Duration(seconds: 1)),
                          );
                        },
                        child: Text("Salin", style: TextStyle(color: themeColor, fontWeight: FontWeight.bold, fontSize: 14)),
                      )
                    ],
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12.0),
                    child: Divider(height: 1, thickness: 1, color: Color(0xFFF2F2F2)),
                  ),
                  Text(
                    "BATAS WAKTU PEMBAYARAN",
                    style: TextStyle(color: Colors.grey.shade400, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _countdownText,
                    style: const TextStyle(color: Colors.redAccent, fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: 1),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _expiryDateText,
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 3. Scan QR Code Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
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
                children: [
                  const Text(
                    "Scan QR Code di bawah ini",
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: 220,
                    height: 220,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade200, width: 2),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.network(
                        'https://api.qrserver.com/v1/create-qr-code/?size=320x320&format=png&margin=10&data=' + Uri.encodeComponent(widget.orderId),
                        fit: BoxFit.cover,
                        errorBuilder: (c, e, s) => Container(
                          color: Colors.grey.shade100,
                          child: const Icon(Icons.qr_code, size: 60, color: Colors.grey),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: themeColor.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: themeColor.withOpacity(0.15)),
                    ),
                    child: Text(
                      "Pindai kode QRIS di atas dengan aplikasi e-wallet Anda untuk memproses pembayaran.",
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey.shade700, fontSize: 12, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 4. Ringkasan Pesanan Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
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
                  const Text(
                    "Ringkasan Pesanan",
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("Subtotal Produk", style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                      Text(_formatRupiah(widget.subtotal), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("Ongkos Kirim", style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                      Text(_formatRupiah(widget.shipping), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87)),
                    ],
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12.0),
                    child: Divider(height: 1, thickness: 1, color: Color(0xFFF2F2F2)),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Total Belanja", style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: Colors.black87)),
                      Text(
                        _formatRupiah(widget.totalAmount),
                        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: themeColor),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // 5. Button Cek Status Pembayaran
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: () async {
                  showDialog(
                    context: context,
                    barrierDismissible: false,
                    builder: (context) => const Center(
                      child: CircularProgressIndicator(),
                    ),
                  );

                  try {
                    final result = await CheckoutService().confirmPayment(widget.orderId);
                    if (context.mounted) {
                      Navigator.pop(context); // Close loading dialog
                      if (result['success'] == true) {
                        showStoreRatingDialog(context);
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              result['message'] ?? 'Konfirmasi gagal',
                            ),
                          ),
                        );
                      }
                    }
                  } catch (e) {
                    if (context.mounted) {
                      Navigator.pop(context); // Close loading dialog
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Terjadi kesalahan: $e')),
                      );
                    }
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                child: const Text(
                  "Cek Status Pembayaran",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Center(
              child: Text(
                "Klik untuk menyelesaikan pembayaran dan lanjut ke tracking.",
                style: TextStyle(color: Colors.grey, fontSize: 11),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

// --- HALAMAN PEMBAYARAN VIRTUAL ACCOUNT / TRANSFER / E-WALLET ---
class VaPaymentPage extends StatefulWidget {
  final int totalAmount;
  final String orderId;
  final String bankName;
  final String accountNumber;
  final String accountName;
  final int subtotal;
  final int shipping;
  final String paymentType;
  final String? expiredAt;
  final int? kodeUnik;

  const VaPaymentPage({
    super.key,
    required this.totalAmount,
    required this.orderId,
    required this.bankName,
    required this.accountNumber,
    required this.accountName,
    required this.subtotal,
    required this.shipping,
    required this.paymentType,
    this.expiredAt,
    this.kodeUnik,
  });

  @override
  State<VaPaymentPage> createState() => _VaPaymentPageState();
}

class _VaPaymentPageState extends State<VaPaymentPage> {
  final Color themeColor = const Color(0xFF63A2BB);
  final Color bgColor = const Color(0xFFF9F8F5);
  File? _proofImage;
  final ImagePicker _picker = ImagePicker();
  Timer? _countdownTimer;
  String _countdownText = "00:00:00";
  String _expiryDateText = "-";

  String _formatRupiah(int amount) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(amount);
  }

  @override
  void initState() {
    super.initState();
    _initTimer();
  }

  void _initTimer() {
    DateTime? expiryTime;
    if (widget.expiredAt != null) {
      try {
        expiryTime = DateTime.parse(widget.expiredAt!).toLocal();
      } catch (e) {
        debugPrint("Error parsing expiry: $e");
      }
    }
    expiryTime ??= DateTime.now().add(const Duration(hours: 24));
    
    final String formattedDate = DateFormat('dd MMM yyyy, HH:mm').format(expiryTime);
    _expiryDateText = "$formattedDate WIB";

    _startTimer(expiryTime);
  }

  void _startTimer(DateTime expiry) {
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      final duration = expiry.difference(DateTime.now());
      if (duration.isNegative) {
        setState(() {
          _countdownText = "00:00:00";
          timer.cancel();
        });
      } else {
        final hours = duration.inHours.toString().padLeft(2, '0');
        final minutes = (duration.inMinutes % 60).toString().padLeft(2, '0');
        final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
        setState(() {
          _countdownText = "$hours:$minutes:$seconds";
        });
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (!mounted) return;
      if (image != null) {
        setState(() {
          _proofImage = File(image.path);
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memilih gambar: $e')),
      );
    }
  }

  Future<void> _submitProof() async {
    if (_proofImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Silakan pilih foto bukti pembayaran terlebih dahulu.')),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(),
      ),
    );

    try {
      final result = await CheckoutService().uploadPaymentProof(
        widget.orderId,
        _proofImage!.path,
      );
      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        if (result['success'] == true) {
          showStoreRatingDialog(context);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                result['message'] ?? 'Gagal mengunggah bukti pembayaran',
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // Close loading
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Terjadi kesalahan: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isEwallet = widget.paymentType == 'ewallet' || widget.paymentType == 'e-wallet';
    
    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        centerTitle: true,
        leading: Padding(
          padding: const EdgeInsets.only(left: 8.0),
          child: IconButton(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: const Icon(Icons.arrow_back, color: Colors.black, size: 18),
            ),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        title: Text(
          isEwallet ? 'E-Wallet Transfer' : 'Transfer Bank',
          style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 18),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Total yang harus dibayar Box
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: themeColor,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: themeColor.withOpacity(0.2),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  )
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Total yang harus dibayar",
                    style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatRupiah(widget.totalAmount),
                    style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 2. Kode Transaksi & Countdown Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "KODE TRANSAKSI",
                            style: TextStyle(color: Colors.grey.shade400, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.orderId,
                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Colors.black87),
                          ),
                        ],
                      ),
                      TextButton(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: widget.orderId));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Kode transaksi disalin!'), duration: Duration(seconds: 1)),
                          );
                        },
                        child: Text("Salin", style: TextStyle(color: themeColor, fontWeight: FontWeight.bold, fontSize: 14)),
                      )
                    ],
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12.0),
                    child: Divider(height: 1, thickness: 1, color: Color(0xFFF2F2F2)),
                  ),
                  Text(
                    "BATAS WAKTU PEMBAYARAN",
                    style: TextStyle(color: Colors.grey.shade400, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _countdownText,
                    style: const TextStyle(color: Colors.redAccent, fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: 1),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _expiryDateText,
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 3. Instruksi Pembayaran Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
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
                  Text(
                    "Instruksi Pembayaran — ${widget.bankName}",
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isEwallet 
                        ? "Silakan transfer menggunakan ${widget.bankName} ke nomor berikut:"
                        : "Silakan transfer tepat sesuai nominal di atas ke rekening berikut:",
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13, height: 1.4),
                  ),
                  const SizedBox(height: 16),
                  
                  // Detail Rekening Box
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFB),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isEwallet ? "Provider / Bank" : "Bank Tujuan",
                          style: TextStyle(color: Colors.grey.shade400, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.bankName,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          isEwallet ? "Nomor Tujuan / HP" : "Nomor Rekening",
                          style: TextStyle(color: Colors.grey.shade400, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              widget.accountNumber,
                              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: Colors.black, letterSpacing: 1),
                            ),
                            TextButton(
                              onPressed: () {
                                Clipboard.setData(ClipboardData(text: widget.accountNumber));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      isEwallet ? 'Nomor HP disalin!' : 'Nomor rekening disalin!',
                                    ),
                                    duration: const Duration(seconds: 1)
                                  ),
                                );
                              },
                              child: Text("Salin", style: TextStyle(color: themeColor, fontWeight: FontWeight.bold, fontSize: 13)),
                            )
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          widget.accountName,
                          style: TextStyle(color: Colors.grey.shade500, fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: themeColor.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: themeColor.withOpacity(0.15)),
                    ),
                    child: Text(
                      "Pastikan nominal transfer sesuai agar verifikasi otomatis berjalan lancar.",
                      style: TextStyle(color: Colors.grey.shade700, fontSize: 11, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 4. Ringkasan Pesanan Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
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
                  const Text(
                    "Ringkasan Pesanan",
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("Subtotal Produk", style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                      Text(_formatRupiah(widget.subtotal), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("Ongkos Kirim", style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                      Text(_formatRupiah(widget.shipping), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87)),
                    ],
                  ),
                  if (widget.kodeUnik != null && widget.kodeUnik! > 0) ...[
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("Kode Unik", style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                        Text(_formatRupiah(widget.kodeUnik!), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87)),
                      ],
                    ),
                  ],
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12.0),
                    child: Divider(height: 1, thickness: 1, color: Color(0xFFF2F2F2)),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Total Belanja", style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: Colors.black87)),
                      Text(
                        _formatRupiah(widget.totalAmount),
                        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: themeColor),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 5. Bukti Pembayaran Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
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
                  const Text(
                    "Unggah Bukti Pembayaran",
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Silakan upload bukti pembayaran Anda untuk verifikasi.",
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  GestureDetector(
                    onTap: _pickImage,
                    child: Container(
                      width: double.infinity,
                      height: 160,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFB),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.grey.shade200, width: 1.5),
                      ),
                      child: _proofImage == null
                          ? Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: themeColor.withOpacity(0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(Icons.add_photo_alternate, color: themeColor, size: 28),
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  "Klik untuk memilih file bukti transfer",
                                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  "Format JPG, JPEG, PNG. Maksimal 2MB.",
                                  style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                                ),
                              ],
                            )
                          : ClipRRect(
                              borderRadius: BorderRadius.circular(18),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.file(_proofImage!, fit: BoxFit.cover),
                                  Positioned(
                                    top: 10,
                                    right: 10,
                                    child: CircleAvatar(
                                      backgroundColor: Colors.black.withOpacity(0.6),
                                      radius: 18,
                                      child: IconButton(
                                        icon: const Icon(Icons.edit, color: Colors.white, size: 16),
                                        onPressed: _pickImage,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // 6. Button Konfirmasi Pembayaran
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: _submitProof,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                child: const Text(
                  "Konfirmasi Pembayaran",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Center(
              child: Text(
                "Klik untuk menyelesaikan pembayaran dan lanjut ke tracking.",
                style: TextStyle(color: Colors.grey, fontSize: 11),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
