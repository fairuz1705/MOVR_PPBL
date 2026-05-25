import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'models/product_model.dart';
import 'checkout_page.dart';
import 'cart_page.dart';
import 'product_card.dart';
import 'services/cart_service.dart';
import 'services/product_service.dart'; // <-- MENGGUNAKAN SERVICE MILIKMU
import 'services/wishlist_service.dart';
import 'product_reviews_page.dart';
import 'services/language_service.dart';

class ProductDetailPage extends StatefulWidget {
  final Product product;
  const ProductDetailPage({super.key, required this.product});

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  Map<String, dynamic>? _selectedDetail;
  int _quantity = 1;
  double _rating = 5.0;
  int _reviewsCount = 0;

  final CartService _cartService = CartService();
  final ProductService _productService = ProductService();
  final WishlistService _wishlistService = WishlistService();
  final Map<int, bool> _favoriteStatus = {};

  @override
  void initState() {
    super.initState();
    if (widget.product.details.isNotEmpty) {
      _selectedDetail = widget.product.details.first;
    }
    _fetchReviewsSummary();
    _loadWishlistStatuses();
  }

  Future<void> _loadWishlistStatuses() async {
    try {
      final wishlistItems = await _wishlistService.getWishlist();
      if (!mounted) return;
      setState(() {
        for (var item in wishlistItems) {
          final prod = item['product'];
          if (prod != null && prod['id'] != null) {
            final int id = int.tryParse(prod['id'].toString()) ?? 0;
            if (id != 0) {
              _favoriteStatus[id] = true;
            }
          }
        }
      });
    } catch (e) {
      debugPrint("Error loading wishlist items in detail page: $e");
    }
  }

  Future<void> _fetchReviewsSummary() async {
    try {
      String baseUrl;
      if (kIsWeb) {
        baseUrl = "http://127.0.0.1:8000/api/v1";
      } else {
        if (Platform.isAndroid) {
          baseUrl = "http://10.0.2.2:8000/api/v1";
        } else if (Platform.isIOS) {
          baseUrl = "http://127.0.0.1:8000/api/v1";
        } else {
          baseUrl = "http://192.168.1.5:8000/api/v1";
        }
      }

      final response = await http.get(
        Uri.parse('$baseUrl/products/${widget.product.id}/reviews'),
        headers: {'Accept': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (mounted) {
          setState(() {
            _rating = double.tryParse(data['average_rating']?.toString() ?? '5.0') ?? 5.0;
            _reviewsCount = int.tryParse(data['total_reviews']?.toString() ?? '0') ?? 0;
          });
        }
      }
    } catch (e) {
      debugPrint("Error loading reviews summary: $e");
    }
  }

  final Color bgColor = const Color(0xFFF9F8F5);
  final Color themeColor = const Color(0xFF63A2BB);

  String formatRupiah(double price) {
    double finalPrice = price < 1000 ? price * 15000 : price;
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(finalPrice);
  }

  void _incrementQuantity() {
    if (_selectedDetail != null && _quantity < (_selectedDetail!['stock'] as int)) {
      setState(() => _quantity++);
    }
  }

  void _decrementQuantity() {
    if (_quantity > 1) setState(() => _quantity--);
  }

  Future<void> _handleAddToCart() async {
    try {
      final detailId = _selectedDetail != null
          ? int.tryParse(_selectedDetail!['detail_id']?.toString() ?? '')
          : null;
      await _cartService.addToCart(
        widget.product.id,
        _quantity,
        detailProdukId: detailId,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '$_quantity ${AppLocalizations.translate('added_to_cart')}',
          ),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${AppLocalizations.translate('failed_to_add_cart')}: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildRatingStars(double rating, {double iconSize = 16}) {
    int fullStars = rating.floor();
    bool hasHalfStar = (rating - fullStars) >= 0.5;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        if (index < fullStars) {
          return Icon(Icons.star, color: Colors.amber, size: iconSize);
        } else if (index == fullStars && hasHalfStar) {
          return Icon(Icons.star_half, color: Colors.amber, size: iconSize);
        } else {
          return Icon(Icons.star_border, color: Colors.amber, size: iconSize);
        }
      }),
    );
  }

  Future<void> _handleRecommendedAddToCart(Product product) async {
    try {
      await _cartService.addToCart(product.id, 1);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${product.title} ditambah ke keranjang'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menambah ke keranjang: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // --- WIDGET KARTU PRODUK REKOMENDASI DARI API ---
  Widget _buildRecommendedProduct(Product product) {
    return ProductCard(
      product: product,
      imageUrl: product.image,
      title: product.title,
      price: formatRupiah(product.price),
      isFavorite: _favoriteStatus[product.id] ?? false,
      onFavoritePressed: (isFav) async {
        setState(() => _favoriteStatus[product.id] = isFav);
        try {
          if (isFav) {
            await _wishlistService.addToWishlist(product.id);
          } else {
            await _wishlistService.removeFromWishlist(product.id);
          }
        } catch (e) {
          if (!mounted) return;
          setState(() => _favoriteStatus[product.id] = !isFav);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal update wishlist: $e')),
          );
        }
      },
      onCartPressed: () => _handleRecommendedAddToCart(product),
      onCheckoutPressed: () {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => ProductDetailPage(product: product),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    double dummyRating = _rating;
    int dummyReviews = _reviewsCount;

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
              child: const Icon(
                Icons.arrow_back,
                color: Colors.black,
                size: 18,
              ),
            ),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        title: const Text(
          'Details',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined, color: Colors.black),
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.favorite_border, color: Colors.black),
            onPressed: () {},
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: IconButton(
              icon: const Icon(
                Icons.shopping_bag_outlined,
                color: Colors.black,
              ),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const CartPage()),
              ),
            ),
          ),
        ],
      ),

      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(30),
                        child: Container(
                          height: 380,
                          width: double.infinity,
                          color: Colors.white,
                          child: Image.network(
                            widget.product.image,
                            fit: BoxFit.cover,
                            errorBuilder: (c, e, s) => const Icon(Icons.error),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.only(top: 16, left: 16),
                          decoration: BoxDecoration(
                            color: bgColor,
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(40),
                            ),
                          ),
                          child: Row(
                            children: [
                              GestureDetector(
                                onTap: _handleAddToCart,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(30),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.05,
                                        ),
                                        blurRadius: 10,
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                          color: themeColor,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.shopping_bag_outlined,
                                          color: Colors.white,
                                          size: 16,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        AppLocalizations.translate('add_to_cart'),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 16,
                                ),
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: Colors.grey.shade300,
                                  ),
                                  borderRadius: BorderRadius.circular(30),
                                ),
                                child: Text(
                                  _selectedDetail != null
                                      ? formatRupiah(double.tryParse(_selectedDetail!['price'].toString()) ?? widget.product.price)
                                      : formatRupiah(widget.product.price),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    widget.product.title,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Authentic preloved sportswear by MOVR.',
                    style: TextStyle(color: Colors.grey, fontSize: 14),
                  ),
                  const SizedBox(height: 12),

                  GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            ProductReviewsPage(product: widget.product),
                      ),
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildRatingStars(dummyRating, iconSize: 16),
                          const SizedBox(width: 8),
                          Text(
                            "$dummyRating ($dummyReviews ${AppLocalizations.translate('reviews')})",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              color: themeColor,
                              decoration: TextDecoration.underline,
                              decorationColor: themeColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),
                  if (widget.product.details.isEmpty)
                    Text(AppLocalizations.translate('no_variants'), style: const TextStyle(color: Colors.red))
                  else
                    Wrap(
                      spacing: 12,
                      children: widget.product.details.map((detail) {
                        bool isSelected = _selectedDetail == detail;
                        String size = detail['size'] ?? '-';
                        int stock = detail['stock'] ?? 0;
                        return ChoiceChip(
                          showCheckmark: false,
                          label: Text(
                            "$size (${AppLocalizations.translate('stock')}: $stock)",
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          selected: isSelected,
                          selectedColor: themeColor,
                          backgroundColor: stock > 0 ? Colors.white : Colors.grey.shade200,
                          labelStyle: TextStyle(
                            color: isSelected ? Colors.white : (stock > 0 ? Colors.black : Colors.grey),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                            side: const BorderSide(color: Colors.transparent),
                          ),
                          elevation: isSelected ? 8 : 0,
                          shadowColor: isSelected
                              ? themeColor.withValues(alpha: 0.3)
                              : Colors.transparent,
                          onSelected: stock > 0
                              ? (val) {
                                  if (val) {
                                    setState(() {
                                      _selectedDetail = detail;
                                      _quantity = 1;
                                    });
                                  }
                                }
                              : null,
                        );
                      }).toList(),
                    ),
                  const SizedBox(height: 24),
                  Text(
                    AppLocalizations.translate('description'),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.product.description,
                    style: TextStyle(
                      color: Colors.grey[600],
                      height: 1.5,
                      fontSize: 14,
                    ),
                  ),

                  const SizedBox(height: 40),
                  Text(
                    AppLocalizations.translate('you_might_also_like'),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),

                  // --- REKOMENDASI PRODUK MENGGUNAKAN SERVICE MILIKMU ---
                  FutureBuilder<List<Product>>(
                    // Memanggil getAllProducts dari product_service.dart
                    future: _productService.getAllProducts(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState ==
                          ConnectionState.waiting) {
                        return const Center(
                          child: CircularProgressIndicator(),
                        );
                      } else if (snapshot.hasError ||
                          !snapshot.hasData ||
                          snapshot.data!.isEmpty) {
                        return Center(
                          child: Text(AppLocalizations.translate('no_recommendations')),
                        );
                      }

                      final products = snapshot.data!;
                      // Filter agar produk yang sedang dibuka tidak muncul di rekomendasi
                      final filteredProducts = products
                          .where((p) => p.id != widget.product.id)
                          .toList();

                      if (filteredProducts.isEmpty) {
                        return Center(
                          child: Text(AppLocalizations.translate('no_other_products')),
                        );
                      }

                      return GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: filteredProducts.length > 4
                            ? 4
                            : filteredProducts.length, // Tampilkan maksimal 4 produk (2 baris)
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                          childAspectRatio: 0.57,
                        ),
                        itemBuilder: (context, index) {
                          return _buildRecommendedProduct(
                            filteredProducts[index],
                          );
                        },
                      );
                    },
                  ),

                  // --------------------------------------------------------
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),

          // --- TOMBOL BOTTOM CHECKOUT ---
          Container(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
            decoration: BoxDecoration(
              color: bgColor,
              border: Border(top: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Row(
              children: [
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: _decrementQuantity,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: const Icon(Icons.remove, size: 16),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          '$_quantity',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: _incrementQuantity,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: themeColor,
                          ),
                          child: const Icon(
                            Icons.add,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: SizedBox(
                    height: 55,
                    child: ElevatedButton(
                      onPressed: (_selectedDetail == null)
                          ? null
                          : () {
                              double basePrice = double.tryParse(_selectedDetail!['price'].toString()) ?? widget.product.price;
                              basePrice = basePrice < 1000 ? basePrice * 15000 : basePrice;
                              int totalPrice = (basePrice * _quantity).toInt();
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => CheckoutPage(
                                    productName: widget.product.title,
                                    imageUrl: widget.product.image,
                                    productPrice: totalPrice,
                                    productSize: _selectedDetail!['size'],
                                    quantity: _quantity,
                                    detailProdukId: int.tryParse(_selectedDetail!['detail_id']?.toString() ?? ''),
                                  ),
                                ),
                              );
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: themeColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        AppLocalizations.translate('checkout'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
