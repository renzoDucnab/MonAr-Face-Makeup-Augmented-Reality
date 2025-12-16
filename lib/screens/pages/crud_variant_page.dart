import 'package:flutter/material.dart';
import '../../services/variations_service.dart';
import 'crud_variant_form_page.dart';

class CrudVariantPage extends StatefulWidget {
  final String token;

  const CrudVariantPage({super.key, required this.token});

  @override
  State<CrudVariantPage> createState() => _CrudVariantPageState();
}

class _CrudVariantPageState extends State<CrudVariantPage> {
  late VariationService _variationService;
  Map<String, List<Map<String, dynamic>>> _variations = {};
  Map<String, List<Map<String, dynamic>>> _filteredVariations = {};
  bool _isLoading = true;
  bool _hasError = false;
  String _errorMessage = "";

  int _currentPage = 1;
  int _totalPages = 1;

  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _variationService = VariationService(token: widget.token);
    fetchVariations();
  }

  Future<void> fetchVariations({int page = 1}) async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _hasError = false;
      _errorMessage = "";
    });

    final result = await _variationService.fetchVariations(page: page);

    if (!mounted) return;

    if (result["success"]) {
      setState(() {
        // Ensure we have a Map, otherwise use empty Map
        if (result["data"] is Map) {
          _variations = Map<String, List<Map<String, dynamic>>>.from(
            (result["data"] as Map).map((key, value) {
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
            }),
          );
        } else {
          _variations = {};
        }

        _filteredVariations = _variations;
        _currentPage = result["pagination"]?["current_page"] ?? page;
        _totalPages = result["pagination"]?["last_page"] ?? page;
      });
    } else {
      setState(() {
        _hasError = true;
        _errorMessage = result["message"] ?? "Failed to fetch variations";
      });
    }

    if (mounted) setState(() => _isLoading = false);
  }

  void _searchVariations(String query) {
    if (query.isEmpty) {
      setState(() => _filteredVariations = _variations);
      return;
    }

    final filtered = _variations.entries
        .where((entry) => entry.key.toLowerCase().contains(query.toLowerCase()))
        .map((e) => MapEntry(e.key, e.value))
        .toList();

    setState(() => _filteredVariations = Map.fromEntries(filtered));
  }

  Future<void> _openVariantForm({
    String? type,
    List<Map<String, dynamic>>? options,
  }) async {
    final shouldRefresh = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => VariantFormPage(
          token: widget.token,
          initialType: type,
          initialOptions: options,
        ),
      ),
    );

    if (shouldRefresh == true) {
      fetchVariations(page: _currentPage);
    }
  }

  Future<void> _deleteVariation(String type) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Delete Variation"),
        content: Text("Are you sure you want to delete '$type'?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Delete"),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isLoading = true);

    final result = await _variationService.deleteVariation(type);

    setState(() => _isLoading = false);

    if (result["success"]) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Variation '$type' deleted")),
      );
      fetchVariations(page: _currentPage);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result["message"] ?? "Failed to delete")),
      );
    }
  }

  Widget _buildVariationCard(String type, List<Map<String, dynamic>> options) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        title: Text(type, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(options.map((e) => e["option"]).join(", ")),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.edit, color: Colors.blue),
              onPressed: () => _openVariantForm(type: type, options: options),
            ),
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: () => _deleteVariation(type),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaginationControls() {
    if (_filteredVariations.isEmpty || _totalPages <= 1) {
      return const SizedBox.shrink(); // Hide pagination when not needed
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            onPressed: _currentPage > 1
                ? () => fetchVariations(page: _currentPage - 1)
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
                ? () => fetchVariations(page: _currentPage + 1)
                : null,
            icon: Icon(
              Icons.arrow_forward,
              color: _currentPage < _totalPages ? Colors.blue : Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Variations")),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchController,
              onChanged: _searchVariations,
              decoration: InputDecoration(
                hintText: "Search variation type...",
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
                    : _filteredVariations.isEmpty
                        ? const Center(child: Text("No variations found"))
                        : ListView(
                            children: _filteredVariations.entries
                                .map((e) => _buildVariationCard(e.key, e.value))
                                .toList(),
                          ),
          ),
          _buildPaginationControls(),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openVariantForm(),
        child: const Icon(Icons.add),
      ),
    );
  }
}
