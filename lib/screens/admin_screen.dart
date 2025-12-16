import 'package:flutter/material.dart';
import 'login_screen.dart';
import 'pages/dashboard_page.dart';
import 'pages/crud_product_page.dart';
import 'pages/crud_variant_page.dart';
import 'pages/inventory_page.dart';
import 'pages/report_page.dart';
import 'pages/crud_categories_page.dart';
import 'pages/profile_page.dart';
import '../services/auth_service.dart';

class AdminScreen extends StatefulWidget {
  final String token;
  final int initialIndex;
  const AdminScreen({super.key, required this.token, this.initialIndex = 0});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final AuthService _authService = AuthService();
  int _selectedIndex = 0;
  late List<Widget> _screens;
  final List<String?> _titles = [
    "Dashboard",
    "Products",
    "Categories",
    "Profile"
  ];

  String? userProfileUrl;
  bool isResetRequired = false;

  @override
  void initState() {
    super.initState();

    _selectedIndex = widget.initialIndex;

    _screens = [
      DashboardPage(token: widget.token, role: "admin"),
      CrudProductPage(token: widget.token),
      CrudCategoriesPage(token: widget.token),
      ProfilePage(token: widget.token),
    ];

    _loadUserProfile();
  }

  Future<void> _loadUserProfile() async {
    final profileData = await _authService.getProfile(widget.token);
    setState(() {
      userProfileUrl = profileData['profile'];
    });

    if (profileData['is_reset'] == 0) {
      setState(() {
        isResetRequired = true;
      });
      _showResetPasswordModal();
    }
  }

  void _showResetPasswordModal() {
    showDialog(
      context: context,
      barrierDismissible: false, // Prevent closing by tapping outside
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text("Action Required"),
          content: const Text("Please reset your password before continuing."),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context); // Close modal
                setState(() {
                  isResetRequired = false; // Allow navigation
                  _selectedIndex = 3; // Go to Profile tab
                });
              },
              child: const Text("Reset Password"),
            ),
          ],
        );
      },
    );
  }

  void _onMenuSelected(String value) async {
    if (value == "logout") {
      final result = await _authService.logout();
      if (mounted) {
        if (result["success"]) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const LoginScreen()),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(result["message"] ?? "Logout failed")),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _titles[_selectedIndex] != null
          ? AppBar(
              title: Text(_titles[_selectedIndex]!),
              actions: [
                IconButton(
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CrudVariantPage(token: widget.token),
                      ),
                    );
                  },
                  icon: const Icon(Icons.palette, size: 28),
                ),
                IconButton(
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => InventoryPage(token: widget.token),
                      ),
                    );
                  },
                  icon: const Icon(Icons.storage, size: 28),
                ),
                IconButton(
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ReportPage(token: widget.token),
                      ),
                    );
                  },
                  icon: const Icon(Icons.area_chart_outlined, size: 28),
                ),
                PopupMenuButton<String>(
                  onSelected: _onMenuSelected,
                  itemBuilder: (BuildContext context) => [
                    const PopupMenuItem(
                      value: "logout",
                      child: Text("Logout"),
                    ),
                  ],
                  child: Padding(
                    padding: const EdgeInsets.only(right: 16.0),
                    child: CircleAvatar(
                      radius: 16,
                      backgroundImage: userProfileUrl != null
                          ? NetworkImage(userProfileUrl!)
                          : null,
                      child: userProfileUrl == null
                          ? const Icon(Icons.account_circle, size: 32)
                          : null,
                    ),
                  ),
                ),
              ],
            )
          : null,
      body: _screens[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: Colors.blue,
        unselectedItemColor: Colors.grey,
        currentIndex: _selectedIndex,
        onTap: (index) {
          if (isResetRequired) return; // Prevent switching tabs
          setState(() {
            _selectedIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: "Dashboard",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_bag),
            label: "Products",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.category),
            label: "Categories",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: "Profile",
          ),
        ],
      ),
    );
  }
}
