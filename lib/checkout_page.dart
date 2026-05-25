import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:movr/services/profile_service.dart';
import 'package:movr/services/checkout_service.dart';
import 'models/address_model.dart';
import 'models/cart_model.dart'; // Import CartModel
import 'payment_pages.dart';
import 'services/language_service.dart';

class CheckoutPage extends StatefulWidget {
  final String productName;
  final String imageUrl;
  final int productPrice;
  final String? productSize;
  final int quantity;
  final List<CartItem>? cartItems; 
  final int? detailProdukId; // <-- BARU: Parameter detailProdukId untuk beli langsung

  const CheckoutPage({
    super.key,
    required this.productName,
    required this.imageUrl,
    required this.productPrice,
    this.productSize,
    this.quantity = 1,
    this.cartItems, // Opsional: Hanya terisi jika checkout dari halaman Cart
    this.detailProdukId, // <-- BARU
  });

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  bool _useInsurance = false;
  bool _useCoins = false;

  final int _insuranceFee = 2500;
  final int _appFee = 1000;
  final int _coinBalance = 15000;

  final Color bgColor = const Color(0xFFF9F8F5);
  // --- HANYA BARIS INI YANG DIUBAH (Warna Biru #63A2BB) ---
  final Color themeColor = const Color(0xFF63A2BB);

  final ProfileService _profileService = ProfileService();
  final CheckoutService _checkoutService = CheckoutService();
  
  List<Address> _savedAddresses = [];
  Address? _selectedAddress;
  bool _isLoadingAddress = true;
  bool _isLoadingOptions = true;
  String _userName = 'User MOVR';
  String _userPhone = '-';

  List<Map<String, dynamic>> _shippingOptions = [];
  Map<String, dynamic>? _selectedShipping;

  List<Map<String, dynamic>> _paymentMethods = [];
  Map<String, dynamic>? _selectedPayment;

  @override
  void initState() {
    super.initState();
    _fetchAddressData();
    _fetchCheckoutOptions();
  }

  Future<void> _fetchCheckoutOptions() async {
    try {
      final data = await _checkoutService.getCheckoutOptions();
      if (!mounted) return;
      setState(() {
        _shippingOptions = List<Map<String, dynamic>>.from(data['shipping']);
        _paymentMethods = List<Map<String, dynamic>>.from(data['payment']);
        if (_shippingOptions.isNotEmpty) _selectedShipping = _shippingOptions[0];
        if (_paymentMethods.isNotEmpty) _selectedPayment = _paymentMethods[0];
        _isLoadingOptions = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingOptions = false);
    }
  }



  Future<void> _fetchAddressData() async {
    try {
      final response = await _profileService.getProfile();
      final userData = response['user'];
      final List<dynamic> alamatData = userData?['addresses'] ?? [];

      if (userData != null) {
        _userName = userData['name'] ?? 'User MOVR';
        _userPhone = userData['phone'] ?? '-';
      }

      final parsedAddresses = alamatData
          .map<Address>(
            (a) => Address(
              id: a['alamat_id'] ?? a['id'],
              label: a['label'] ?? 'Alamat',
              name: a['nama_penerima'] ?? a['nama'] ?? _userName,
              phone: a['no_telepon'] ?? _userPhone,
              fullAddress: a['alamat_lengkap'] ?? a['detail_alamat'] ?? '',
              city: a['kota'] ?? '',
              province: a['provinsi'] ?? '',
              district: a['kecamatan'] ?? '',
              postalCode: a['kode_pos'] ?? '',
              latitude: a['latitude'] != null ? double.tryParse(a['latitude'].toString()) : null,
              longitude: a['longitude'] != null ? double.tryParse(a['longitude'].toString()) : null,
              isMain: (a['is_utama'] == 1 || a['is_utama'] == true),
            ),
          )
          .toList();

      if (!mounted) return;
      setState(() {
        _savedAddresses = parsedAddresses;
        if (_savedAddresses.isNotEmpty) {
          _selectedAddress = _savedAddresses.firstWhere(
            (addr) => addr.isMain,
            orElse: () => _savedAddresses[0],
          );
        }
        _isLoadingAddress = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingAddress = false);
    }
  }

  int get _shippingPrice => _selectedShipping?['price'] as int? ?? 0;

  int get _totalPayment {
    int total = widget.productPrice + _shippingPrice + _appFee;
    if (_useInsurance) total += _insuranceFee;
    if (_useCoins) total -= _coinBalance;
    return total < 0 ? 0 : total;
  }

  String _formatRupiah(int amount) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(amount);
  }

  Widget _buildModernCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: child,
    );
  }

  void _showAddressSelectionModal() {
    if (_savedAddresses.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Belum ada alamat.")));
      return;
    }
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppLocalizations.translate('delivery_address'),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _savedAddresses.length,
                  itemBuilder: (context, index) {
                    final address = _savedAddresses[index];
                    bool isSelected = _selectedAddress?.id == address.id;
                    return InkWell(
                      onTap: () {
                        setState(() => _selectedAddress = address);
                        Navigator.pop(context);
                      },
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: isSelected
                                ? themeColor // --- Diubah ke warna biru ---
                                : Colors.grey.shade200,
                            width: isSelected ? 2 : 1,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          color: isSelected
                              ? themeColor.withValues(
                                  alpha: 0.05,
                                ) // --- Diubah ke warna biru ---
                              : Colors.white,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              isSelected
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_off,
                              color: isSelected
                                  ? themeColor
                                  : Colors.grey, // --- Diubah ke warna biru ---
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    address.label,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    address.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: Colors.black87,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    "${address.fullAddress}, ${address.district}, ${address.city}, ${address.province} ${address.postalCode}",
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                      height: 1.4,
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
            ],
          ),
        );
      },
    );
  }

  void _showShippingSelectionModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppLocalizations.translate('shipping_method'),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 16),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    children: _shippingOptions.map((shipping) {
                      bool isSelected = _selectedShipping?['id'] == shipping['id'];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isSelected
                                ? themeColor
                                : Colors.transparent, // --- Diubah ke warna biru ---
                          ),
                          color: isSelected
                              ? themeColor.withValues(
                                  alpha: 0.05,
                                ) // --- Diubah ke warna biru ---
                              : Colors.grey.shade50,
                        ),
                        child: ListTile(
                          leading: Icon(
                            isSelected
                                ? Icons.radio_button_checked
                                : Icons.radio_button_off,
                            color: isSelected
                                ? themeColor
                                : Colors.grey, // --- Diubah ke warna biru ---
                          ),
                          title: Text(
                            shipping['name'],
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Text(
                            "Est: ${shipping['est']}",
                            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                          ),
                          trailing: Text(
                            _formatRupiah(shipping['price']),
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 14,
                            ),
                          ),
                          onTap: () {
                            setState(() => _selectedShipping = shipping);
                            Navigator.pop(context);
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showPaymentSelectionModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppLocalizations.translate('payment_method'),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _paymentMethods.length,
                  itemBuilder: (context, index) {
                    final payment = _paymentMethods[index];
                    bool isSelected =
                        _selectedPayment?['id'] == payment['id'];
                    bool isFirstOfType =
                        index == 0 ||
                        _paymentMethods[index - 1]['type'] != payment['type'];

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (isFirstOfType)
                          Padding(
                            padding: const EdgeInsets.only(
                              top: 16,
                              bottom: 8,
                              left: 4,
                            ),
                            child: Text(
                              payment['type'],
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.grey,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isSelected
                                  ? themeColor // --- Diubah ke warna biru ---
                                  : Colors.transparent,
                            ),
                            color: isSelected
                                ? themeColor.withValues(
                                    alpha: 0.05,
                                  ) // --- Diubah ke warna biru ---
                                : Colors.grey.shade50,
                          ),
                          child: ListTile(
                            leading: payment['logo_url'] != null
                                ? Image.network(payment['logo_url'], width: 30, height: 30, errorBuilder: (c,e,s) => const Icon(Icons.payment))
                                : Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: const BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.payment,
                                      color: themeColor,
                                      size: 18,
                                    ),
                                  ),
                            title: Text(
                              payment['name'],
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                            trailing: Icon(
                              isSelected
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_off,
                              color: isSelected
                                  ? themeColor
                                  : Colors.grey, // --- Diubah ke warna biru ---
                            ),
                            onTap: () {
                              setState(() => _selectedPayment = payment);
                              Navigator.pop(context);
                            },
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: Text(
          AppLocalizations.translate('checkout'),
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w900,
            fontSize: 18,
          ),
        ),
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
              child: const Icon(
                Icons.arrow_back,
                color: Colors.black,
                size: 18,
              ),
            ),
            onPressed: () => Navigator.pop(context),
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _sectionTitle(
                        AppLocalizations.translate('delivery_address'),
                        Icons.location_on_outlined,
                      ),
                      if (!_isLoadingAddress && _savedAddresses.isNotEmpty)
                        GestureDetector(
                          onTap: _showAddressSelectionModal,
                          child: Text(
                            AppLocalizations.translate('change'),
                            style: TextStyle(
                              color: themeColor, // --- Diubah ke warna biru ---
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_isLoadingAddress)
                    Center(
                      child: CircularProgressIndicator(
                        color: themeColor,
                      ), // --- Diubah ke warna biru ---
                    )
                  else if (_selectedAddress == null)
                    _buildModernCard(
                      child: Text(
                        AppLocalizations.translate('no_address_saved'),
                        style: const TextStyle(color: Colors.red, fontSize: 13),
                      ),
                    )
                  else
                    _buildModernCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: themeColor.withValues(
                                    alpha: 0.1,
                                  ), // --- Diubah ke warna biru ---
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.location_on,
                                  color:
                                      themeColor, // --- Diubah ke warna biru ---
                                  size: 16,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _selectedAddress!.label,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _selectedAddress!.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "${_selectedAddress!.fullAddress}, ${_selectedAddress!.district}, ${_selectedAddress!.city}, ${_selectedAddress!.province} ${_selectedAddress!.postalCode}",
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _userPhone,
                            style: TextStyle(
                              color: Colors.grey[500],
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 24),
                  _sectionTitle(AppLocalizations.translate('order_summary'), Icons.shopping_bag_outlined),
                  const SizedBox(height: 12),

                  // --- PERBAIKAN: LOGIKA TAMPILAN MULTI-PRODUK ---
                  _buildModernCard(
                    child:
                        widget.cartItems != null && widget.cartItems!.isNotEmpty
                        // JIKA CHECKOUT DARI CART (MULTI PRODUK)
                        ? Column(
                            children: widget.cartItems!.map((item) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12.0),
                                child: Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(16),
                                      child: Container(
                                        color: bgColor,
                                        child: Image.network(
                                          item.product.image,
                                          width: 60,
                                          height: 60,
                                          fit: BoxFit.cover,
                                          errorBuilder: (ctx, error, stack) =>
                                              Container(
                                                color: Colors.grey[200],
                                                width: 60,
                                                height: 60,
                                                child: const Icon(
                                                  Icons.broken_image,
                                                  color: Colors.grey,
                                                ),
                                              ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.product.name,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 13,
                                            ),
                                          ),
                                          if (item.size.isNotEmpty || item.color.isNotEmpty) ...[
                                            const SizedBox(height: 4),
                                            Row(
                                              children: [
                                                if (item.size.isNotEmpty)
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                    decoration: BoxDecoration(
                                                      color: Colors.grey.shade100,
                                                      borderRadius: BorderRadius.circular(4),
                                                    ),
                                                    child: Text(
                                                      '${AppLocalizations.translate('size')}: ${item.size}',
                                                      style: TextStyle(
                                                        color: Colors.grey.shade600,
                                                        fontSize: 10,
                                                        fontWeight: FontWeight.w600,
                                                      ),
                                                    ),
                                                  ),
                                                if (item.size.isNotEmpty && item.color.isNotEmpty)
                                                  const SizedBox(width: 6),
                                                if (item.color.isNotEmpty)
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                    decoration: BoxDecoration(
                                                      color: Colors.grey.shade100,
                                                      borderRadius: BorderRadius.circular(4),
                                                    ),
                                                    child: Text(
                                                      '${AppLocalizations.translate('color')}: ${item.color}',
                                                      style: TextStyle(
                                                        color: Colors.grey.shade600,
                                                        fontSize: 10,
                                                        fontWeight: FontWeight.w600,
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ],
                                          const SizedBox(height: 8),
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    _formatRupiah(
                                                      item.price.toInt(),
                                                    ),
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      color: Colors.grey.shade500,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    _formatRupiah(
                                                      item.subTotal.toInt(),
                                                    ),
                                                    style: TextStyle(
                                                      fontWeight: FontWeight.w900,
                                                      fontSize: 14,
                                                      color: themeColor,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 2,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: bgColor,
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                                child: Text(
                                                  'x${item.quantity}',
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          )
                        // JIKA CHECKOUT LANGSUNG DARI DETAIL PRODUK (SINGLE PRODUK)
                        : Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: Container(
                                  color: bgColor,
                                  child: Image.network(
                                    widget.imageUrl,
                                    width: 75,
                                    height: 75,
                                    fit: BoxFit.cover,
                                    errorBuilder: (ctx, error, stack) =>
                                        Container(
                                          color: Colors.grey[200],
                                          width: 75,
                                          height: 75,
                                          child: const Icon(
                                            Icons.broken_image,
                                            color: Colors.grey,
                                          ),
                                        ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      widget.productName,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      '${AppLocalizations.translate('variation')}: ${widget.productSize ?? AppLocalizations.translate('standard')}',
                                      style: TextStyle(
                                        color: Colors.grey[500],
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          _formatRupiah(widget.productPrice),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w900,
                                            fontSize: 15,
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: bgColor,
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                          child: Text(
                                            'x${widget.quantity}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                  ),

                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _sectionTitle(AppLocalizations.translate('shipping'), Icons.local_shipping_outlined),
                      GestureDetector(
                        onTap: _showShippingSelectionModal,
                        child: Text(
                          AppLocalizations.translate('change'),
                          style: TextStyle(
                            color: themeColor, // --- Diubah ke warna biru ---
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildModernCard(
                    child: _isLoadingOptions
                        ? const Center(child: CircularProgressIndicator())
                        : _selectedShipping == null
                            ? Text(AppLocalizations.translate('no_shipping_methods'))
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      if (_selectedShipping!['logo_url'] != null) ...[
                                        Image.network(_selectedShipping!['logo_url'], width: 30, height: 30, errorBuilder: (c,e,s) => const Icon(Icons.local_shipping_outlined)),
                                        const SizedBox(width: 12),
                                      ],
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _selectedShipping!['name'],
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 14,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            "Est: ${_selectedShipping!['est']}",
                                            style: TextStyle(
                                              color: Colors.grey[500],
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  Text(
                                    _formatRupiah(_selectedShipping!['price']),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 15,
                                    ),
                                  ),
                                ],
                              ),
                  ),

                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _sectionTitle(AppLocalizations.translate('payment_method'), Icons.payment_outlined),
                      GestureDetector(
                        onTap: _showPaymentSelectionModal,
                        child: Text(
                          AppLocalizations.translate('change'),
                          style: TextStyle(
                            color: themeColor, // --- Diubah ke warna biru ---
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildModernCard(
                    child: _isLoadingOptions
                        ? const Center(child: CircularProgressIndicator())
                        : _selectedPayment == null
                            ? Text(AppLocalizations.translate('no_payment_methods'))
                            : Row(
                                children: [
                                  if (_selectedPayment!['logo_url'] != null) ...[
                                    Image.network(_selectedPayment!['logo_url'], width: 30, height: 30, errorBuilder: (c,e,s) => const Icon(Icons.payment_outlined)),
                                    const SizedBox(width: 12),
                                  ] else
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: themeColor.withValues(alpha: 0.1),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        Icons.payment,
                                        color: themeColor,
                                        size: 16,
                                      ),
                                    ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _selectedPayment!['name'],
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 14,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          _selectedPayment!['type'],
                                          style: TextStyle(
                                            color: Colors.grey[500],
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                  ),

                  const SizedBox(height: 24),
                  _buildModernCard(
                    child: Column(
                      children: [
                        _buildSwitchOption(
                          AppLocalizations.translate('shipping_insurance'),
                          _insuranceFee,
                          _useInsurance,
                          (val) => setState(() => _useInsurance = val),
                        ),
                        const Divider(height: 24),
                        _buildSwitchOption(
                          AppLocalizations.translate('redeem_movr_coins'),
                          -_coinBalance,
                          _useCoins,
                          (val) => setState(() => _useCoins = val),
                          isDiscount: true,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),
                  Text(
                    AppLocalizations.translate('payment_details'),
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                  ),
                  const SizedBox(height: 16),
                  _buildModernCard(
                    child: Column(
                      children: [
                        _summaryRow(AppLocalizations.translate('subtotal'), widget.productPrice),
                        _summaryRow(AppLocalizations.translate('shipping'), _shippingPrice),
                        _summaryRow(AppLocalizations.translate('service_fee'), _appFee),
                        if (_useInsurance)
                          _summaryRow(AppLocalizations.translate('insurance'), _insuranceFee),
                        if (_useCoins)
                          _summaryRow(
                            AppLocalizations.translate('coins_discount'),
                            -_coinBalance,
                            isDiscount: true,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: bgColor,
              border: Border(top: BorderSide(color: Colors.grey.shade200)),
            ),
            child: SafeArea(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        AppLocalizations.translate('total_payment'),
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        _formatRupiah(_totalPayment),
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: Colors.black,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(
                    height: 55,
                    width: 160,
                    child: ElevatedButton(
                      onPressed: (_selectedAddress == null || _selectedPayment == null)
                          ? null
                          : () async {
                              // Show Loading
                              showDialog(
                                context: context,
                                barrierDismissible: false,
                                builder: (context) => const Center(
                                  child: CircularProgressIndicator(),
                                ),
                              );

                              try {
                                final response = await _checkoutService.processCheckout(
                                  alamatId: _selectedAddress!.id!,
                                  ekspedisiId: _selectedShipping!['id'],
                                  metodeId: _selectedPayment!['id'],
                                  cartIds: widget.cartItems?.map((e) => e.id).toList(),
                                  detailProdukId: widget.detailProdukId,
                                  jumlah: widget.quantity,
                                );

                                if (!mounted) return;
                                Navigator.pop(context); // Close loading dialog

                                if (response['success'] == true) {
                                  final txData = response['data'];
                                  final String orderId = txData['kode_transaksi'] ?? '';
                                  final int totalAmount = txData['total_harga'] ?? _totalPayment;
                                  final dynamic paymentAccount = txData['akun_pembayaran'];
                                  final String bankName = txData['metode_pembayaran']?['metode'] ?? _selectedPayment!['name'] ?? '';
                                  final String type = txData['metode_pembayaran']?['jenis']?.toString().toLowerCase() ?? _selectedPayment!['type']?.toString().toLowerCase() ?? '';
                                  
                                  final int subtotalVal = widget.productPrice;
                                  final int shippingVal = _shippingPrice;
                                  final String? expiredAtVal = txData['pembayaran']?['expired_at'];
                                  final int? kodeUnikVal = txData['pembayaran']?['kode_unik'];

                                  if (type == 'qris') {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => QrisPaymentPage(
                                          totalAmount: totalAmount,
                                          orderId: orderId,
                                          subtotal: subtotalVal,
                                          shipping: shippingVal,
                                          expiredAt: expiredAtVal,
                                        ),
                                      ),
                                    );
                                  } else {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => VaPaymentPage(
                                          bankName: bankName,
                                          totalAmount: totalAmount,
                                          orderId: orderId,
                                          accountNumber: paymentAccount?['nomor_akun'] ?? '-',
                                          accountName: paymentAccount?['nama_akun'] ?? '-',
                                          subtotal: subtotalVal,
                                          shipping: shippingVal,
                                          paymentType: type,
                                          expiredAt: expiredAtVal,
                                          kodeUnik: kodeUnikVal,
                                        ),
                                      ),
                                    );
                                  }
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(response['message'] ?? 'Gagal membuat pesanan')),
                                  );
                                }
                              } catch (e) {
                                if (mounted) {
                                  Navigator.pop(context); // Close loading dialog
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Terjadi kesalahan: $e')),
                                  );
                                }
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            themeColor, // --- Diubah ke warna biru ---
                        disabledBackgroundColor: Colors.grey.shade300,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        AppLocalizations.translate('place_order'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title, IconData icon) => Row(
    children: [
      Icon(icon, size: 18, color: Colors.black87),
      const SizedBox(width: 8),
      Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
      ),
    ],
  );

  Widget _buildSwitchOption(
    String title,
    int amount,
    bool value,
    Function(bool) onChanged, {
    bool isDiscount = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              isDiscount
                  ? "-${_formatRupiah(amount.abs())}"
                  : _formatRupiah(amount),
              style: TextStyle(
                fontSize: 12,
                color: isDiscount ? Colors.green : Colors.grey[600],
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        Switch(
          value: value,
          onChanged: onChanged,
          activeColor: Colors.white,
          activeTrackColor: themeColor, // --- Diubah ke warna biru ---
          inactiveThumbColor: Colors.white,
          inactiveTrackColor: Colors.grey.shade300,
        ),
      ],
    );
  }

  Widget _summaryRow(String title, int amount, {bool isDiscount = false}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              _formatRupiah(amount),
              style: TextStyle(
                fontWeight: FontWeight.w900,
                color: isDiscount ? Colors.green : Colors.black,
                fontSize: 14,
              ),
            ),
          ],
        ),
      );
}
