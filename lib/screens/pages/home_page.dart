import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:carousel_slider/carousel_slider.dart';
import '../../services/auth_service.dart';

class HomePage extends StatefulWidget {
  final String token;
  final String userName;

  const HomePage({super.key, required this.token, required this.userName});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Future<Map<String, dynamic>> _dashboardTotals;
  List<dynamic> _reviews = [];
  bool _isLoadingReviews = false;

  int? selectedRating;
  int? selectedMonth;
  int? selectedYear;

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
      final data = jsonDecode(response.body);
      _reviews = data['reviews'] ?? [];
      return data;
    } else {
      throw Exception('Failed to load dashboard totals');
    }
  }

  Future<void> _applyFilters() async {
    setState(() {
      _isLoadingReviews = true;
    });

    try {
      final filteredData = await AuthService().fetchFilteredReviews(
        token: widget.token,
        rating: selectedRating,
        month: selectedMonth,
        year: selectedYear,
      );

      setState(() {
        _reviews = filteredData['reviews'] ?? [];
      });
    } catch (e) {
      debugPrint("Error fetching filtered reviews: $e");
    } finally {
      setState(() {
        _isLoadingReviews = false;
      });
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
        final saleProducts = (data['saleproducts'] ?? []) as List;
        final topreviews = (data['topreviews'] ?? []) as List;

        // 🔹 Define months and dynamic years
        final List<String> months = [
          "January",
          "February",
          "March",
          "April",
          "May",
          "June",
          "July",
          "August",
          "September",
          "October",
          "November",
          "December"
        ];
        final int currentYear = DateTime.now().year;
        final List<int> years = List.generate(6, (i) => currentYear - 5 + i);

        return RefreshIndicator(
          onRefresh: () async {
            setState(() {
              _dashboardTotals = fetchDashboardTotals();
            });
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  // 🔹 Welcome Section
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.purple.shade50,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        Text(
                          "Hi, ${widget.userName}! 👋✨",
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.purple.shade800,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          "Welcome to MonAR Beauty — your AR makeup experience starts here 💄",
                          style: TextStyle(fontSize: 15, color: Colors.black87),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // 🔹 Top Rated Products Carousel
                  if (topreviews.isNotEmpty)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.all(12.0),
                          child: Text(
                            "Top Rated Products",
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                        ),
                        CarouselSlider(
                          options: CarouselOptions(
                            height: 220,
                            autoPlay: true,
                            enlargeCenterPage: true,
                            viewportFraction: 0.9,
                          ),
                          items: topreviews.where((product) {
                            final avgRating = double.tryParse(
                                  product['reviews_avg_rating']?.toString() ??
                                      "0",
                                ) ??
                                0;
                            return avgRating >=
                                4.0; // ✅ Show only 4.0 and above
                          }).map<Widget>((product) {
                            final image = product['image'] ??
                                "https://via.placeholder.com/300x200";
                            final name = product['name'] ?? "Unknown";
                            final avgRating = double.tryParse(
                                  product['reviews_avg_rating']?.toString() ??
                                      "0",
                                ) ??
                                0;

                            return ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.network(image, fit: BoxFit.contain),
                                  Container(
                                    decoration: const BoxDecoration(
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
                                  Center(
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          name,
                                          style: const TextStyle(
                                            fontSize: 22,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            const Icon(Icons.star,
                                                color: Colors.yellowAccent),
                                            const SizedBox(width: 4),
                                            Text(
                                              "${avgRating.toStringAsFixed(1)} / 5.0",
                                              style: const TextStyle(
                                                fontSize: 18,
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

                  const SizedBox(height: 24),

                  // 🔹 Sale Products Carousel
                  if (saleProducts.isNotEmpty)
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
                                    product['sale_discount']?.toString() ??
                                        "0") ??
                                0;
                            final discountedPrice =
                                price - (price * (discount / 100));

                            return ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.network(image, fit: BoxFit.contain),
                                  Container(
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [
                                          Colors.black54,
                                          Colors.transparent
                                        ],
                                        begin: Alignment.bottomCenter,
                                        end: Alignment.topCenter,
                                      ),
                                    ),
                                  ),
                                  Center(
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(name,
                                            style: const TextStyle(
                                                fontSize: 22,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.white)),
                                        const SizedBox(height: 6),
                                        Text(
                                          discount > 0
                                              ? "₱${discountedPrice.toStringAsFixed(2)} (was ₱${price.toStringAsFixed(2)})"
                                              : "₱${price.toStringAsFixed(2)}",
                                          style: const TextStyle(
                                              fontSize: 18,
                                              color: Colors.yellowAccent),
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

                  const SizedBox(height: 24),

                  // 🔹 Product Reviews Section (Filtered dynamically)
                  Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("Product Reviews",
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 10),

                        // 🔸 Filters
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            DropdownButton<int>(
                              hint: const Text("Rating"),
                              value: selectedRating,
                              items: [5, 4, 3, 2, 1]
                                  .map((r) => DropdownMenuItem(
                                        value: r,
                                        child: Text("$r ⭐"),
                                      ))
                                  .toList(),
                              onChanged: (value) {
                                setState(() => selectedRating = value);
                                _applyFilters();
                              },
                            ),
                            DropdownButton<int>(
                              hint: const Text("Month"),
                              value: selectedMonth,
                              items: List.generate(12, (i) => i + 1)
                                  .map((m) => DropdownMenuItem(
                                        value: m,
                                        child: Text(months[m - 1]),
                                      ))
                                  .toList(),
                              onChanged: (value) {
                                setState(() => selectedMonth = value);
                                _applyFilters();
                              },
                            ),
                            DropdownButton<int>(
                              hint: const Text("Year"),
                              value: selectedYear,
                              items: years
                                  .map((y) => DropdownMenuItem(
                                        value: y,
                                        child: Text("$y"),
                                      ))
                                  .toList(),
                              onChanged: (value) {
                                setState(() => selectedYear = value);
                                _applyFilters();
                              },
                            ),
                          ],
                        ),

                        const SizedBox(height: 10),

                        // 🔸 Review List
                        if (_isLoadingReviews)
                          const Center(
                              child: Padding(
                            padding: EdgeInsets.all(20),
                            child: CircularProgressIndicator(),
                          ))
                        else if (_reviews.isEmpty)
                          const Center(
                              child: Padding(
                            padding: EdgeInsets.all(20),
                            child: Text("No reviews found.",
                                style: TextStyle(
                                    fontSize: 16, color: Colors.grey)),
                          ))
                        else
                          ..._reviews.map<Widget>((review) {
                            final productName =
                                review['product']?['name'] ?? "Unknown Product";
                            final rating = review['rating'] ?? 0;
                            final comment =
                                review['comment'] ?? "No comment provided";
                            final userName =
                                review['user']?['name'] ?? "Anonymous";
                            final userImage = review['user']?['profile'];

                            return Card(
                              elevation: 3,
                              margin: const EdgeInsets.only(bottom: 12),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16)),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 20,
                                          backgroundImage: userImage != null
                                              ? NetworkImage(userImage)
                                              : null,
                                          child: userImage == null
                                              ? const Icon(Icons.person)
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
                                    Text(productName,
                                        style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600)),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: List.generate(
                                        5,
                                        (i) => Icon(
                                          i < rating
                                              ? Icons.star
                                              : Icons.star_border,
                                          color: Colors.amber,
                                          size: 18,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(comment,
                                        style: const TextStyle(
                                            fontSize: 14,
                                            color: Colors.black87)),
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
            ),
          ),
        );
      },
    );
  }
}
