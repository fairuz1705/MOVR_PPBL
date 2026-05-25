import 'package:flutter/material.dart';
import 'package:movr/services/profile_service.dart';
import 'models/address_model.dart';
import 'services/language_service.dart';

class EditAddressPage extends StatefulWidget {
  final Address address;

  const EditAddressPage({super.key, required this.address});

  @override
  State<EditAddressPage> createState() => _EditAddressPageState();
}

class _EditAddressPageState extends State<EditAddressPage> {
  final _formKey = GlobalKey<FormState>();
  final ProfileService _profileService = ProfileService();

  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _labelController;
  late TextEditingController _provinceController;
  late TextEditingController _cityController;
  late TextEditingController _districtController;
  late TextEditingController _postalCodeController;
  late TextEditingController _addressController;

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // Mengisi form otomatis dengan data alamat yang lama
    _nameController = TextEditingController(text: widget.address.name);
    _phoneController = TextEditingController(text: widget.address.phone);
    _labelController = TextEditingController(text: widget.address.label);
    _provinceController = TextEditingController(text: widget.address.province);
    _cityController = TextEditingController(text: widget.address.city);
    _districtController = TextEditingController(text: widget.address.district);
    _postalCodeController = TextEditingController(text: widget.address.postalCode);
    _addressController = TextEditingController(text: widget.address.fullAddress);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _labelController.dispose();
    _provinceController.dispose();
    _cityController.dispose();
    _districtController.dispose();
    _postalCodeController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _updateAddress() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      // Mengirim data baru ke Laravel
      await _profileService.updateAlamat(widget.address.id!, {
        'nama_penerima': _nameController.text,
        'no_telepon': _phoneController.text,
        'label': _labelController.text,
        'provinsi': _provinceController.text,
        'kota': _cityController.text,
        'kecamatan': _districtController.text,
        'kode_pos': _postalCodeController.text,
        'alamat_lengkap': _addressController.text,
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.translate('address_updated'))));
      Navigator.pop(context, true); // Kembali ke ProfilePage dengan sinyal sukses
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${AppLocalizations.translate('failed')}: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        title: Text(AppLocalizations.translate('edit_address'), style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 16)),
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: Colors.black))
        : SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  _buildTextField(AppLocalizations.translate('recipient_name'), _nameController),
                  _buildTextField(AppLocalizations.translate('phone_number'), _phoneController, isNumber: true),
                  _buildTextField(AppLocalizations.translate('label_hint'), _labelController),
                  _buildTextField(AppLocalizations.translate('province'), _provinceController),
                  _buildTextField(AppLocalizations.translate('city_regency'), _cityController),
                  _buildTextField(AppLocalizations.translate('district'), _districtController),
                  _buildTextField(AppLocalizations.translate('postal_code'), _postalCodeController, isNumber: true),
                  _buildTextField(AppLocalizations.translate('address_detail'), _addressController, maxLines: 3),
                  
                  const SizedBox(height: 30),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _updateAddress,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))
                      ),
                      child: Text(AppLocalizations.translate('save_changes'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  )
                ],
              ),
            ),
          ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, {bool isNumber = false, int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: isNumber ? TextInputType.number : TextInputType.text,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: Colors.grey[600], fontSize: 14),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          focusedBorder: OutlineInputBorder(borderSide: const BorderSide(color: Colors.black), borderRadius: BorderRadius.circular(8)),
        ),
        validator: (value) => value!.isEmpty ? "$label ${AppLocalizations.translate('cannot_be_empty')}" : null,
      ),
    );
  }
}