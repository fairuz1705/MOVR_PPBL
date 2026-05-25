import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:movr/models/product_model.dart';
import 'package:movr/profile_components.dart';
import 'package:movr/services/language_service.dart';

class ProductReviewsPage extends StatefulWidget {
  final Product product;
  const ProductReviewsPage({super.key, required this.product});

  @override
  State<ProductReviewsPage> createState() => _ProductReviewsPageState();
}

class _ProductReviewsPageState extends State<ProductReviewsPage> {
  bool _isLoading = true;
  double _averageRating = 0.0;
  int _totalReviews = 0;
  Map<String, int> _starsDistribution = {"5": 0, "4": 0, "3": 0, "2": 0, "1": 0};
  List<dynamic> _reviews = [];

  final Color bgColor = const Color(0xFFF9F8F5);
  final Color themeColor = const Color(0xFF63A2BB);

  @override
  void initState() {
    super.initState();
    _fetchReviews();
  }

  String _getBaseUrl() {
    if (kIsWeb) {
      return "http://127.0.0.1:8000/api/v1";
    } else {
      try {
        if (Platform.isAndroid) {
          return "http://10.0.2.2:8000/api/v1";
        } else if (Platform.isIOS) {
          return "http://127.0.0.1:8000/api/v1";
        } else {
          return "http://192.168.1.5:8000/api/v1";
        }
      } catch (e) {
        return "http://10.0.2.2:8000/api/v1";
      }
    }
  }

  Future<void> _fetchReviews() async {
    setState(() => _isLoading = true);
    try {
      final response = await http.get(
        Uri.parse('${_getBaseUrl()}/products/${widget.product.id}/reviews'),
        headers: {'Accept': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (mounted) {
          setState(() {
            _averageRating = double.tryParse(data['average_rating']?.toString() ?? '0.0') ?? 0.0;
            _totalReviews = int.tryParse(data['total_reviews']?.toString() ?? '0') ?? 0;
            
            final dist = data['stars_distribution'];
            if (dist != null) {
              _starsDistribution = {
                "5": int.tryParse(dist['5']?.toString() ?? '0') ?? 0,
                "4": int.tryParse(dist['4']?.toString() ?? '0') ?? 0,
                "3": int.tryParse(dist['3']?.toString() ?? '0') ?? 0,
                "2": int.tryParse(dist['2']?.toString() ?? '0') ?? 0,
                "1": int.tryParse(dist['1']?.toString() ?? '0') ?? 0,
              };
            }
            
            _reviews = data['data'] ?? [];
            _isLoading = false;
          });
        }
      } else {
        throw Exception(AppLocalizations.translate('failed_load_reviews'));
      }
    } catch (e) {
      debugPrint("Error loading reviews: $e");
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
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
          child: CircularIconButton(
            icon: Icons.arrow_back,
            onTap: () => Navigator.pop(context),
          ),
        ),
        title: Text(
          AppLocalizations.translate('reviews'),
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w900,
            fontSize: 18,
          ),
        ),
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: themeColor))
          : Column(
              children: [
                // --- BAGIAN SUMMARY RATING ---
                Container(
                  margin: const EdgeInsets.all(24),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 10,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Column(
                        children: [
                          Text(
                            _averageRating.toStringAsFixed(1),
                            style: const TextStyle(
                              fontSize: 40,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Row(
                            children: List.generate(
                              5,
                              (index) => Icon(
                                index < _averageRating.floor()
                                    ? Icons.star
                                    : (index < _averageRating
                                        ? Icons.star_half
                                        : Icons.star_border),
                                color: Colors.amber,
                                size: 16,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            "$_totalReviews ${AppLocalizations.translate('reviews')}",
                            style: TextStyle(
                              color: Colors.grey.shade500,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 24),
                      // Indikator Bar untuk setiap nilai bintang
                      Expanded(
                        child: Column(
                          children: [
                            _buildRatingBar(5, _getPercentage(5), themeColor),
                            _buildRatingBar(4, _getPercentage(4), themeColor),
                            _buildRatingBar(3, _getPercentage(3), themeColor),
                            _buildRatingBar(2, _getPercentage(2), themeColor),
                            _buildRatingBar(1, _getPercentage(1), themeColor),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // --- BAGIAN DAFTAR KOMENTAR ---
                Expanded(
                  child: _reviews.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.rate_review_outlined, size: 64, color: Colors.grey.shade300),
                              const SizedBox(height: 16),
                              Text(
                                AppLocalizations.translate('no_reviews'),
                                style: TextStyle(
                                  color: Colors.grey.shade500,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          itemCount: _reviews.length,
                          itemBuilder: (context, index) {
                            final review = _reviews[index];
                            final int rating = int.tryParse(review["rating"]?.toString() ?? '5') ?? 5;
                            final photos = review["photos"] as List<dynamic>? ?? [];

                            return Container(
                              margin: const EdgeInsets.only(bottom: 20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 20,
                                        backgroundImage: NetworkImage(review["avatar"]),
                                        backgroundColor: Colors.grey.shade100,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              review["name"] ?? AppLocalizations.translate('anonymous'),
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Row(
                                              children: List.generate(
                                                5,
                                                (i) => Icon(
                                                  i < rating
                                                      ? Icons.star
                                                      : Icons.star_border,
                                                  color: Colors.amber,
                                                  size: 14,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        review["date"] ?? AppLocalizations.translate('just_now'),
                                        style: TextStyle(
                                          color: Colors.grey.shade500,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  if (review["title"] != null && review["title"].toString().isNotEmpty) ...[
                                    Text(
                                      review["title"],
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                  ],
                                  Text(
                                    review["comment"] ?? '',
                                    style: TextStyle(
                                      color: Colors.grey.shade700,
                                      fontSize: 13,
                                      height: 1.5,
                                    ),
                                  ),
                                  if (photos.isNotEmpty) ...[
                                    const SizedBox(height: 12),
                                    SizedBox(
                                      height: 80,
                                      child: ListView.builder(
                                        scrollDirection: Axis.horizontal,
                                        itemCount: photos.length,
                                        itemBuilder: (context, pIndex) {
                                          return Container(
                                            margin: const EdgeInsets.only(right: 8),
                                            width: 80,
                                            decoration: BoxDecoration(
                                              borderRadius: BorderRadius.circular(10),
                                              image: DecorationImage(
                                                image: NetworkImage(photos[pIndex]),
                                                fit: BoxFit.cover,
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  ],
                                  if (review["reply"] != null && review["reply"].toString().isNotEmpty) ...[
                                    Container(
                                      margin: const EdgeInsets.only(top: 12),
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: Colors.grey.shade100,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            AppLocalizations.translate('seller_reply'),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 12,
                                              color: Colors.black87,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            review["reply"],
                                            style: TextStyle(
                                              color: Colors.grey.shade700,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 16),
                                  Divider(color: Colors.grey.shade200),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }

  double _getPercentage(int star) {
    if (_totalReviews == 0) return 0.0;
    final count = _starsDistribution[star.toString()] ?? 0;
    return count / _totalReviews;
  }

  Widget _buildRatingBar(int star, double percentage, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Text(
            "$star",
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: percentage,
                backgroundColor: Colors.grey.shade200,
                color: color,
                minHeight: 6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
