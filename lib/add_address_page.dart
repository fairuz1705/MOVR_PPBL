import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:latlong2/latlong.dart';
import 'models/address_model.dart';
import 'map_picker_page.dart';
import 'services/language_service.dart';

class AddAddressPage extends StatefulWidget {
  final Function(Address)? onAddressAdded;

  const AddAddressPage({super.key, this.onAddressAdded});

  @override
  State<AddAddressPage> createState() => _AddAddressPageState();
}

class _AddAddressPageState extends State<AddAddressPage> {
  final TextEditingController labelController = TextEditingController();
  final TextEditingController nameController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController postalCodeController = TextEditingController();
  final TextEditingController addressController = TextEditingController();

  // Selected Region Data
  Map<String, dynamic>? selectedProvince;
  Map<String, dynamic>? selectedRegency;
  Map<String, dynamic>? selectedDistrict;

  // Region Lists
  List<dynamic> provinces = [];
  List<dynamic> regencies = [];
  List<dynamic> districts = [];

  bool isLoadingProvinces = true;
  bool isLoadingRegencies = false;
  bool isLoadingDistricts = false;

  // Map Data
  LatLng? _selectedLatLng;
  String _mapAddressString = "";

  @override
  void initState() {
    super.initState();
    _fetchProvinces();
  }

  Future<void> _fetchProvinces() async {
    try {
      final response = await http.get(Uri.parse('https://www.emsifa.com/api-wilayah-indonesia/api/provinces.json'));
      if (response.statusCode == 200) {
        setState(() {
          provinces = json.decode(response.body);
          isLoadingProvinces = false;
        });
      }
    } catch (e) {
      setState(() => isLoadingProvinces = false);
    }
  }

  Future<void> _fetchRegencies(String provinceId) async {
    setState(() {
      isLoadingRegencies = true;
      regencies = [];
      districts = [];
      selectedRegency = null;
      selectedDistrict = null;
    });
    try {
      final response = await http.get(Uri.parse('https://www.emsifa.com/api-wilayah-indonesia/api/regencies/$provinceId.json'));
      if (response.statusCode == 200) {
        setState(() {
          regencies = json.decode(response.body);
        });
      }
    } finally {
      setState(() => isLoadingRegencies = false);
    }
  }

  Future<void> _fetchDistricts(String regencyId) async {
    setState(() {
      isLoadingDistricts = true;
      districts = [];
      selectedDistrict = null;
    });
    try {
      final response = await http.get(Uri.parse('https://www.emsifa.com/api-wilayah-indonesia/api/districts/$regencyId.json'));
      if (response.statusCode == 200) {
        setState(() {
          districts = json.decode(response.body);
        });
      }
    } finally {
      setState(() => isLoadingDistricts = false);
    }
  }

  @override
  void dispose() {
    labelController.dispose();
    nameController.dispose();
    postalCodeController.dispose();
    addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          AppLocalizations.translate('add_address'),
          style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppLocalizations.translate('fill_address_details'),
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 24),

              _buildInputField(
                label: AppLocalizations.translate('address_label'),
                controller: labelController,
                hintText: AppLocalizations.translate('label_placeholder'),
              ),
              const SizedBox(height: 16),

              _buildInputField(
                label: AppLocalizations.translate('recipient_name'),
                controller: nameController,
                hintText: AppLocalizations.translate('enter_recipient_name'),
              ),
              const SizedBox(height: 16),

              _buildInputField(
                label: AppLocalizations.translate('phone_number'),
                controller: phoneController,
                hintText: AppLocalizations.translate('enter_phone_number'),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 16),

              // === MAP PICKER ===
              Text(AppLocalizations.translate('map_location'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              InkWell(
                onTap: () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => MapPickerPage(initialLocation: _selectedLatLng),
                    ),
                  );
                  if (result != null) {
                    setState(() {
                      _selectedLatLng = result['latLng'];
                      _mapAddressString = result['address'];
                      if (addressController.text.isEmpty) {
                        addressController.text = _mapAddressString;
                      }
                    });
                  }
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF2F2F2),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _selectedLatLng != null ? Colors.green : Colors.transparent),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.map, color: _selectedLatLng != null ? Colors.green : Colors.grey),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _selectedLatLng != null ? "${AppLocalizations.translate('selected_location')}:\n$_mapAddressString" : AppLocalizations.translate('pick_location_map'),
                          style: TextStyle(color: _selectedLatLng != null ? Colors.black87 : Colors.grey.shade600),
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: Colors.grey),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // === DROPDOWNS ===
              _buildDropdown(
                label: AppLocalizations.translate('province'),
                hint: isLoadingProvinces ? AppLocalizations.translate('loading_provinces') : AppLocalizations.translate('select_province'),
                value: selectedProvince,
                items: provinces,
                onChanged: (val) {
                  setState(() {
                    selectedProvince = val;
                    _fetchRegencies(val['id']);
                  });
                },
              ),
              const SizedBox(height: 16),

              _buildDropdown(
                label: AppLocalizations.translate('city_regency'),
                hint: isLoadingRegencies ? AppLocalizations.translate('loading_cities') : AppLocalizations.translate('select_city'),
                value: selectedRegency,
                items: regencies,
                onChanged: (val) {
                  setState(() {
                    selectedRegency = val;
                    _fetchDistricts(val['id']);
                  });
                },
              ),
              const SizedBox(height: 16),

              _buildDropdown(
                label: AppLocalizations.translate('district'),
                hint: isLoadingDistricts ? AppLocalizations.translate('loading_districts') : AppLocalizations.translate('select_district'),
                value: selectedDistrict,
                items: districts,
                onChanged: (val) {
                  setState(() {
                    selectedDistrict = val;
                  });
                },
              ),
              const SizedBox(height: 16),

              _buildInputField(
                label: AppLocalizations.translate('postal_code'),
                controller: postalCodeController,
                hintText: AppLocalizations.translate('enter_postal_code'),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 16),

              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocalizations.translate('full_address_label'),
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: addressController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: AppLocalizations.translate('address_placeholder'),
                      filled: true,
                      fillColor: const Color(0xFFF2F2F2),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.all(16),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    if (labelController.text.isEmpty ||
                        nameController.text.isEmpty ||
                        phoneController.text.isEmpty ||
                        selectedProvince == null ||
                        selectedRegency == null ||
                        selectedDistrict == null ||
                        postalCodeController.text.isEmpty ||
                        addressController.text.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(AppLocalizations.translate('fill_all_fields'))),
                      );
                      return;
                    }

                    final newAddress = Address(
                      label: labelController.text,
                      name: nameController.text,
                      phone: phoneController.text,
                      province: selectedProvince!['name'],
                      city: selectedRegency!['name'],
                      district: selectedDistrict!['name'],
                      postalCode: postalCodeController.text, 
                      fullAddress: addressController.text,
                      latitude: _selectedLatLng?.latitude,
                      longitude: _selectedLatLng?.longitude,
                    );

                    if (widget.onAddressAdded != null) {
                      widget.onAddressAdded!(newAddress);
                    }
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(AppLocalizations.translate('address_saved'))),
                    );
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: Text(AppLocalizations.translate('save_address'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDropdown({
    required String label,
    required String hint,
    required Map<String, dynamic>? value,
    required List<dynamic> items,
    required Function(Map<String, dynamic>) onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: const Color(0xFFF2F2F2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<Map<String, dynamic>>(
              isExpanded: true,
              hint: Text(hint),
              value: value,
              items: items.map<DropdownMenuItem<Map<String, dynamic>>>((dynamic item) {
                return DropdownMenuItem<Map<String, dynamic>>(
                  value: item,
                  child: Text(item['name']),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) onChanged(val);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInputField({
    required String label,
    required TextEditingController controller,
    required String hintText,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          decoration: InputDecoration(
            hintText: hintText,
            filled: true,
            fillColor: const Color(0xFFF2F2F2),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        ),
      ],
    );
  }
}