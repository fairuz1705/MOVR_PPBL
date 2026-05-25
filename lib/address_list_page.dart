import 'package:flutter/material.dart';
import 'package:movr/services/profile_service.dart';
import 'models/address_model.dart';
import 'add_address_page.dart';
import 'edit_address_page.dart';
import 'profile_components.dart';
import 'services/language_service.dart';

class AddressListPage extends StatefulWidget {
  const AddressListPage({super.key});

  @override
  State<AddressListPage> createState() => _AddressListPageState();
}

class _AddressListPageState extends State<AddressListPage> {
  final ProfileService _profileService = ProfileService();
  List<Address> _addresses = [];
  bool _isLoading = true;

  final Color bgColor = const Color(0xFFF9F8F5);
  final Color themeColor = const Color(0xFF63A2BB);

  @override
  void initState() {
    super.initState();
    _fetchAddresses();
  }

  Future<void> _fetchAddresses() async {
    setState(() => _isLoading = true);
    try {
      final response = await _profileService.getProfile();
      final userData = response['user'];
      final List<dynamic> alamatData = userData?['addresses'] ?? [];
      final userName = userData?['name'] ?? 'User';

      if (mounted) {
        setState(() {
          _addresses = alamatData
              .map<Address>(
                (a) => Address(
                  id: a['alamat_id'] ?? a['id'],
                  label: a['label'] ?? 'Alamat',
                  name: a['nama_penerima'] ?? a['nama'] ?? userName,
                  phone: a['no_telepon'] ?? '',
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
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('${AppLocalizations.translate('failed_load_address')}: $e')));
      }
    }
  }

  Future<void> _hapusAlamat(int id) async {
    bool confirm =
        await showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(
              AppLocalizations.translate('delete_address'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            content: Text(
              AppLocalizations.translate('delete_address_confirm'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(
                  AppLocalizations.translate('cancel'),
                  style: const TextStyle(color: Colors.black),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(
                  AppLocalizations.translate('delete'),
                  style: const TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirm) return;

    try {
      await _profileService.destroyAlamat(id);
      if (!context.mounted) return;
      _fetchAddresses();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(AppLocalizations.translate('address_deleted'))));
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("${AppLocalizations.translate('failed_delete')}: $e")));
    }
  }

  Future<void> _setMainAddress(int id) async {
    try {
      await _profileService.setMainAddress(id);
      if (!context.mounted) return;
      _fetchAddresses();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(AppLocalizations.translate('set_main_address_success'))));
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("${AppLocalizations.translate('failed_set_main')}: $e")));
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
        title: Text(
          AppLocalizations.translate('shipping_address'),
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w900,
            fontSize: 18,
          ),
        ),
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: themeColor))
          : _addresses.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.location_off,
                    size: 80,
                    color: Colors.grey.shade300,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    AppLocalizations.translate('no_address_saved'),
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.only(top: 16, bottom: 100),
              itemCount: _addresses.length,
              itemBuilder: (context, index) {
                final address = _addresses[index];
                return AddressCard(
                  address: address,
                  bgColor: Colors.white,
                  themeColor: themeColor,
                  isMain: address.isMain,
                  onSetMain: () => _setMainAddress(address.id!),
                  onEdit: () async {
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => EditAddressPage(address: address),
                      ),
                    );
                    if (result == true && mounted) _fetchAddresses();
                  },
                  onDelete: () => _hapusAlamat(address.id!),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AddAddressPage(
                onAddressAdded: (newAddress) async {
                  try {
                    await _profileService.addAlamat({
                      'label': newAddress.label,
                      'nama_penerima': newAddress.name,
                      'no_telepon': newAddress.phone,
                      'provinsi': newAddress.province,
                      'kota': newAddress.city,
                      'kecamatan': newAddress.district,
                      'alamat_lengkap': newAddress.fullAddress,
                      'kode_pos': newAddress.postalCode,
                      'latitude': newAddress.latitude,
                      'longitude': newAddress.longitude,
                      'is_default': false,
                    });
                    if (!context.mounted) return;
                    _fetchAddresses();
                  } catch (e) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(e.toString())));
                  }
                },
              ),
            ),
          );
        },
        backgroundColor: themeColor,
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text(
          AppLocalizations.translate('add_address'),
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
