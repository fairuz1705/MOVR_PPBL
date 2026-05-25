import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'services/language_service.dart';

class EditProfilePage extends StatefulWidget {
  final String initialName;
  final String initialEmail;
  final String initialPhone;
  final String initialGender;
  final String? initialPhotoUrl;
  final Function(
    String name,
    String email,
    String phone,
    String gender,
    File? photoFile,
    bool isPhotoDeleted,
  )
  onSave;

  const EditProfilePage({
    super.key,
    required this.initialName,
    required this.initialEmail,
    required this.initialPhone,
    required this.initialGender,
    this.initialPhotoUrl,
    required this.onSave,
  });

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  String _selectedGender = 'Laki-laki';

  File? _imageFile;
  final ImagePicker _picker = ImagePicker();
  bool _isPhotoDeleted = false; // Flag untuk melacak jika foto dihapus

  // --- PERBAIKAN WARNA: Diubah dari oranye ke biru laut MOVR ---
  final Color themeColor = const Color(0xFF63A2BB);
  final Color bgColor = const Color(0xFFF9F8F5);

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _emailController = TextEditingController(text: widget.initialEmail);
    _phoneController = TextEditingController(text: widget.initialPhone);
    _selectedGender = widget.initialGender;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final XFile? pickedFile = await _picker.pickImage(
      source: ImageSource.gallery,
    );
    if (pickedFile != null) {
      setState(() {
        _imageFile = File(pickedFile.path);
        _isPhotoDeleted = false; // Jika pilih foto baru, batalkan flag hapus
      });
    }
  }

  // --- FUNGSI BARU: Membersihkan karakter non-angka dari nomor telepon ---
  String _sanitizePhoneNumber(String phone) {
    // Menghapus semua karakter selain angka
    return phone.replaceAll(RegExp(r'[^0-9]'), '');
  }

  @override
  Widget build(BuildContext context) {
    // Mendeteksi apakah user memiliki foto (dari server, lokal, atau tidak sama sekali)
    bool hasPhoto =
        (_imageFile != null ||
        (widget.initialPhotoUrl != null && !_isPhotoDeleted));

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
          AppLocalizations.translate('edit_profile'),
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w900,
            fontSize: 18,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- SEKSI FOTO PROFIL ---
              Center(
                child: Stack(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 15,
                          ),
                        ],
                      ),
                      child: CircleAvatar(
                        radius: 65,
                        backgroundColor: Colors.grey.shade200,
                        backgroundImage: _imageFile != null
                            ? FileImage(_imageFile!)
                            : (widget.initialPhotoUrl != null &&
                                  !_isPhotoDeleted)
                            ? NetworkImage(widget.initialPhotoUrl!)
                                  as ImageProvider
                            : const NetworkImage(
                                'https://ui-avatars.com/api/?name=User&background=random',
                              ),
                      ),
                    ),
                    // Tombol Tambah/Ganti Foto
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: GestureDetector(
                        onTap: _pickImage,
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: themeColor, // --- WARNA BIRU ---
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                          ),
                          child: const Icon(
                            Icons.camera_alt,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                    ),
                    // Tombol Hapus Foto (Hanya muncul jika ada foto)
                    if (hasPhoto)
                      Positioned(
                        top: 0,
                        right: 0,
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              _imageFile = null;
                              _isPhotoDeleted = true; // Set flag hapus foto
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.close,
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: Text(
                  AppLocalizations.translate('max_photo_size_desc'),
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                ),
              ),
              const SizedBox(height: 40),

              // --- FORM INPUT ---
              _buildInputLabel(AppLocalizations.translate('full_name')),
              _buildTextField(
                controller: _nameController,
                hintText: AppLocalizations.translate('enter_full_name'),
                icon: Icons.person_outline,
                validator: (value) =>
                    value == null || value.isEmpty ? AppLocalizations.translate('name_required') : null,
              ),
              const SizedBox(height: 24),

              _buildInputLabel(AppLocalizations.translate('email_address')),
              _buildTextField(
                controller: _emailController,
                hintText: AppLocalizations.translate('enter_active_email'),
                icon: Icons.mail_outline,
                keyboardType: TextInputType.emailAddress,
                validator: (value) => value == null || !value.contains('@')
                    ? AppLocalizations.translate('invalid_email')
                    : null,
              ),
              const SizedBox(height: 24),

              _buildInputLabel(AppLocalizations.translate('phone_number')),
              _buildTextField(
                controller: _phoneController,
                hintText: AppLocalizations.translate('phone_hint'),
                icon: Icons.phone_android_outlined,
                keyboardType: TextInputType.phone,
                // --- PERBAIKAN SIMPAN: Validator dihapus, tidak wajib diisi ---
              ),
              const SizedBox(height: 24),

              _buildInputLabel(AppLocalizations.translate('gender')),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedGender,
                    isExpanded: true,
                    icon: const Icon(
                      Icons.keyboard_arrow_down,
                      color: Colors.black87,
                    ),
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                    items: ['Laki-laki', 'Perempuan'].map((String gender) {
                      return DropdownMenuItem<String>(
                        value: gender,
                        child: Text(gender == 'Laki-laki' ? AppLocalizations.translate('male') : AppLocalizations.translate('female')),
                      );
                    }).toList(),
                    onChanged: (String? newValue) {
                      setState(() => _selectedGender = newValue!);
                    },
                  ),
                ),
              ),

              const SizedBox(height: 40),

              // --- TOMBOL SIMPAN ---
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: () {
                    if (_formKey.currentState!.validate()) {
                      // --- PERBAIKAN SIMPAN: Sanitasi nomor telepon sebelum dikirim ---
                      String cleanPhone = _sanitizePhoneNumber(
                        _phoneController.text,
                      );

                      widget.onSave(
                        _nameController.text,
                        _emailController.text,
                        cleanPhone, // Gunakan nomor yang sudah dibersihkan
                        _selectedGender,
                        _imageFile,
                        _isPhotoDeleted,
                      );
                      Navigator.pop(context);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: themeColor, // --- WARNA BIRU ---
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    AppLocalizations.translate('save_changes'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInputLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        label,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 14,
          color: Colors.black87,
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        validator: validator,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: TextStyle(
            color: Colors.grey.shade400,
            fontWeight: FontWeight.normal,
          ),
          prefixIcon: Icon(icon, color: Colors.grey.shade400, size: 20),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
        ),
      ),
    );
  }
}
