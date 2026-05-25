import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'models/product_model.dart';
import 'services/product_service.dart';
import 'services/cart_service.dart';
import 'services/wishlist_service.dart';
import 'product_card.dart';
import 'product_detail_page.dart';
import 'filter_search.dart'; // <-- UPDATE NAMA IMPORT
import 'services/language_service.dart';

class CategoryPage extends StatefulWidget {
  const CategoryPage({super.key});

  @override
  State<CategoryPage> createState() => _CategoryPageState();
}

class _CategoryPageState extends State<CategoryPage> {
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
  String _sortBy = 'latest';

  final Color bgColor = const Color(0xFFF9F8F5);
  final Color themeColor = const Color(0xFF63A2BB);

  String _selectedCategory = "All";
  List<String> _categories = ["All"];

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void dispose() {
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

  Future<void> _loadInitialData() async {
    try {
      await _fetchCategories();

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
        ).showSnackBar(SnackBar(content: Text('${AppLocalizations.translate('failed_load_products')}: $e')));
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
          String searchWord = _selectedCategory.toLowerCase();
          List<String> titleWords = product.title.toLowerCase().split(RegExp(r'\W+'));
          List<String> categoryWords = product.category.toLowerCase().split(RegExp(r'\W+'));
          
          matchesCategory = categoryWords.contains(searchWord) || titleWords.contains(searchWord);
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

      if (_sortBy == 'price_lowest') {
        _filteredProducts.sort((a, b) => a.price.compareTo(b.price));
      } else if (_sortBy == 'price_highest') {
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
          content: Text('${product.title} ${AppLocalizations.translate('added_to_cart')}'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${AppLocalizations.translate('failed_add_cart')}: $e'),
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
            AppLocalizations.translate('explore'),
            style: const TextStyle(
              color: Colors.black,
              fontSize: 32,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          const SizedBox(height: 10),
          _buildSearchBar(),
          const SizedBox(height: 24),
          _buildCategoryGrid(),
          const SizedBox(height: 16),

          Expanded(
            child: _isLoading
                ? Center(child: CircularProgressIndicator(color: themeColor))
                : _filteredProducts.isEmpty
                ? Center(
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
                  )
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                    itemCount: _filteredProducts.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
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
                          setState(
                            () => _favoriteStatus[product.id] = isFavorite,
                          );
                          try {
                            if (isFavorite) {
                              await _wishlistService.addToWishlist(product.id);
                            } else {
                              await _wishlistService.removeFromWishlist(
                                product.id,
                              );
                            }
                          } catch (e) {
                            if (!context.mounted) return;
                            setState(
                              () => _favoriteStatus[product.id] = !isFavorite,
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('${AppLocalizations.translate('failed_update_wishlist')}: $e'),
                              ),
                            );
                          }
                        },
                        onCartPressed: () => _handleAddToCart(product),
                        onCheckoutPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  ProductDetailPage(product: product),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(25),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            const SizedBox(width: 16),
            Icon(Icons.search, color: Colors.grey.shade400, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _searchController,
                textInputAction: TextInputAction.search,
                onSubmitted: (value) => _applyFilters(),
                decoration: InputDecoration(
                  hintText: AppLocalizations.translate('search_movr_hint'),
                  hintStyle: TextStyle(
                    color: Colors.grey.shade400,
                    fontSize: 14,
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
                child: Icon(Icons.close, color: Colors.grey.shade400, size: 20),
              ),
            Container(
              height: 24,
              width: 1,
              color: Colors.grey.shade200,
              margin: const EdgeInsets.symmetric(horizontal: 12),
            ),
            GestureDetector(
              onTap: _showFilterModal,
              child: Stack(
                children: [
                  Icon(Icons.tune, color: Colors.grey.shade600, size: 20),
                  if (_minPrice != null ||
                      _maxPrice != null ||
                      _sortBy != 'latest')
                    Positioned(
                      top: 0,
                      right: 0,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 16),
          ],
        ),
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

    return SizedBox(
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
    );
  }
}
