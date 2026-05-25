class Product {
  final int id;
  final String title;
  final double price;
  final String description;
  final String image;
  final String category;
  final List<Map<String, dynamic>> details;

  Product({
    required this.id,
    required this.title,
    required this.price,
    required this.description,
    required this.image,
    required this.category,
    this.details = const [],
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    const String baseUrl = "http://10.0.2.2:8000";

    // Ambil data gambar dari database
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
      // Paksa ubah localhost / 127.0.0.1 menjadi 10.0.2.2
      finalImage = rawImage
          .replaceAll('localhost', '10.0.2.2')
          .replaceAll('127.0.0.1', '10.0.2.2');
    } else {
      // Hilangkan slash di depan jika ada
      if (rawImage.startsWith('/')) {
        rawImage = rawImage.substring(1);
      }

      // Gabungkan URL dasar dengan path storage
      finalImage = "$baseUrl/storage/$rawImage";
    }

    // JURUS SAPU JAGAT: Memotong folder yang tidak sengaja dobel dari database
    finalImage = finalImage
        .replaceAll('/storage/storage/', '/storage/')
        .replaceAll('/products/products/', '/products/')
        .replaceAll('/storage/products/products/', '/storage/products/');

    // ALAT DETEKSI: Memunculkan URL aslinya di tab Debug Console
    print("📸 CEK URL GAMBAR ${json['name'] ?? json['title']}: $finalImage");

    return Product(
      id: json['id'] ?? 0,
      title: json['name'] ?? json['title'] ?? 'Tanpa Nama',
      price: double.tryParse(json['price'].toString()) ?? 0.0,
      description: json['description'] ?? 'Tidak ada deskripsi',
      image: finalImage,
      category: (json['category'] is Map)
          ? (json['category']['name'] ?? 'Umum')
          : (json['category']?.toString() ?? 'Umum'),
      details: json['details'] != null
          ? (json['details'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList()
          : [],
    );
  }
}
