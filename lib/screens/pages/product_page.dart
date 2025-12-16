import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/product_service.dart';
import '../../services/cart_service.dart';
import '../../providers/cart_provider.dart';

class ProductPage extends StatefulWidget {
  final String token;
  const ProductPage({super.key, required this.token});

  @override
  State<ProductPage> createState() => _ProductPageState();
}

class _ProductPageState extends State<ProductPage> {
  final TextEditingController _searchController = TextEditingController();
  late final ProductService _productService;
  final CartService _cartService = CartService();

  List<Product> _products = [];
  Map<int, int> _qty = {};
  Map<int, TextEditingController> _qtyControllers = {};
  Map<int, ProductVariation?> _selectedVariation = {};
  bool _isLoading = true;
  int _currentPage = 1;
  int _lastPage = 1;

  @override
  void initState() {
    super.initState();
    _productService = ProductService(token: widget.token);
    _fetchProducts();

    _searchController.addListener(() {
      setState(() => _currentPage = 1);
    });
  }

  Future<void> _fetchProducts({int page = 1}) async {
    setState(() => _isLoading = true);
    try {
      final result = await _productService.fetchProducts(page: page);
      if (result['success'] == true) {
        final List<dynamic> data = result['data']['data'];
        setState(() {
          _products = data.map((json) => Product.fromJson(json)).toList();
          _currentPage = result['data']['current_page'] ?? 1;
          _lastPage = result['data']['last_page'] ?? 1;

          // Initialize quantity and controllers for new products
          for (var product in _products) {
            _qty[product.id] ??= 0;
            _qtyControllers[product.id] ??=
                TextEditingController(text: _qty[product.id].toString());
          }
        });
      } else {
        setState(() => _products = []);
      }
    } catch (e) {
      debugPrint("Error fetching products: $e");
      setState(() => _products = []);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  List<Product> get _filteredProducts {
    final query = _searchController.text.toLowerCase();
    return _products
        .where((p) =>
            p.name.toLowerCase().contains(query) ||
            p.brand.toLowerCase().contains(query))
        .toList();
  }

  Future<void> _showDetails(int productId) async {
    // Show loading while fetching product details
    showDialog(
      context: context,
      builder: (_) => const Center(child: CircularProgressIndicator()),
      barrierDismissible: false,
    );

    final result = await _productService.getProduct(productId);
    Navigator.pop(context); // remove loading dialog

    if (result['success'] != true) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'] ?? "Failed to load")));
      return;
    }

    final product = Product.fromJson(result['data']);
    final PageController pageController = PageController();
    int currentPage = 0;

    Timer? timer;

    void startAutoSlide() {
      timer?.cancel();
      timer = Timer.periodic(const Duration(seconds: 3), (_) {
        if (pageController.hasClients && product.images.isNotEmpty) {
          currentPage++;
          if (currentPage >= product.images.length) currentPage = 0;
          pageController.animateToPage(
            currentPage,
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeInOut,
          );
        }
      });
    }

    startAutoSlide(); // start auto-slide initially

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => StatefulBuilder(
        builder: (context, setState) => Material(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 200,
                    child: NotificationListener<ScrollNotification>(
                      onNotification: (notification) {
                        if (notification is ScrollStartNotification) {
                          timer
                              ?.cancel(); // pause auto-slide when user starts swiping
                        } else if (notification is ScrollEndNotification) {
                          startAutoSlide(); // resume auto-slide after swipe ends
                        }
                        return false;
                      },
                      child: PageView.builder(
                        controller: pageController,
                        itemCount: product.images.length,
                        onPageChanged: (index) {
                          setState(() {
                            currentPage = index;
                          });
                        },
                        itemBuilder: (_, index) => ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            product.images[index],
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => Container(
                              color: Colors.grey[200],
                              child: const Icon(Icons.broken_image, size: 40),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Dots indicator
                  Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(product.images.length, (index) {
                        return Container(
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: currentPage == index ? 12 : 8,
                          height: currentPage == index ? 12 : 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: currentPage == index
                                ? Colors.blue
                                : Colors.grey.shade400,
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(product.name,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text("Brand: ${product.brand}"),
                  const SizedBox(height: 8),
                  Text(
                    "₱${product.displayPrice.toStringAsFixed(2)}",
                    style: const TextStyle(fontSize: 16, color: Colors.green),
                  ),
                  if (product.isSale)
                    Text(
                      "₱${product.price.toStringAsFixed(2)}",
                      style: const TextStyle(
                          fontSize: 14,
                          color: Colors.grey,
                          decoration: TextDecoration.lineThrough),
                    ),
                  const SizedBox(height: 12),
                  Text(product.description,
                      style: const TextStyle(color: Colors.black87)),
                  const SizedBox(height: 16),
                  if (product.variations.isNotEmpty)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("Variations:",
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 14)),
                        const SizedBox(height: 8),
                        ...product.variations.map((v) =>
                            Text("${v.type}: ${v.option} (Qty: ${v.qty})")),
                      ],
                    ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      timer?.cancel(); // stop auto-slide when closing
                      Navigator.pop(context);
                    },
                    child: const Text("Close"),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    timer?.cancel(); // ensure timer is canceled if modal is closed
  }

  Future<void> _addToCart(Product product,
      {ProductVariation? variation}) async {
    final qty = _qty[product.id] ?? 1;

    try {
      await _cartService.addToCart(
        token: widget.token,
        productId: product.id,
        quantity: qty,
        productVariationId: variation?.id,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              "${product.name}${variation != null ? ' (${variation.option})' : ''} added to cart ($qty)!"),
        ),
      );

      // Refresh cart items
      Provider.of<CartProvider>(context, listen: false).incrementCart(qty);

      // **Reset selected variation**
      setState(() {
        _selectedVariation[product.id] = null;
      });
    } catch (e) {
      String errorMessage = "Error adding to cart";

      // Try parsing JSON message from the exception
      try {
        final body = e.toString().split(": ").last;
        final res = jsonDecode(body);
        if (res['message'] != null) {
          errorMessage = res['message'];
        }
      } catch (_) {
        // fallback if parsing fails
        errorMessage = e.toString();
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(errorMessage)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    return Material(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: "Search products...",
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
              ),
            ),
          ),
          Expanded(
            child: _filteredProducts.isEmpty
                ? const Center(child: Text("No products found"))
                : GridView.builder(
                    padding: const EdgeInsets.all(8),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      childAspectRatio: 0.65,
                    ),
                    itemCount: _filteredProducts.length,
                    itemBuilder: (_, index) {
                      final product = _filteredProducts[index];

                      return Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Stack(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8.0),
                                    child: Image.network(
                                      product.imageUrl,
                                      height:
                                          product.productVariations.isNotEmpty
                                              ? 70
                                              : 120,
                                      width: double.infinity,
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, __, ___) => Container(
                                        height:
                                            product.productVariations.isNotEmpty
                                                ? 70
                                                : 120,
                                        color: Colors.grey[200],
                                        child: const Icon(Icons.broken_image,
                                            size: 30, color: Colors.grey),
                                      ),
                                    ),
                                  ),
                                  if (product.isSale)
                                    Positioned(
                                      top: 8,
                                      left: 8,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: Colors.red,
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          '${product.saleDiscount}% OFF',
                                          style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 8,
                                              fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Flexible(
                                child: GestureDetector(
                                  onTap: () {
                                    showDialog(
                                      context: context,
                                      builder: (_) => AlertDialog(
                                        title: const Text("Product Name"),
                                        content: Text(product.name),
                                        actions: [
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(context),
                                            child: const Text("Close"),
                                          )
                                        ],
                                      ),
                                    );
                                  },
                                  child: Text(
                                    product.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    softWrap: true,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Text(
                                    "₱${product.displayPrice.toStringAsFixed(2)}",
                                    style: const TextStyle(
                                        color: Colors.green,
                                        fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(width: 6),
                                  if (product.isSale)
                                    Text(
                                      "₱${product.price.toStringAsFixed(2)}",
                                      style: const TextStyle(
                                          color: Colors.grey,
                                          fontSize: 10,
                                          decoration:
                                              TextDecoration.lineThrough),
                                    ),
                                ],
                              ),

                              SizedBox(
                                height: product.productVariations.isNotEmpty
                                    ? 2
                                    : 8,
                              ),

                              // --- VARIATION SELECTION ---
                              if (product.productVariations.isNotEmpty)
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      spacing: 5,
                                      runSpacing: 4,
                                      children:
                                          product.productVariations.map((pv) {
                                        final isSelected =
                                            _selectedVariation[product.id]
                                                    ?.id ==
                                                pv.id;
                                        return ChoiceChip(
                                          label: Text(
                                            pv.option,
                                            style: const TextStyle(
                                                fontSize: 10), // smaller text
                                          ),
                                          selected: isSelected,
                                          onSelected: (selected) {
                                            setState(() {
                                              _selectedVariation[product.id] =
                                                  selected ? pv : null;
                                              // initialize qty controller for this variation
                                              _qty[product.id] = 1;
                                              _qtyControllers[product.id] =
                                                  TextEditingController(
                                                      text: '1');
                                            });
                                            debugPrint(
                                                "Selected Product Variation ID: ${_selectedVariation[product.id]?.id}");
                                          },
                                          selectedColor: Colors.blue.shade200,
                                          backgroundColor: Colors.grey.shade200,
                                        );
                                      }).toList(),
                                    ),
                                  ],
                                ),

                              SizedBox(
                                height: product.productVariations.isNotEmpty
                                    ? 2
                                    : 8,
                              ),

                              // Quantity Row with manual typing
                              Row(
                                mainAxisAlignment: MainAxisAlignment.start,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.remove),
                                    onPressed: () {
                                      if (_qty[product.id]! > 1) {
                                        setState(() {
                                          _qty[product.id] =
                                              _qty[product.id]! - 1;
                                          _qtyControllers[product.id]!.text =
                                              _qty[product.id].toString();
                                        });
                                      }
                                    },
                                  ),
                                  SizedBox(
                                    width: 50,
                                    child: TextField(
                                      controller: _qtyControllers[product.id],
                                      keyboardType: TextInputType.number,
                                      textAlign: TextAlign.center,
                                      decoration: const InputDecoration(
                                        border: OutlineInputBorder(),
                                        isDense: true,
                                        contentPadding:
                                            EdgeInsets.symmetric(vertical: 6),
                                      ),
                                      onChanged: (value) {
                                        final intQty = int.tryParse(value) ?? 0;
                                        setState(() {
                                          _qty[product.id] =
                                              intQty > 0 ? intQty : 0;
                                          _qtyControllers[product.id]!.text =
                                              _qty[product.id].toString();
                                          _qtyControllers[product.id]!
                                                  .selection =
                                              TextSelection.fromPosition(
                                                  TextPosition(
                                                      offset: _qtyControllers[
                                                              product.id]!
                                                          .text
                                                          .length));
                                        });
                                      },
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.add),
                                    onPressed: () {
                                      setState(() {
                                        _qty[product.id] =
                                            _qty[product.id]! + 1;
                                        _qtyControllers[product.id]!.text =
                                            _qty[product.id].toString();
                                      });
                                    },
                                  ),
                                ],
                              ),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  ElevatedButton(
                                    onPressed: () => _showDetails(product.id),
                                    style: ElevatedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 6, vertical: 4),
                                        textStyle:
                                            const TextStyle(fontSize: 12)),
                                    child: const Text("Details"),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.add_shopping_cart,
                                        color: Colors.orange),
                                    onPressed: () {
                                      final selectedVariation =
                                          _selectedVariation[product.id];
                                      if (product
                                              .productVariations.isNotEmpty &&
                                          selectedVariation == null) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                              content: Text(
                                                  "Please select a variation")),
                                        );
                                        return;
                                      }
                                      _addToCart(product,
                                          variation: selectedVariation);
                                    },
                                  ),
                                ],
                              )
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          if (_lastPage > 1)
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_lastPage, (index) {
                  final pageNumber = index + 1;
                  return InkWell(
                    onTap: () => _fetchProducts(page: pageNumber),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _currentPage == pageNumber
                            ? Colors.blue
                            : Colors.grey.shade300,
                      ),
                      child: Text(
                        "$pageNumber",
                        style: TextStyle(
                          color: _currentPage == pageNumber
                              ? Colors.white
                              : Colors.black,
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------- Product Model -----------------
class Product {
  final int id;
  final String name;
  final String imageUrl;
  final String brand;
  final double price;
  final String description;
  final bool isSale;
  final double saleDiscount;
  final List<String> images; // all images
  final List<Variation> variations; // generic variations
  final List<ProductVariation> productVariations; // API product variations

  Product({
    required this.id,
    required this.name,
    required this.imageUrl,
    required this.brand,
    required this.price,
    required this.description,
    this.isSale = false,
    this.saleDiscount = 0,
    required this.images,
    required this.variations,
    required this.productVariations,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    final isSale = json['is_sale'] == 1;
    final discount = double.tryParse(json['sale_discount'].toString()) ?? 0;

    // Parse product_variations
    final List<ProductVariation> productVariations = [];
    if (json['product_variations'] != null) {
      for (var pv in json['product_variations']) {
        final v = pv['variation'];
        if (v != null) {
          productVariations.add(ProductVariation.fromJson(pv));
        }
      }
    }

    // Parse images
    final images = <String>[];
    if (json['product_images'] != null) {
      for (var img in json['product_images']) {
        images.add(img['image']);
      }
    }
    if (json['image'] != null && json['image'] != '') {
      images.insert(0, json['image']);
    }

    // Parse variations
    final variations = <Variation>[];
    if (json['variations'] != null) {
      for (var v in json['variations']) {
        variations.add(Variation.fromJson(v));
      }
    }

    return Product(
      id: json['id'],
      name: json['name'] ?? '',
      brand: json['category']?['name'] ?? '',
      price: double.tryParse(json['price'].toString()) ?? 0.0,
      imageUrl: json['image'] ?? 'https://via.placeholder.com/150',
      description: json['description'] ?? 'No description available',
      isSale: isSale,
      saleDiscount: discount,
      images: images,
      variations: variations,
      productVariations: productVariations,
    );
  }

  double get displayPrice {
    if (isSale && saleDiscount > 0) {
      return price - (price * saleDiscount / 100);
    }
    return price;
  }
}

// ---------------- Generic Variation Model -----------------
class Variation {
  final String type;
  final String option;
  final int qty;

  Variation({
    required this.type,
    required this.option,
    required this.qty,
  });

  factory Variation.fromJson(Map<String, dynamic> json) {
    return Variation(
      type: json['variation_type'] ?? '',
      option: json['variation_option'] ?? '',
      qty: json['pivot']?['qty'] ?? 0,
    );
  }
}

// ---------------- Product Variation Model -----------------
class ProductVariation {
  final int id;
  final int productId;
  final String type;
  final String option;
  final int qty;

  ProductVariation({
    required this.id,
    required this.productId,
    required this.type,
    required this.option,
    required this.qty,
  });

  factory ProductVariation.fromJson(Map<String, dynamic> json) {
    final variation = json['variation'] ?? {};
    return ProductVariation(
      id: json['id'],
      productId: json['product_id'],
      type: variation['variation_type'] ?? '',
      option: variation['variation_option'] ?? '',
      qty: json['current_stock'] ?? 0,
    );
  }
}
