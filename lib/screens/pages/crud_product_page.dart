import 'package:flutter/material.dart';
import '../../services/product_service.dart';
import 'crud_product_form_page.dart';

class CrudProductPage extends StatefulWidget {
  final String token;

  const CrudProductPage({super.key, required this.token});

  @override
  State<CrudProductPage> createState() => _CrudProductPageState();
}

class _CrudProductPageState extends State<CrudProductPage> {
  late ProductService _productService;
  List<Map<String, dynamic>> _products = [];
  List<Map<String, dynamic>> _filteredProducts = [];
  bool _isLoading = true;
  bool _hasError = false;
  String _errorMessage = "";

  int _currentPage = 1;
  int _totalPages = 1;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _productService = ProductService(token: widget.token);
    fetchProducts();
  }

  Future<void> fetchProducts({int page = 1}) async {
    setState(() {
      _isLoading = true;
      _hasError = false;
      _errorMessage = "";
    });

    final result = await _productService.fetchProducts(page: page);
    if (result["success"]) {
      final data = result["data"];
      final productsList = data?["data"] as List<dynamic>? ?? [];

      setState(() {
        _products =
            productsList.map((e) => Map<String, dynamic>.from(e)).toList();
        _filteredProducts = _products;
        _currentPage = data?["current_page"] ?? 1;
        _totalPages = data?["last_page"] ?? 1;
      });
    } else {
      setState(() {
        _hasError = true;
        _errorMessage = result["message"] ?? "Failed to fetch products";
      });
    }

    setState(() => _isLoading = false);
  }

  void _searchProducts(String query) {
    setState(() {
      _filteredProducts = _products
          .where((p) => (p["name"] ?? "")
              .toString()
              .toLowerCase()
              .contains(query.toLowerCase()))
          .toList();
    });
  }

  Future<void> _deleteProduct(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Are you sure you want to delete this?"),
        content: const Text("You won't be able to revert this."),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text("Delete"),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final result = await _productService.deleteProduct(id);
      if (result["success"]) {
        fetchProducts(page: _currentPage);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Product deleted successfully")),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result["message"] ?? "Failed")),
        );
      }
    }
  }

  Future<void> _openProductForm({Map<String, dynamic>? product}) async {
    final success = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProductFormPage(token: widget.token, product: product),
      ),
    );

    if (success == true) {
      fetchProducts(page: _currentPage);
    }
  }

  Widget _buildProductCard(Map<String, dynamic> product) {
    // Main image
    String imageUrl =
        product["image"] ?? "https://via.placeholder.com/150?text=No+Image";

    // Discount calculation
    final double price =
        double.tryParse(product["price"]?.toString() ?? "0") ?? 0;
    final int discount =
        int.tryParse(product["sale_discount"]?.toString() ?? "0") ?? 0;
    final double discountedPrice =
        discount > 0 ? price - (price * discount / 100) : price;

    // Variations and stock
    final List<dynamic> variations = product["product_variations"] ?? [];
    final int totalStock = product["qty"] ?? 0;

    // For dynamic main image if user taps a thumbnail
    String displayedImage = imageUrl;

    return StatefulBuilder(
      builder: (context, setState) {
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.2),
                spreadRadius: 1,
                blurRadius: 6,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Images section
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    children: [
                      Container(
                        width: double.infinity,
                        height: 180,
                        decoration: BoxDecoration(
                          color: Colors.black, // black background for padding
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            displayedImage,
                            fit: BoxFit
                                .contain, // preserves aspect ratio, adds black padding
                            width: double.infinity,
                            height: 180,
                          ),
                        ),
                      ),
                      if (discount > 0)
                        Positioned(
                          top: 6,
                          left: 6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.red,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              "SALE",
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Additional Images Scroll
                  if ((product["product_images"] ?? []).isNotEmpty)
                    SizedBox(
                      height: 80,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: (product["product_images"] ?? []).length,
                        itemBuilder: (_, index) {
                          final img =
                              product["product_images"][index]["image"] ?? "";
                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                displayedImage = img; // change main image
                              });
                            },
                            child: Container(
                              width: 80,
                              margin: const EdgeInsets.only(right: 8),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                image: DecorationImage(
                                  fit: BoxFit.cover,
                                  image: NetworkImage(img),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),

              // Product Info
              Text(
                product["name"] ?? "-",
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                product["description"] ?? "-",
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.black54,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.green[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  "Total Qty: $totalStock",
                  style: const TextStyle(fontSize: 12, color: Colors.green),
                ),
              ),
              const SizedBox(height: 8),

              // Variations
              if (variations.isNotEmpty)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: variations.map<Widget>((v) {
                    final variation = v["variation"] ?? {};
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text(
                        "${variation["variation_type"] ?? ""}: ${variation["variation_option"] ?? ""} - Qty: ${v["current_stock"] ?? v["qty"]}",
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black87,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              const SizedBox(height: 8),

              // Price
              discount > 0
                  ? Row(
                      children: [
                        Text(
                          "₱${price.toStringAsFixed(2)}",
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.black54,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          "₱${discountedPrice.toStringAsFixed(2)}",
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.red[50],
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            "-$discount%",
                            style: const TextStyle(
                                fontSize: 12, color: Colors.red),
                          ),
                        ),
                      ],
                    )
                  : Text(
                      "₱${price.toStringAsFixed(2)}",
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87),
                    ),
              const SizedBox(height: 8),

              // Buttons
              Row(
                children: [
                  ElevatedButton.icon(
                    onPressed: () => _openProductForm(product: product),
                    icon: const Icon(Icons.edit, size: 16),
                    label: const Text("Edit"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      textStyle: const TextStyle(fontSize: 12),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: () => _deleteProduct(product["id"]),
                    icon: const Icon(Icons.delete, size: 16),
                    label: const Text("Delete"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      textStyle: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchController,
              onChanged: _searchProducts,
              decoration: InputDecoration(
                hintText: "Search products...",
                prefixIcon: const Icon(Icons.search),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _hasError
                    ? Center(child: Text(_errorMessage))
                    : _filteredProducts.isEmpty
                        ? const Center(child: Text("No products found"))
                        : ListView.builder(
                            itemCount: _filteredProducts.length,
                            itemBuilder: (_, index) =>
                                _buildProductCard(_filteredProducts[index]),
                          ),
          ),

          // ✅ Show pagination ONLY when data is not empty and not loading/error
          if (!_isLoading && !_hasError && _filteredProducts.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: _currentPage > 1
                        ? () => fetchProducts(page: _currentPage - 1)
                        : null,
                    icon: Icon(
                      Icons.arrow_back,
                      color: _currentPage > 1 ? Colors.blue : Colors.grey,
                    ),
                  ),
                  Text(
                    "Page $_currentPage of $_totalPages",
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                  IconButton(
                    onPressed: _currentPage < _totalPages
                        ? () => fetchProducts(page: _currentPage + 1)
                        : null,
                    icon: Icon(
                      Icons.arrow_forward,
                      color: _currentPage < _totalPages
                          ? Colors.blue
                          : Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openProductForm(),
        child: const Icon(Icons.add),
      ),
    );
  }
}
