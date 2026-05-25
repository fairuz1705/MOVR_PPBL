import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'models/product_model.dart';
import 'services/wishlist_service.dart';
import 'product_detail_page.dart';
import 'cart_page.dart';
import 'services/language_service.dart';

class WishlistPage extends StatefulWidget {
  const WishlistPage({super.key});

  @override
  State<WishlistPage> createState() => _WishlistPageState();
}

class _WishlistPageState extends State<WishlistPage> {
  final WishlistService _wishlistService = WishlistService();

  List<Product> _wishlistItems = [];
  bool _isLoading = true;

  // --- WARNA TEMA STYLO (SOFT NEUMORPHISM) ---
  final Color bgColor = const Color(0xFFF9F8F5);
  final Color themeColor = const Color(0xFF63A2BB);

  @override
  void initState() {
    super.initState();
    _loadWishlistData();
  }

  String formatRupiah(double price) {
    double finalPrice = price < 1000 ? price * 15000 : price;
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(finalPrice);
  }

  Future<void> _loadWishlistData() async {
    try {
      final wishlistData = await _wishlistService.getWishlist();

      if (wishlistData.isNotEmpty) {
        final products = wishlistData
            .map((item) => Product.fromJson(item['product'] ?? item))
            .toList();

        if (mounted) {
          setState(() {
            _wishlistItems = products;
            _isLoading = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _wishlistItems = [];
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('${AppLocalizations.translate('failed_load_wishlist')}: $e')));
      }
    }
  }

  void _removeFromWishlist(int index) async {
    final removedItem = _wishlistItems[index];

    // Remove from UI immediately for better UX
    setState(() {
      _wishlistItems.removeAt(index);
    });

    try {
      await _wishlistService.removeFromWishlist(removedItem.id);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${removedItem.title} ${AppLocalizations.translate('deleted_from_wishlist')}'),
          backgroundColor: Colors.orange,
          action: SnackBarAction(
            label: AppLocalizations.translate('cancel_caps'),
            textColor: Colors.white,
            onPressed: () async {
              setState(() {
                _wishlistItems.insert(index, removedItem);
              });
              await _wishlistService.addToWishlist(removedItem.id);
            },
          ),
        ),
      );
    } catch (e) {
      setState(() {
        _wishlistItems.insert(index, removedItem);
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${AppLocalizations.translate('failed_delete_wishlist')}: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // --- FUNGSI BINTANG DINAMIS ---
  Widget _buildRatingStars(double rating, {double iconSize = 14}) {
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

  @override
  Widget build(BuildContext context) {
    bool canPop = Navigator.canPop(context);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        automaticallyImplyLeading: false,
        toolbarHeight: 80,
        leading: canPop
            ? Padding(
                padding: const EdgeInsets.only(left: 16.0, top: 16.0),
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
              )
            : null,
        title: Padding(
          padding: EdgeInsets.only(left: canPop ? 0 : 8.0, top: 16.0),
          child: Text(
            AppLocalizations.translate('wishlist'),
            style: const TextStyle(
              color: Colors.black,
              fontSize: 32,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(top: 16.0),
            child: _buildCircularIconButton(Icons.notifications_none, () {}),
          ),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(top: 16.0),
            child: _buildCircularIconButton(Icons.shopping_bag_outlined, () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CartPage()),
              );
            }),
          ),
          const SizedBox(width: 24),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: themeColor))
          : _wishlistItems.isEmpty
          ? _buildEmptyState()
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
              itemCount: _wishlistItems.length,
              itemBuilder: (context, index) {
                final item = _wishlistItems[index];
                return _buildWishlistItem(item, index);
              },
            ),
    );
  }

  Widget _buildCircularIconButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Icon(icon, color: Colors.black, size: 22),
      ),
    );
  }

  Widget _buildWishlistItem(Product item, int index) {
    // DUMMY DATA RATING (Nanti bisa pakai item.rating jika sudah ada di API)
    double dummyRating = 4.5;
    int dummyReviews = 156;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ProductDetailPage(product: item),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 20),
        height: 150,
        padding: const EdgeInsets.all(12),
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
        child: Row(
          children: [
            // KIRI: Gambar Produk
            SizedBox(
              width: 140,
              height: double.infinity,
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      width: double.infinity,
                      height: double.infinity,
                      color: bgColor,
                      child: Image.network(
                        item.image,
                        fit: BoxFit.cover,
                        errorBuilder: (ctx, error, stack) =>
                            const Icon(Icons.error),
                      ),
                    ),
                  ),

                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.only(top: 8, left: 8),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(20),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: themeColor,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Row(
                              children: [
                                Icon(
                                  Icons.shopping_bag_outlined,
                                  color: Colors.white,
                                  size: 12,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  "Shop",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: () => _removeFromWishlist(index),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.grey.shade200),
                              ),
                              child: Icon(
                                Icons.favorite,
                                color: themeColor,
                                size: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),

            // KANAN: Detail Teks Produk
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: Colors.black87,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "Authentic sportswear.",
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),

                    // --- FITUR BARU: RATING BINTANG DINAMIS ---
                    Row(
                      children: [
                        _buildRatingStars(dummyRating, iconSize: 12),
                        const SizedBox(width: 4),
                        Text(
                          "$dummyRating",
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey.shade700,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          "($dummyReviews)",
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),

                    // ------------------------------------------
                    const Spacer(),

                    Text(
                      formatRupiah(item.price),
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.favorite_border, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            AppLocalizations.translate('wishlist_empty'),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade400,
            ),
          ),
        ],
      ),
    );
  }
}
