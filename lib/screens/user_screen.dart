import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:salomon_bottom_bar/salomon_bottom_bar.dart';
import 'package:badges/badges.dart' as badges;
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../services/auth_service.dart';
import '../providers/cart_provider.dart';
import '../providers/order_provider.dart';
import '../providers/makeup_cam_provider.dart';
import 'login_screen.dart';
import 'pages/home_page.dart';
import 'pages/product_page.dart';
import 'pages/makeup_cam_page.dart';
import 'pages/profile_page.dart';
import 'pages/cart_page.dart';
import 'pages/notification_page.dart';
import 'pages/order_page.dart';
import 'pages/chat_page.dart';

class UserScreen extends StatefulWidget {
  final String token;
  final String userName;
  final int initialIndex;

  const UserScreen(
      {super.key,
      required this.token,
      required this.userName,
      this.initialIndex = 0});

  @override
  State<UserScreen> createState() => _UserScreenState();
}

class _UserScreenState extends State<UserScreen> {
  final AuthService _authService = AuthService();
  int _selectedIndex = 0;
  String? userProfileUrl;
  bool isResetRequired = false;

  late List<Widget> _screens;
  final List<String?> _titles = [
    "Dashboard",
    "Makeup AR Cam",
    "Products",
    "Profile"
  ];

  @override
  void initState() {
    super.initState();

    _selectedIndex = widget.initialIndex;

    _screens = [
      HomePage(token: widget.token, userName: widget.userName),
      const MakeupCamPage(),
      ProductPage(token: widget.token),
      ProfilePage(token: widget.token),
    ];

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // Get providers **before** any async gap
      final cartProvider = context.read<CartProvider>();
      final orderProvider = context.read<OrderProvider>();

      // Get profile data
      final profileData = await _authService.getProfile(widget.token);
      if (!mounted) return;

      setState(() {
        userProfileUrl = profileData['profile'];
        if (profileData['is_reset'] == 0) isResetRequired = true;
      });

      if (isResetRequired) _showResetPasswordModal();

      // Use providers after async safely
      cartProvider.setToken(widget.token);
      await cartProvider.loadCartCount();

      orderProvider.setToken(widget.token);
      await orderProvider.loadNotificationCount();
    });
  }

  void _showResetPasswordModal() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text("Action Required"),
        content: const Text("Please reset your password before continuing."),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                isResetRequired = false;
                _selectedIndex = 3;
              });
            },
            child: const Text("Reset Password"),
          ),
        ],
      ),
    );
  }

  void _onMenuSelected(String value) async {
    if (value == "logout") {
      final camProvider = context.read<MakeupCamProvider>();
      final result = await _authService.logout(camProvider: camProvider);
      if (!mounted) return;

      if (result["success"] == true) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(result["message"] ?? "Logout failed")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartProvider = context.watch<CartProvider>();
    final orderProvider = context.watch<OrderProvider>();

    return Scaffold(
      appBar: _titles[_selectedIndex] != null
          ? AppBar(
              title: Text(_titles[_selectedIndex]!),
              actions: [
                // Cart Icon with Badge
                IconButton(
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CartPage(
                            token: widget.token, userName: widget.userName),
                      ),
                    );
                    cartProvider
                        .loadCartCount(); // refresh cart count on return
                  },
                  icon: badges.Badge(
                    alignment: AlignmentDirectional.topEnd,
                    badgeContent: Text(
                      "${cartProvider.cartCount}",
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                    child: const Icon(Icons.shopping_cart, size: 28),
                  ),
                ),

                // Notification Icon with Badge
                IconButton(
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => NotificationPage(token: widget.token),
                      ),
                    );
                    orderProvider
                        .loadNotificationCount(); // refresh cart count on return
                  },
                  icon: badges.Badge(
                    alignment: AlignmentDirectional.topEnd,
                    badgeContent: Text(
                      "${orderProvider.noticationCount}",
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                    child: const Icon(Icons.notifications, size: 28),
                  ),
                ),

                // Orders Icon without Badge
                IconButton(
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => OrderPage(token: widget.token),
                      ),
                    );
                  },
                  icon: const Icon(Icons.shopping_bag, size: 28),
                ),
                // Profile / Logout
                PopupMenuButton<String>(
                  onSelected: _onMenuSelected,
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: "logout", child: Text("Logout"))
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
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.deepPurple,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ChatPage(
                token: widget.token,
                apiKey: "AIzaSyA0s4uaelJjav15gR8_QfWM3S09McRQug4",
              ),
            ),
          );
        },
        child: const Padding(
          padding: EdgeInsets.only(right: 8),
          child: Icon(
            FontAwesomeIcons.robot,
            color: Colors.white,
            size: 28,
          ),
        ),
      ),
      bottomNavigationBar: SalomonBottomBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          if (isResetRequired) return;
          setState(() => _selectedIndex = index);
        },
        items: [
          SalomonBottomBarItem(
            icon: const Icon(Icons.home),
            title: const Text("Dashboard"),
            selectedColor: Colors.purple,
          ),
          SalomonBottomBarItem(
            icon: Icon(FontAwesomeIcons.camera),
            title: const Text("Makeup Cam"),
            selectedColor: Colors.pink,
          ),
          SalomonBottomBarItem(
            icon: const Icon(Icons.shop),
            title: const Text("Products"),
            selectedColor: Colors.orange,
          ),
          SalomonBottomBarItem(
            icon: const Icon(Icons.person),
            title: const Text("Profile"),
            selectedColor: Colors.teal,
          ),
        ],
      ),
    );
  }
}
