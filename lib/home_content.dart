import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'models/product_model.dart';
import 'services/product_service.dart';
import 'services/cart_service.dart';
import 'services/wishlist_service.dart';
import 'product_card.dart';
import 'product_detail_page.dart';
import 'cart_page.dart';
import 'category_page.dart';
import 'filter_search.dart'; // <-- UPDATE NAMA IMPORT
import 'services/language_service.dart';
import 'services/checkout_service.dart';
import 'notification_page.dart';

class HomeContent extends StatefulWidget {
  const HomeContent({super.key});

  @override
  State<HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<HomeContent> {
  final ProductService _productService = ProductService();
  final CartService _cartService = CartService();
  final WishlistService _wishlistService = WishlistService();

  bool _isLoading = true;
  List<Product> _allProducts = [];
  List<Product> _filteredProducts = [];
  final Map<int, bool> _favoriteStatus = {};

  final TextEditingController _searchController = TextEditingController();

  double? _minPrice;
  double? _maxPrice;
  String _sortBy = 'Terbaru';

  final Color bgColor = const Color(0xFFF9F8F5);
  final Color themeColor = const Color(0xFF63A2BB);

  String _selectedCategory = "All";
  List<String> _categories = ["All"];
  int _cartItemCount = 0;
  int _unreadNotifCount = 0;

  late PageController _pageController;
  int _currentPromoIndex = 0;
  Timer? _promoTimer;

  final List<Map<String, String>> _promos = [
    {
      'title': 'iPhone 16 Pro',
      'subtitle': 'Extraordinary Visual & Exceptional Power',
      'discount': 'SUMMER SALE',
      'image': 'https://images.unsplash.com/photo-1515886657613-9f3515b0c78f?q=80&w=800&auto=format&fit=crop',
      'color': '0xFF4A7D96',
    },
    {
      'title': 'New Collection',
      'subtitle': 'Discover the Latest Premium Dynamic Styles',
      'discount': 'COLLECTION 2026',
      'image': 'https://images.unsplash.com/photo-1542291026-7eec264c27ff?q=80&w=800&auto=format&fit=crop',
      'color': '0xFF5C6F9C',
    },
    {
      'title': 'Elegant Trends',
      'subtitle': 'Experience Maximum Comfort and Classy Style',
      'discount': 'TRENDING NOW',
      'image': 'https://images.unsplash.com/photo-1483985988355-763728e1935b?q=80&w=800&auto=format&fit=crop',
      'color': '0xFF3D5B6E',
    },
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);
    _startPromoTimer();
    _loadInitialData();
  }

  void _startPromoTimer() {
    _promoTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (_pageController.hasClients) {
        int nextPage = _currentPromoIndex + 1;
        if (nextPage >= _promos.length) {
          nextPage = 0;
        }
        _pageController.animateToPage(
          nextPage,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _promoTimer?.cancel();
    _pageController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchCategories() async {
    try {
      String baseUrl = kIsWeb
          ? "http://127.0.0.1:8000"
          : "http://10.0.2.2:8000";
      final url = Uri.parse('$baseUrl/api/v1/categories');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        List<dynamic> listData = data['data'] ?? data;
        List<String> apiCategories = listData.map((e) {
          return (e['name'] ?? e['nama'] ?? e['nama_kategori'] ?? 'Unknown')
              .toString();
        }).toList();

        if (mounted) {
          setState(() => _categories = ["All", ...apiCategories]);
        }
      }
    } catch (e) {
      debugPrint("Gagal mengambil kategori dari API: $e");
    }
  }

  Future<void> _loadUnreadNotificationsCount() async {
    try {
      final notifs = await CheckoutService().getNotifications();
      final int count = notifs.where((n) => n['is_read'] == false).length;
      if (mounted) {
        setState(() {
          _unreadNotifCount = count;
        });
      }
    } catch (e) {
      debugPrint("Gagal memuat jumlah notifikasi belum dibaca: $e");
    }
  }

  Future<void> _loadCartCount() async {
    try {
      final cartData = await _cartService.getCart();
      final listData = cartData['data'] ?? [];
      if (mounted) {
        setState(() {
          _cartItemCount = listData.length;
        });
      }
    } catch (e) {
      debugPrint("Gagal memuat jumlah keranjang: $e");
    }
  }

  Future<void> _loadInitialData() async {
    try {
      await _fetchCategories();
      await _loadCartCount();
      await _loadUnreadNotificationsCount();

      final products = await _productService.getAllProducts();
      for (final product in products) {
        _favoriteStatus[product.id] = await _wishlistService.isInWishlist(
          product.id,
        );
      }

      if (mounted) {
        setState(() {
          _allProducts = products;
          _filteredProducts = products;
          _isLoading = false;
        });
        _applyFilters();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal memuat produk: $e')));
      }
    }
  }

  void _applyFilters() {
    String query = _searchController.text.toLowerCase();

    setState(() {
      _filteredProducts = _allProducts.where((product) {
        bool matchesSearch =
            product.title.toLowerCase().contains(query) ||
            product.description.toLowerCase().contains(query);
        bool matchesCategory = true;
        if (_selectedCategory != "All") {
          matchesCategory = product.category.toLowerCase().contains(_selectedCategory.toLowerCase()) || 
                            product.title.toLowerCase().contains(_selectedCategory.toLowerCase());
        }

        bool matchesMinPrice = true;
        if (_minPrice != null) {
          double finalPrice = product.price < 1000
              ? product.price * 15000
              : product.price;
          matchesMinPrice = finalPrice >= _minPrice!;
        }

        bool matchesMaxPrice = true;
        if (_maxPrice != null) {
          double finalPrice = product.price < 1000
              ? product.price * 15000
              : product.price;
          matchesMaxPrice = finalPrice <= _maxPrice!;
        }

        return matchesSearch &&
            matchesCategory &&
            matchesMinPrice &&
            matchesMaxPrice;
      }).toList();

      if (_sortBy == 'Harga Terendah') {
        _filteredProducts.sort((a, b) => a.price.compareTo(b.price));
      } else if (_sortBy == 'Harga Tertinggi') {
        _filteredProducts.sort((a, b) => b.price.compareTo(a.price));
      } else {
        _filteredProducts.sort((a, b) => b.id.compareTo(a.id));
      }
    });
  }

  void _showFilterModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        // --- UPDATE PANGGILAN WIDGET ---
        return FilterSearch(
          initialMinPrice: _minPrice,
          initialMaxPrice: _maxPrice,
          initialSortBy: _sortBy,
          themeColor: themeColor,
          onApply: (min, max, sort) {
            setState(() {
              _minPrice = min;
              _maxPrice = max;
              _sortBy = sort;
            });
            _applyFilters();
          },
        );
      },
    );
  }

  Future<void> _handleAddToCart(Product product) async {
    try {
      await _cartService.addToCart(product.id, 1);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${product.title} ditambah ke keranjang'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menambah ke keranjang: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String formatRupiah(double price) {
    double finalPrice = price < 1000 ? price * 15000 : price;
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(finalPrice);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: bgColor,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Section with Theme-Aligned Gradient Background and Decorative Circles
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    themeColor.withValues(alpha: 0.35),
                    themeColor.withValues(alpha: 0.1),
                    Colors.transparent,
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: Stack(
                children: [
                  // Decorative glowing background circles
                  Positioned(
                    top: -60,
                    left: -40,
                    child: Container(
                      width: 180,
                      height: 180,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.3),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    right: -50,
                    child: Container(
                      width: 160,
                      height: 160,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.2),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 120,
                    left: 70,
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.15),
                      ),
                    ),
                  ),
                  // Content
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 10, bottom: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildTopHeaderRow(),
                          if (_searchController.text.isEmpty &&
                              _selectedCategory == "All" &&
                              _minPrice == null &&
                              _maxPrice == null &&
                              _sortBy == 'Terbaru') ...[
                            const SizedBox(height: 16),
                            _buildPromoBannerCarousel(),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            _buildCategoryGrid(),
            const SizedBox(height: 24),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                _searchController.text.isNotEmpty ||
                        _selectedCategory != "All" ||
                        _minPrice != null ||
                        _maxPrice != null ||
                        _sortBy != 'Terbaru'
                    ? AppLocalizations.translate('search_results')
                    : AppLocalizations.translate('recommendations'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(height: 16),

            if (_isLoading)
              const SizedBox(
                height: 200,
                child: Center(
                  child: CircularProgressIndicator(color: Colors.black),
                ),
              )
            else if (_filteredProducts.isEmpty)
              SizedBox(
                height: 200,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.search_off,
                        size: 60,
                        color: Colors.grey.shade300,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        AppLocalizations.translate('no_products'),
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _filteredProducts.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 0.57,
                ),
                itemBuilder: (context, index) {
                  final product = _filteredProducts[index];
                  return ProductCard(
                    product: product,
                    imageUrl: product.image,
                    title: product.title,
                    price: formatRupiah(product.price),
                    isFavorite: _favoriteStatus[product.id] ?? false,
                    onFavoritePressed: (isFavorite) async {
                      setState(() => _favoriteStatus[product.id] = isFavorite);
                      try {
                        if (isFavorite) {
                          await _wishlistService.addToWishlist(product.id);
                        } else {
                          await _wishlistService.removeFromWishlist(product.id);
                        }
                      } catch (e) {
                        if (!context.mounted) return;
                        setState(
                          () => _favoriteStatus[product.id] = !isFavorite,
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Gagal update wishlist: $e')),
                        );
                      }
                    },
                    onCartPressed: () => _handleAddToCart(product),
                    onCheckoutPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ProductDetailPage(product: product),
                        ),
                      );
                    },
                  );
                },
              ),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  Widget _buildTopHeaderRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const SizedBox(width: 14),
                  Icon(Icons.search, color: Colors.grey.shade400, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (value) => _applyFilters(),
                      decoration: InputDecoration(
                        hintText: AppLocalizations.translate('search_hint'),
                        hintStyle: TextStyle(
                          color: Colors.grey.shade400,
                          fontSize: 13,
                        ),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  if (_searchController.text.isNotEmpty)
                    GestureDetector(
                      onTap: () {
                        _searchController.clear();
                        _applyFilters();
                        FocusScope.of(context).unfocus();
                      },
                      child: Icon(Icons.close, color: Colors.grey.shade400, size: 18),
                    ),
                  const SizedBox(width: 4),
                  GestureDetector(
                    onTap: _showFilterModal,
                    child: Stack(
                      children: [
                        Icon(Icons.tune, color: Colors.grey.shade600, size: 18),
                        if (_minPrice != null ||
                            _maxPrice != null ||
                            _sortBy != 'Terbaru')
                          Positioned(
                            top: 0,
                            right: 0,
                            child: Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: Colors.red,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const NotificationPage()),
              ).then((_) {
                _loadUnreadNotificationsCount();
                _loadCartCount();
              });
            },
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  height: 48,
                  width: 48,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(Icons.notifications_none_outlined, color: Colors.grey.shade700, size: 22),
                ),
                if (_unreadNotifCount > 0)
                  Positioned(
                    top: -2,
                    right: -2,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      child: Text(
                        '$_unreadNotifCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CartPage()),
              ).then((_) => _loadCartCount());
            },
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  height: 48,
                  width: 48,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(Icons.shopping_bag_outlined, color: Colors.grey.shade700, size: 22),
                ),
                if (_cartItemCount > 0)
                  Positioned(
                    top: -2,
                    right: -2,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      child: Text(
                        '$_cartItemCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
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

  Widget _buildPromoBannerCarousel() {
    return Column(
      children: [
        SizedBox(
          height: 180,
          child: PageView.builder(
            controller: _pageController,
            itemCount: _promos.length,
            onPageChanged: (index) {
              setState(() {
                _currentPromoIndex = index;
              });
            },
            itemBuilder: (context, index) {
              return _buildPromoCard(_promos[index]);
            },
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_promos.length, (index) {
            bool isActive = _currentPromoIndex == index;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              height: 6,
              width: isActive ? 18 : 6,
              decoration: BoxDecoration(
                color: isActive ? themeColor : Colors.grey.shade300,
                borderRadius: BorderRadius.circular(3),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildPromoCard(Map<String, String> promo) {
    Color cardColor = Color(int.parse(promo['color']!));
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: cardColor.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: 0,
            top: 0,
            bottom: 0,
            width: 160,
            child: ClipRRect(
              borderRadius: const BorderRadius.only(
                topRight: Radius.circular(24),
                bottomRight: Radius.circular(24),
              ),
              child: Image.network(
                promo['image']!,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => const SizedBox(),
              ),
            ),
          ),
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: LinearGradient(
                  colors: [
                    cardColor,
                    cardColor.withValues(alpha: 0.85),
                    Colors.transparent,
                  ],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  stops: const [0.35, 0.7, 1.0],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    promo['discount']!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  promo['title']!,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                SizedBox(
                  width: 170,
                  child: Text(
                    promo['subtitle']!,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 11,
                      height: 1.3,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    AppLocalizations.translate('shop_now'),
                    style: const TextStyle(
                      color: Colors.black87,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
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

  Widget _buildCategoryGrid() {
    final Map<String, IconData> categoryIcons = {
      'ALL': Icons.grid_view_rounded,
      'MAN': Icons.man_rounded,
      'WOMEN': Icons.woman_rounded,
      'KIDS': Icons.child_care_rounded,
      'BAG': Icons.shopping_bag_rounded,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                AppLocalizations.translate('categories'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const CategoryPage()),
                  );
                },
                child: Row(
                  children: [
                    Text(
                      AppLocalizations.translate('see_all'),
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade500,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.chevron_right_rounded,
                        size: 14,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 110,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _categories.length,
            itemBuilder: (context, index) {
              final category = _categories[index];
              final categoryUpper = category.toUpperCase();
              final isSelected = _selectedCategory == category;
              final iconData = categoryIcons[categoryUpper] ?? Icons.category_rounded;

              return GestureDetector(
                onTap: () {
                  setState(() => _selectedCategory = category);
                  _applyFilters();
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Column(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        height: 72,
                        width: 72,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isSelected
                              ? themeColor
                              : const Color(0xFFF3F4F6),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: themeColor.withValues(alpha: 0.35),
                                    blurRadius: 10,
                                    offset: const Offset(0, 5),
                                  )
                                ]
                              : [],
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          iconData,
                          color: isSelected ? Colors.white : Colors.black87,
                          size: 30,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        categoryUpper == 'ALL'
                            ? AppLocalizations.translate('all')
                            : category,
                        style: TextStyle(
                          color: isSelected ? themeColor : Colors.black87,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                          fontSize: 12,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
