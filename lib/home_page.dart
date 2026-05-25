import 'package:flutter/material.dart';
import 'home_content.dart';
import 'category_page.dart';
import 'wishlist_page.dart';
import 'profile_page.dart';
import 'services/language_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;
  late final List<Widget> _pages;

  final Color bgColor = const Color(0xFFF9F8F5);
  // --- HANYA BARIS INI YANG DIUBAH (Warna Biru #63A2BB) ---
  final Color themeColor = const Color(0xFF63A2BB);

  @override
  void initState() {
    super.initState();
    _pages = [
      const HomeContent(),
      const CategoryPage(),
      const WishlistPage(),
      const ProfilePage(),
    ];
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgColor,
      extendBody: true,
      appBar: null,
      body: _pages[_selectedIndex],
      bottomNavigationBar: _buildStyloBottomNav(),
    );
  }

  Widget _buildStyloBottomNav() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 16, left: 24, right: 24),
        child: Container(
          height: 65,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(40),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildNavItem(Icons.home_outlined, Icons.home, AppLocalizations.translate('home'), 0),
              _buildNavItem(
                Icons.grid_view,
                Icons.grid_view_rounded,
                AppLocalizations.translate('categories'),
                1,
              ),
              _buildNavItem(
                Icons.favorite_border,
                Icons.favorite,
                AppLocalizations.translate('wishlist'),
                2,
              ),
              _buildNavItem(Icons.person_outline, Icons.person, AppLocalizations.translate('profile'), 3),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(
    IconData icon,
    IconData activeIcon,
    String label,
    int index,
  ) {
    bool isSelected = _selectedIndex == index;
    return GestureDetector(
      onTap: () => _onItemTapped(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        padding: EdgeInsets.symmetric(
          horizontal: isSelected ? 20.0 : 12.0,
          vertical: 12.0,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? themeColor
              : Colors.transparent, // --- Menggunakan warna biru di sini ---
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(
          children: [
            Icon(
              isSelected ? activeIcon : icon,
              color: isSelected ? Colors.white : Colors.grey.shade500,
              size: 24,
            ),
            if (isSelected) ...[
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
