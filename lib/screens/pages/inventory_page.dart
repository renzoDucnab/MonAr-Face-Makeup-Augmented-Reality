import 'package:flutter/material.dart';
import '../../services/inventory_service.dart';

class InventoryPage extends StatefulWidget {
  final String token;

  const InventoryPage({super.key, required this.token});

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  late InventoryService _inventoryService;
  Map<String, List<Map<String, dynamic>>> _stocks = {};
  Map<String, List<Map<String, dynamic>>> _filteredStocks = {};
  bool _isLoading = true;
  bool _hasError = false;
  String _errorMessage = "";

  int _currentPage = 1;
  int _totalPages = 1;

  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _inventoryService = InventoryService(token: widget.token);
    fetchStocks();
  }

  Future<void> fetchStocks({int page = 1}) async {
    setState(() {
      _isLoading = true;
      _hasError = false;
      _errorMessage = "";
    });

    final result = await _inventoryService.fetchStocks(page: page);

    if (!mounted) return;

    if (result["success"]) {
      final pagination = result["pagination"] ?? {};

      setState(() {
        final data = result["data"];
        if (data is Map<String, dynamic>) {
          // ensure type safety
          _stocks = data.map<String, List<Map<String, dynamic>>>((key, value) {
            if (value is List) {
              return MapEntry(
                  key,
                  value
                      .map<Map<String, dynamic>>(
                          (e) => Map<String, dynamic>.from(e))
                      .toList());
            } else {
              return MapEntry(key, []);
            }
          });
        } else {
          _stocks = {};
        }

        _filteredStocks = _stocks;

        _currentPage = pagination["current_page"] is int
            ? pagination["current_page"]
            : int.tryParse("${pagination["current_page"]}") ?? 1;

        _totalPages = pagination["last_page"] is int
            ? pagination["last_page"]
            : int.tryParse("${pagination["last_page"]}") ?? 1;
      });
    } else {
      setState(() {
        _hasError = true;
        _errorMessage = result["message"] ?? "Failed to fetch inventory";
      });
    }

    if (mounted) setState(() => _isLoading = false);
  }

  void _searchStocks(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredStocks = _stocks;
      } else {
        _filteredStocks = Map.fromEntries(
          _stocks.entries.map((entry) {
            final filteredVariations = entry.value.where((v) {
              final variationName =
                  v['variation']?.toString().toLowerCase() ?? '';
              final productName = entry.key.toLowerCase();
              return variationName.contains(query.toLowerCase()) ||
                  productName.contains(query.toLowerCase());
            }).toList();

            return MapEntry(entry.key, filteredVariations);
          }).where((entry) => entry.value.isNotEmpty),
        );
      }
    });
  }

  Widget _buildStockCard(
      String product, List<Map<String, dynamic>> variations) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(product,
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 8),
            Table(
              columnWidths: const {
                0: FlexColumnWidth(2),
                1: FlexColumnWidth(1),
                2: FlexColumnWidth(1),
                3: FlexColumnWidth(2),
              },
              border: TableBorder.all(color: Colors.grey.shade300),
              children: [
                const TableRow(
                  decoration: BoxDecoration(color: Color(0xFFEFEFEF)),
                  children: [
                    Padding(
                        padding: EdgeInsets.all(6),
                        child: Text("Variation",
                            style: TextStyle(fontWeight: FontWeight.bold))),
                    Padding(
                        padding: EdgeInsets.all(6),
                        child: Text("Qty",
                            style: TextStyle(fontWeight: FontWeight.bold))),
                    Padding(
                        padding: EdgeInsets.all(6),
                        child: Text("Type",
                            style: TextStyle(fontWeight: FontWeight.bold))),
                    Padding(
                        padding: EdgeInsets.all(6),
                        child: Text("Description",
                            style: TextStyle(fontWeight: FontWeight.bold))),
                  ],
                ),
                ...variations.map((v) => TableRow(children: [
                      Padding(
                          padding: const EdgeInsets.all(6),
                          child: Text(v['variation'] ?? '')),
                      Padding(
                          padding: const EdgeInsets.all(6),
                          child: Text(v['qty'].toString())),
                      Padding(
                          padding: const EdgeInsets.all(6),
                          child: Text(v['type'] ?? '')),
                      Padding(
                          padding: const EdgeInsets.all(6),
                          child: Text(
                              "${v['description'] ?? ''}\n(${v['date'] ?? ''})")),
                    ])),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaginationControls() {
    if (_totalPages <= 1) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            onPressed: _currentPage > 1
                ? () => fetchStocks(page: _currentPage - 1)
                : null,
            icon: Icon(Icons.arrow_back,
                color: _currentPage > 1 ? Colors.blue : Colors.grey),
          ),
          Text("Page $_currentPage of $_totalPages",
              style: const TextStyle(fontWeight: FontWeight.w500)),
          IconButton(
            onPressed: _currentPage < _totalPages
                ? () => fetchStocks(page: _currentPage + 1)
                : null,
            icon: Icon(Icons.arrow_forward,
                color: _currentPage < _totalPages ? Colors.blue : Colors.grey),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Inventory Stocks")),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchController,
              onChanged: _searchStocks,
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
                    : _filteredStocks.isEmpty
                        ? const Center(child: Text("No products found"))
                        : ListView(
                            children: _filteredStocks.entries
                                .map((e) => _buildStockCard(e.key, e.value))
                                .toList(),
                          ),
          ),
          _buildPaginationControls(),
        ],
      ),
    );
  }
}
