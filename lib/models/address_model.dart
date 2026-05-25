class Address {
  final int? id; // Wajib ada untuk identifikasi API
  final String label;
  final String name;
  final String phone;
  final String fullAddress;
  final String city;
  final String province;
  final String district;
  final String postalCode;
  final double? latitude;
  final double? longitude;
  final bool isMain;

  Address({
    this.id,
    required this.label,
    required this.name,
    required this.phone,
    required this.fullAddress,
    required this.city,
    required this.province,
    required this.district,
    required this.postalCode,
    this.latitude,
    this.longitude,
    this.isMain = false,
  });
}