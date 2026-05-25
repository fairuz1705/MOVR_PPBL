import 'dart:io';
import 'package:flutter/foundation.dart';

class Product {
  final int id;
  final String name;      
  final double price;     
  final String image;     
  final String description;
  final List<Map<String, dynamic>> details;

  Product({
    required this.id,
    required this.name,
    required this.price,
    required this.image,
    required this.description,
    this.details = const [],
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    String baseUrl;
    if (kIsWeb) {
      baseUrl = "http://127.0.0.1:8000";
    } else {
      try {
        if (Platform.isAndroid) {
          baseUrl = "http://10.0.2.2:8000";
        } else if (Platform.isIOS) {
          baseUrl = "http://127.0.0.1:8000";
        } else {
          baseUrl = "http://192.168.1.5:8000";
        }
      } catch (e) {
        baseUrl = "http://10.0.2.2:8000";
      }
    }

    String rawImage =
        (json['image'] ??
                json['image_url'] ??
                json['gambar'] ??
                json['foto'] ??
                '')
            .toString()
            .trim();

    String finalImage;

    if (rawImage.isEmpty) {
      finalImage = "https://via.placeholder.com/150";
    } else if (rawImage.startsWith('http')) {
      finalImage = rawImage
          .replaceAll('localhost', '10.0.2.2')
          .replaceAll('127.0.0.1', '10.0.2.2');
    } else {
      if (rawImage.startsWith('/')) {
        rawImage = rawImage.substring(1);
      }
      finalImage = "$baseUrl/storage/$rawImage";
    }

    finalImage = finalImage
        .replaceAll('/storage/storage/', '/storage/')
        .replaceAll('/products/products/', '/products/')
        .replaceAll('/storage/products/products/', '/storage/products/');

    return Product(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      name: json['name'] ?? json['title'] ?? 'Tanpa Nama',
      price: double.tryParse(json['price']?.toString() ?? '') ?? 0.0,
      image: finalImage,
      description: json['description'] ?? json['title'] ?? json['name'] ?? 'Tidak ada deskripsi',
      details: json['details'] != null
          ? (json['details'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList()
          : [],
    );
  }
}

class CartItem {
  final int id;         
  final int quantity;   
  final double price;   
  final Product product;
  final String size;
  final String color;
  final int detailProdukId;

  CartItem({
    required this.id,
    required this.quantity,
    required this.price,
    required this.product,
    this.size = '',
    this.color = '',
    this.detailProdukId = 0,
  });

  double get subTotal => price * quantity;

  factory CartItem.fromJson(Map<String, dynamic> json) {
    return CartItem(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      quantity: int.tryParse(json['jumlah']?.toString() ?? '') ?? 1,
      price: double.tryParse((json['harga_saat_ini'] ?? 0).toString()) ?? 0.0,
      product: Product.fromJson(json['produk']),
      size: json['size']?.toString() ?? '',
      color: json['color']?.toString() ?? '',
      detailProdukId: int.tryParse(json['detail_produk_id']?.toString() ?? '') ?? 0,
    );
  }
}   