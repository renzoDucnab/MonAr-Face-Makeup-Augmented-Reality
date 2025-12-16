import 'package:flutter/material.dart';
import 'login_screen.dart';
import 'pages/dashboard_page.dart';
import 'pages/crud_user_page.dart';
import 'pages/crud_seller_page.dart';
import 'pages/profile_page.dart';
import 'pages/crud_bank_page.dart';
import '../services/auth_service.dart';

class SuperAdminScreen extends StatefulWidget {
  final String token;
  const SuperAdminScreen({super.key, required this.token});

  @override
  State<SuperAdminScreen> createState() => _SuperAdminScreenState();
}

class _SuperAdminScreenState extends State<SuperAdminScreen> {
  final AuthService _authService = AuthService();
  int _selectedIndex = 0;
  late List<Widget> _screens;
  final List<String?> _titles = ["Dashboard", "Users", "Sellers", "Profile"];

  String? userProfileUrl; // URL of user profile picture

  @override
  void initState() {
    super.initState();
    _screens = [
      DashboardPage(token: widget.token, role: "superadmin"),
      CrudUsersPage(token: widget.token),
      CrudSellerPage(token: widget.token),
      ProfilePage(token: widget.token),
    ];

    _loadUserProfile();
  }

  Future<void> _loadUserProfile() async {
    final profileData = await _authService.getProfile(widget.token);
    setState(() {
      userProfileUrl = profileData['profile'];
    });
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
                        builder: (_) => CrudBankPage(token: widget.token),
                      ),
                    );
                  },
                  icon: const Icon(Icons.qr_code, size: 28),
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
            icon: Icon(Icons.verified_user),
            label: "Users",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.supervised_user_circle),
            label: "Sellers",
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
