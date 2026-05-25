import 'package:flutter/material.dart';
import 'package:movr/services/profile_service.dart';
import 'edit_profile_page.dart';
import 'profile_components.dart';
import 'services/language_service.dart';

class ProfileDetailsPage extends StatefulWidget {
  const ProfileDetailsPage({super.key});

  @override
  State<ProfileDetailsPage> createState() => _ProfileDetailsPageState();
}

class _ProfileDetailsPageState extends State<ProfileDetailsPage> {
  final ProfileService _profileService = ProfileService();
  bool _isLoading = true;
  Map<String, dynamic>? _userData;

  final Color bgColor = const Color(0xFFF9F8F5);
  final Color themeColor = const Color(0xFF63A2BB);

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    setState(() => _isLoading = true);
    try {
      final response = await _profileService.getProfile();
      if (mounted) {
        setState(() {
          _userData = response['user'];
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("${AppLocalizations.translate('failed_load_data')}: $e")));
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
          AppLocalizations.translate('profile_details'),
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w900,
            fontSize: 18,
          ),
        ),
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: themeColor))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 15,
                          ),
                        ],
                      ),
                      child: CircleAvatar(
                        radius: 60,
                        backgroundColor: Colors.grey.shade200,
                        backgroundImage: _userData?['photo'] != null
                            ? NetworkImage(_userData!['photo'])
                            : const NetworkImage(
                                    'https://ui-avatars.com/api/?name=User&background=random',
                                  )
                                  as ImageProvider,
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),

                  ProfileMenuGroup(
                    children: [
                      _buildInfoTile(
                        AppLocalizations.translate('full_name'),
                        _userData?['name'] ?? '-',
                        Icons.person_outline,
                      ),
                      const ProfileMenuDivider(),
                      _buildInfoTile(
                        AppLocalizations.translate('email_address'),
                        _userData?['email'] ?? '-',
                        Icons.mail_outline,
                      ),
                      const ProfileMenuDivider(),
                      _buildInfoTile(
                        AppLocalizations.translate('phone_number'),
                        _userData?['no_hp'] ?? _userData?['phone'] ?? '-',
                        Icons.phone_android_outlined,
                      ),
                      const ProfileMenuDivider(),
                      _buildInfoTile(
                        AppLocalizations.translate('account_role'),
                        _userData?['role']?.toUpperCase() ?? 'PEMBELI',
                        Icons.verified_user_outlined,
                      ),
                    ],
                  ),

                  const SizedBox(height: 40),

                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => EditProfilePage(
                              initialName: _userData?['name'] ?? '',
                              initialEmail: _userData?['email'] ?? '',
                              initialPhone:
                                  _userData?['no_hp'] ??
                                  _userData?['phone'] ??
                                  '',
                              initialGender: 'Laki-laki',
                              initialPhotoUrl: _userData?['photo'],
                              onSave:
                                  (
                                    name,
                                    email,
                                    phone,
                                    gender,
                                    photoFile,
                                    isDeleted,
                                  ) async {
                                    bool success = await _profileService
                                        .updateProfile(
                                          name,
                                          email,
                                          phone,
                                          photo: photoFile,
                                          deletePhoto: isDeleted,
                                        );
                                    if (success) {
                                      _loadUserData();
                                    }
                                  },
                            ),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: themeColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        AppLocalizations.translate('edit_profile'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildInfoTile(String label, String value, IconData icon) {
    String displayValue = (value.trim().isEmpty) ? '-' : value;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: themeColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: themeColor, size: 20),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: Colors.grey.shade500,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                displayValue,
                style: const TextStyle(
                  color: Colors.black87,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
