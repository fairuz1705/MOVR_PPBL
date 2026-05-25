import 'package:flutter/material.dart';
import 'package:movr/services/profile_service.dart';
import 'package:movr/services/wishlist_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'orders_page.dart';
import 'wishlist_page.dart';
import 'login_page.dart';
import 'profile_components.dart';
import 'address_list_page.dart';
import 'profile_details_page.dart';
import 'vouchers_page.dart';
import 'payment_methods_page.dart';
import 'change_password_page.dart';
import 'services/language_service.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final ProfileService _profileService = ProfileService();
  final WishlistService _wishlistService = WishlistService();
  late Future<Map<String, dynamic>> _userProfileFuture;

  String userName = '';
  String userEmail = '';
  String userPhone = '';
  int _wishlistCount = 0;

  final Color bgColor = const Color(0xFFF9F8F5);
  final Color themeColor = const Color(0xFF63A2BB);

  @override
  void initState() {
    super.initState();
    _refreshProfile();
    _fetchWishlistCount();
  }

  void _refreshProfile() {
    setState(() {
      _userProfileFuture = _profileService.getProfile();
    });
  }

  Future<void> _fetchWishlistCount() async {
    try {
      final wishlistData = await _wishlistService.getWishlist();
      if (mounted) {
        setState(() {
          _wishlistCount = wishlistData.length;
        });
      }
    } catch (e) {
      debugPrint("Gagal memuat jumlah wishlist: $e");
    }
  }

  Future<void> _handleLogout() async {
    final navigator = Navigator.of(context);

    bool confirmLogout =
        await showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(
              AppLocalizations.translate('logout_confirm_title'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            content: Text(
              AppLocalizations.translate('logout_confirm_desc'),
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
                  AppLocalizations.translate('logout'),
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

    if (!confirmLogout) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('access_token');
    await prefs.remove('userName');
    await prefs.remove('userRole');

    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const LoginPage()),
      (Route<dynamic> route) => false,
    );
  }

  void _showLanguageBottomSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(30),
          topRight: Radius.circular(30),
        ),
      ),
      builder: (ctx) {
        final currentLocale = LanguageService.instance.currentLanguage;
        return Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppLocalizations.translate('select_language'),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const Divider(),
              const SizedBox(height: 16),
              
              // English
              ListTile(
                leading: const Icon(Icons.language, color: Colors.blue),
                title: Text(AppLocalizations.translate('english')),
                trailing: currentLocale == 'en'
                    ? Icon(Icons.check_circle, color: themeColor)
                    : null,
                onTap: () async {
                  await LanguageService.instance.setLanguage('en');
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                  }
                  setState(() {});
                },
              ),
              const Divider(),
              
              // Indonesian
              ListTile(
                leading: const Icon(Icons.language, color: Colors.red),
                title: Text(AppLocalizations.translate('indonesian')),
                trailing: currentLocale == 'id'
                    ? Icon(Icons.check_circle, color: themeColor)
                    : null,
                onTap: () async {
                  await LanguageService.instance.setLanguage('id');
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                  }
                  setState(() {});
                },
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        automaticallyImplyLeading: false,
        toolbarHeight: 80,
        title: Padding(
          padding: const EdgeInsets.only(left: 8.0, top: 16.0),
          child: Text(
            AppLocalizations.translate('account'),
            style: const TextStyle(
              color: Colors.black,
              fontSize: 32,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(top: 16.0),
            child: CircularIconButton(
              icon: Icons.notifications_none,
              onTap: () {},
            ),
          ),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(top: 16.0),
            child: CircularIconButton(
              icon: Icons.settings_outlined,
              onTap: () {},
            ),
          ),
          const SizedBox(width: 24),
        ],
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _userProfileFuture,
        builder: (builderCtx, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator(color: themeColor));
          } else if (snapshot.hasError) {
            return Center(
              child: Text(
                "${AppLocalizations.translate('failed_load_profile')}: ${snapshot.error}",
              ),
            );
          }

          final userData = snapshot.data?['user'];

          userName = userData?['name'] ?? 'User';
          userEmail = userData?['email'] ?? '';
          userPhone = userData?['no_hp'] ?? userData?['phone'] ?? '';
          String? userPhotoUrl = userData?['photo'];

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                const SizedBox(height: 20),

                Center(
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 15,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: CircleAvatar(
                      radius: 50,
                      backgroundColor: Colors.grey.shade200,
                      backgroundImage: userPhotoUrl != null
                          ? NetworkImage(userPhotoUrl)
                          : null,
                      child: userPhotoUrl == null
                          ? const Icon(Icons.person, size: 50, color: Colors.grey)
                          : null,
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                Text(
                  userName,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  userEmail,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),

                const SizedBox(height: 40),

                ProfileMenuGroup(
                  children: [
                    ProfileMenuItem(
                      icon: Icons.person_outline,
                      title: AppLocalizations.translate('profile_details'),
                      themeColor: themeColor,
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const ProfileDetailsPage(),
                          ),
                        );
                        _refreshProfile();
                      },
                    ),
                    const ProfileMenuDivider(),
                    ProfileMenuItem(
                      icon: Icons.receipt_long_outlined,
                      title: AppLocalizations.translate('order_history'),
                      themeColor: themeColor,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const OrdersPage(),
                          ),
                        );
                      },
                    ),
                    const ProfileMenuDivider(),
                    ProfileMenuItem(
                      icon: Icons.local_offer_outlined,
                      title: AppLocalizations.translate('my_vouchers'),
                      themeColor: themeColor,
                      trailingText: LanguageService.instance.currentLanguage == 'en' ? "3 New" : "3 Baru",
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const VouchersPage(),
                          ),
                        );
                      },
                    ),
                    const ProfileMenuDivider(),
                    ProfileMenuItem(
                      icon: Icons.favorite_border,
                      title: AppLocalizations.translate('saved_wishlist'),
                      trailingText: "$_wishlistCount",
                      themeColor: themeColor,
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const WishlistPage(),
                          ),
                        );
                        _fetchWishlistCount();
                      },
                    ),
                    const ProfileMenuDivider(),
                    ProfileMenuItem(
                      icon: Icons.location_on_outlined,
                      title: AppLocalizations.translate('shipping_address'),
                      themeColor: themeColor,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const AddressListPage(),
                          ),
                        );
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                ProfileMenuGroup(
                  children: [
                    ProfileMenuItem(
                      icon: Icons.credit_card_outlined,
                      title: AppLocalizations.translate('payment_methods'),
                      themeColor: themeColor,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const PaymentMethodsPage(),
                          ),
                        );
                      },
                    ),
                    const ProfileMenuDivider(),
                    ProfileMenuItem(
                      icon: Icons.security_outlined,
                      title: AppLocalizations.translate('security'),
                      themeColor: themeColor,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const ChangePasswordPage(),
                          ),
                        );
                      },
                    ),
                    const ProfileMenuDivider(),
                    // --- MENU LANGUAGE KUSTOM BARU ---
                    ProfileMenuItem(
                      icon: Icons.language_outlined,
                      title: AppLocalizations.translate('language'),
                      themeColor: themeColor,
                      trailingText: LanguageService.instance.currentLanguage == 'en'
                          ? "English"
                          : "Bahasa Indonesia",
                      onTap: _showLanguageBottomSheet,
                    ),
                    const ProfileMenuDivider(),
                    ProfileMenuItem(
                      icon: Icons.help_outline,
                      title: AppLocalizations.translate('help_center'),
                      themeColor: themeColor,
                      onTap: () {},
                    ),
                    const ProfileMenuDivider(),
                    ProfileMenuItem(
                      icon: Icons.power_settings_new,
                      title: AppLocalizations.translate('logout'),
                      textColor: Colors.red,
                      iconColor: Colors.red,
                      themeColor: themeColor,
                      onTap: _handleLogout,
                    ),
                  ],
                ),

                const SizedBox(height: 100),
              ],
            ),
          );
        },
      ),
    );
  }
}
