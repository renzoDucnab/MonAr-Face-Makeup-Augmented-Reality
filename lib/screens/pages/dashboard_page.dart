import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:carousel_slider/carousel_slider.dart';
import 'pending_order_page.dart';
import 'completed_order_page.dart';
import '../admin_screen.dart';

class DashboardPage extends StatefulWidget {
  final String token;
  final String role; // ✅ role for admin / superadmin

  const DashboardPage({super.key, required this.token, required this.role});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late Future<Map<String, dynamic>> _dashboardTotals;

  @override
  void initState() {
    super.initState();
    _dashboardTotals = fetchDashboardTotals();
  }

  Future<Map<String, dynamic>> fetchDashboardTotals() async {
    final url = Uri.parse(
        "https://rgptechsolution.net/monar_api/public/api/dashboard-totals");

    final response = await http.get(
      url,
      headers: {
        "Accept": "application/json",
        "Authorization": "Bearer ${widget.token}",
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to load dashboard totals');
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _dashboardTotals,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text("Error: ${snapshot.error}"));
        }

        final data = snapshot.data ?? {};
        final products = data['products']?.toString() ?? "0";
        final categories = data['categories']?.toString() ?? "0";
        final users = data['users']?.toString() ?? "0";
        final verifiedUsers = data['userverified']?.toString() ?? "0";
        final pendingOrders = data['pending_order']?.toString() ?? "0";
        final completedOrders = data['completed_order']?.toString() ?? "0";

        final saleProducts = (data['saleproducts'] ?? []) as List;
        final reviews = (data['reviews'] ?? []) as List;

        // 🔹 Role-based cards
        List<Widget> dashboardCards = [];
        if (widget.role == "superadmin") {
          dashboardCards = [
            _DashboardCard(
              title: "Products",
              value: products,
              icon: Icons.shopping_bag,
              color: Colors.blue,
              token: widget.token,
              role: widget.role,
            ),
            _DashboardCard(
              title: "Categories",
              value: categories,
              icon: Icons.category,
              color: Colors.orange,
              token: widget.token,
              role: widget.role,
            ),
            _DashboardCard(
              title: "Users",
              value: users,
              icon: Icons.people,
              color: Colors.green,
              token: widget.token,
              role: widget.role,
            ),
            _DashboardCard(
              title: "Verified Users",
              value: verifiedUsers,
              icon: Icons.verified,
              color: Colors.purple,
              token: widget.token,
              role: widget.role,
            ),
          ];
        } else if (widget.role == "admin") {
          dashboardCards = [
            _DashboardCard(
              title: "Products",
              value: products,
              icon: Icons.shopping_bag,
              color: Colors.blue,
              token: widget.token,
              role: widget.role,
            ),
            _DashboardCard(
              title: "Categories",
              value: categories,
              icon: Icons.category,
              color: Colors.orange,
              token: widget.token,
              role: widget.role,
            ),
            _DashboardCard(
              title: "Pending Orders",
              value: pendingOrders,
              icon: Icons.pending_actions,
              color: Colors.red,
              token: widget.token,
              role: widget.role,
            ),
            _DashboardCard(
              title: "Completed Orders",
              value: completedOrders,
              icon: Icons.check_circle,
              color: Colors.teal,
              token: widget.token,
              role: widget.role,
            ),
          ];
        }

        return RefreshIndicator(
          onRefresh: () async {
            setState(() {
              _dashboardTotals = fetchDashboardTotals();
            });
          },
          child: ListView(
            children: [
              // 🔹 Cards Grid
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  children: dashboardCards,
                ),
              ),

              const SizedBox(height: 20),

              // 🔹 Carousel of Sale Products (Admin only)
              if (widget.role == "admin" && saleProducts.isNotEmpty)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.all(12.0),
                      child: Text("Sale Products",
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold)),
                    ),
                    CarouselSlider(
                      options: CarouselOptions(
                        height: 220,
                        autoPlay: true,
                        enlargeCenterPage: true,
                        viewportFraction: 0.9,
                      ),
                      items: saleProducts.map<Widget>((product) {
                        final image = product['image'] ??
                            "https://via.placeholder.com/300x200";
                        final name = product['name'] ?? "Unknown";
                        final price = double.tryParse(
                                product['price']?.toString() ?? "0") ??
                            0;
                        final discount = double.tryParse(
                                product['sale_discount']?.toString() ?? "0") ??
                            0;

                        final discountedPrice =
                            price - (price * (discount / 100));

                        return ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              // 🔹 Full image with no cut (letterboxed left/right if needed)
                              Container(
                                color: Colors.black,
                                child: Image.network(
                                  image,
                                  fit: BoxFit.contain, // ✅ not cut
                                  width: double.infinity,
                                ),
                              ),
                              // 🔹 Gradient overlay
                              Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  gradient: LinearGradient(
                                    colors: [
                                      Colors.black54,
                                      Colors.transparent
                                    ],
                                    begin: Alignment.bottomCenter,
                                    end: Alignment.topCenter,
                                  ),
                                ),
                              ),
                              // 🔹 Title + price center
                              Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(name,
                                        style: const TextStyle(
                                            fontSize: 22,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white)),
                                    const SizedBox(height: 6),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        if (discount > 0) ...[
                                          Text(
                                            "₱${price.toStringAsFixed(2)}",
                                            style: const TextStyle(
                                              fontSize: 16,
                                              color: Colors.white70,
                                              decoration:
                                                  TextDecoration.lineThrough,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            "₱${discountedPrice.toStringAsFixed(2)}",
                                            style: const TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.yellowAccent,
                                            ),
                                          ),
                                        ] else
                                          Text(
                                            "₱${price.toStringAsFixed(2)}",
                                            style: const TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),

              const SizedBox(height: 20),

              // 🔹 Reviews (Admin only)
              if (widget.role == "admin" && reviews.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("My Product Reviews",
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      ...reviews.map<Widget>((review) {
                        final productName =
                            review['product']?['name'] ?? "Unknown Product";
                        final rating = review['rating']?.toString() ?? "0";
                        final comment =
                            review['comment'] ?? "No comment provided";

                        final userName = review['user']?['name'] ?? "Anonymous";
                        final userImage = review['user']?['profile_image'];

                        return Card(
                          elevation: 4,
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(color: Colors.grey.shade200),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(14.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // 🔹 User info row
                                Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 20,
                                      backgroundImage: userImage != null
                                          ? NetworkImage(userImage)
                                          : null,
                                      child: userImage == null
                                          ? const Icon(Icons.person, size: 24)
                                          : null,
                                    ),
                                    const SizedBox(width: 10),
                                    Text(userName,
                                        style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold)),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                // 🔹 Product name
                                Text(productName,
                                    style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600)),
                                const SizedBox(height: 6),
                                // 🔹 Rating stars
                                Row(
                                  children: List.generate(
                                    5,
                                    (index) => Icon(
                                      index < (int.tryParse(rating) ?? 0)
                                          ? Icons.star
                                          : Icons.star_border,
                                      color: Colors.amber,
                                      size: 18,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                // 🔹 Comment
                                Text(comment,
                                    style: const TextStyle(
                                        fontSize: 14, color: Colors.black87)),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _DashboardCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final String token;
  final String role;

  const _DashboardCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.token,
    required this.role,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 6,
      shadowColor: color.withOpacity(0.4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: color.withOpacity(0.2)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: role == "admin"
              ? () {
                  switch (title) {
                    case "Products":
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(
                          builder: (context) =>
                              AdminScreen(token: token, initialIndex: 1),
                        ),
                        (route) => false,
                      );
                      break;
                    case "Categories":
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(
                          builder: (context) =>
                              AdminScreen(token: token, initialIndex: 2),
                        ),
                        (route) => false,
                      );
                      break;
                    case "Pending Orders":
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => PendingOrderPage(token: token)),
                      );
                      break;
                    case "Completed Orders":
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => CompletedOrderPage(token: token)),
                      );
                      break;
                    default:
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("$title clicked")),
                      );
                  }
                }
              : null, // Disabled if not admin
          child: Padding(
            padding: const EdgeInsets.all(18.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: color.withOpacity(0.15),
                  child: Icon(icon, size: 32, color: color),
                ),
                const SizedBox(height: 12),
                Text(value,
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.bold)),
                Text(title, style: const TextStyle(fontSize: 16)),
                const SizedBox(height: 8),
                if (role == "admin")
                  const Icon(Icons.arrow_forward_ios,
                      size: 16, color: Colors.grey),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
