import 'package:flutter/material.dart';
import '../../services/seller_service.dart';
import 'crud_seller_form_page.dart';

class CrudSellerPage extends StatefulWidget {
  final String token;

  const CrudSellerPage({super.key, required this.token});

  @override
  State<CrudSellerPage> createState() => _CrudSellerPageState();
}

class _CrudSellerPageState extends State<CrudSellerPage> {
  late SellerService _sellerService;
  List<Map<String, dynamic>> _sellers = [];
  bool _isLoading = true;
  bool _hasError = false;
  String _errorMessage = "";

  int _currentPage = 1;
  int _totalPages = 1;
  String _searchQuery = "";
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _sellerService = SellerService(token: widget.token);
    fetchSellers();
  }

  Future<void> fetchSellers({int page = 1, String search = ""}) async {
    setState(() {
      _isLoading = true;
      _hasError = false;
      _errorMessage = "";
    });

    final result =
        await _sellerService.fetchSellers(page: page, search: search);

    if (result["success"]) {
      setState(() {
        _sellers = List<Map<String, dynamic>>.from(result["data"]);
        _currentPage = result["current_page"] ?? 1;
        _totalPages = result["total_pages"] ?? 1;
      });
    } else {
      setState(() {
        _hasError = true;
        _errorMessage = result["message"] ?? "Failed to fetch sellers";
      });
    }

    setState(() => _isLoading = false);
  }

  Future<void> _deleteSeller(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Are you sure you want to delete this seller?"),
        content: const Text("You won't be able to revert this."),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Delete"),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final result = await _sellerService.deleteSeller(id);
      if (result["success"]) {
        fetchSellers(page: _currentPage, search: _searchQuery);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Seller deleted successfully")),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result["message"] ?? "Failed")),
        );
      }
    }
  }

  Future<void> _openForm({Map<String, dynamic>? seller}) async {
    final success = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CrudSellerFormPage(token: widget.token, seller: seller),
      ),
    );

    if (success == true) {
      fetchSellers(page: _currentPage, search: _searchQuery);
    }
  }

  Widget _buildSellerCard(Map<String, dynamic> seller) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        leading: CircleAvatar(
          radius: 24,
          backgroundImage:
              seller["profile"] != null && seller["profile"].isNotEmpty
                  ? NetworkImage(seller["profile"])
                  : null,
          child: seller["profile"] == null || seller["profile"].isEmpty
              ? const Icon(Icons.person, size: 32, color: Colors.grey)
              : null,
          backgroundColor: Colors.grey[200],
        ),
        title: Text(seller["name"] ?? "-"),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(seller["email"] ?? "-"),
            Text(
              seller["company"] ?? "-",
              style: const TextStyle(color: Colors.grey),
            ),
            if (seller["password"] == null && seller["is_request"] == 1)
              const Text(
                "Account Request Edit password",
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.edit, color: Colors.blue),
              onPressed: () => _openForm(seller: seller),
            ),
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: () => _deleteSeller(seller["id"]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPagination() {
    if (_totalPages <= 1) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: _currentPage > 1
                ? () =>
                    fetchSellers(page: _currentPage - 1, search: _searchQuery)
                : null,
          ),
          Text("Page $_currentPage of $_totalPages"),
          IconButton(
            icon: const Icon(Icons.arrow_forward),
            onPressed: _currentPage < _totalPages
                ? () =>
                    fetchSellers(page: _currentPage + 1, search: _searchQuery)
                : null,
          ),
        ],
      ),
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
              onChanged: (value) {
                _searchQuery = value;
                fetchSellers(page: 1, search: value);
              },
              decoration: InputDecoration(
                hintText: "Search sellers...",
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
                    : _sellers.isEmpty
                        ? const Center(child: Text("No sellers found"))
                        : ListView.builder(
                            itemCount: _sellers.length,
                            itemBuilder: (_, index) =>
                                _buildSellerCard(_sellers[index]),
                          ),
          ),
          _buildPagination(),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(),
        child: const Icon(Icons.add),
      ),
    );
  }
}
