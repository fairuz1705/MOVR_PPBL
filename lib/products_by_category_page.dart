import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'models/product_model.dart';
import 'services/product_service.dart';
import 'services/cart_service.dart';
import 'services/wishlist_service.dart';
import 'product_card.dart';
import 'product_detail_page.dart';
import 'services/language_service.dart';

class ProductsByCategoryPage extends StatefulWidget {
  final int categoryId; 
  final String categoryTitle;

  const ProductsByCategoryPage({
    super.key,
    required this.categoryId,
    required this.categoryTitle,
  });

  @override
  State<ProductsByCategoryPage> createState() => _ProductsByCategoryPageState();
}

class _ProductsByCategoryPageState extends State<ProductsByCategoryPage> {
  final ProductService _productService = ProductService();
  final CartService _cartService = CartService();
  final WishlistService _wishlistService = WishlistService();

  late Future<List<Product>> _productsFuture;
  final Map<int, bool> _favoriteStatus = {};

  @override
  void initState() {
    super.initState();
    _productsFuture = _loadProductsAndFavorites();
  }

  Future<List<Product>> _loadProductsAndFavorites() async {
    // Memanggil API berdasarkan Kategori ID
    final products = await _productService.getProductsByCategory(widget.categoryId);

    for (final product in products) {
      _favoriteStatus[product.id] = await _wishlistService.isInWishlist(product.id);
    }
    return products;
  }

  Future<void> _handleAddToCart(Product product) async {
    try {
      await _cartService.addToCart(product.id, 1);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${product.title} ${AppLocalizations.translate('added_to_cart')}'), backgroundColor: Colors.green));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${AppLocalizations.translate('failed')}: $e'), backgroundColor: Colors.red));
    }
  }

  Future<void> _handleWishlistToggle(Product product, bool isFavorite) async {
    try {
      if (isFavorite) {
        await _wishlistService.addToWishlist(product.id);
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.translate('added_to_wishlist')), backgroundColor: Colors.green));
      } else {
        await _wishlistService.removeFromWishlist(product.id);
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.translate('removed_from_wishlist')), backgroundColor: Colors.orange));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${AppLocalizations.translate('failed')}: $e'), backgroundColor: Colors.red));
    }
  }

  String formatRupiah(double price) {
    double finalPrice = price < 1000 ? price * 15000 : price;
    return NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(finalPrice);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(widget.categoryTitle.toUpperCase(), style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 16)),
        backgroundColor: Colors.white,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: Colors.black),
        centerTitle: true,
      ),
      body: FutureBuilder<List<Product>>(
        future: _productsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Colors.black));
          } else if (snapshot.hasError) {
            return Center(child: Text("${AppLocalizations.translate('failed_load_data')}: ${snapshot.error}"));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.inventory_2_outlined, size: 60, color: Colors.grey),
                  const SizedBox(height: 16),
                  Text(AppLocalizations.translate('no_products_category'), style: const TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }

          final products = snapshot.data!;

          return GridView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: products.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 20,
              childAspectRatio: 0.56,
            ),
            itemBuilder: (context, index) {
              final product = products[index];
              return ProductCard(
                product: product,
                imageUrl: product.image,
                title: product.title,
                price: formatRupiah(product.price),
                isFavorite: _favoriteStatus[product.id] ?? false,
                onFavoritePressed: (isFavorite) {
                  setState(() => _favoriteStatus[product.id] = isFavorite);
                  _handleWishlistToggle(product, isFavorite);
                },
                onCartPressed: () => _handleAddToCart(product),
                onCheckoutPressed: () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => ProductDetailPage(product: product)));
                },
              );
            },
          );
        },
      ),
    );
  }
}