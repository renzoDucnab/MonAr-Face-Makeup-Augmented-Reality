import 'package:flutter/material.dart';
import '../../services/categories_service.dart';
import 'crud_category_form_page.dart';

class CrudCategoriesPage extends StatefulWidget {
  final String token;

  const CrudCategoriesPage({super.key, required this.token});

  @override
  State<CrudCategoriesPage> createState() => _CrudCategoriesPageState();
}

class _CrudCategoriesPageState extends State<CrudCategoriesPage> {
  late CategoriesService _categoryService;
  List<Map<String, dynamic>> _categories = [];
  List<Map<String, dynamic>> _filteredCategories = [];
  bool _isLoading = true;
  bool _hasError = false;
  String _errorMessage = "";

  int _currentPage = 1;
  int _totalPages = 1;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _categoryService = CategoriesService(token: widget.token);
    fetchCategories();
  }

  Future<void> fetchCategories({int page = 1}) async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _hasError = false;
      _errorMessage = "";
    });

    final result = await _categoryService.fetchCategories(page: page);

    if (!mounted) return;

    if (result["success"]) {
      final data = result["data"];
      final categoriesList = data?["data"] as List<dynamic>? ?? [];

      setState(() {
        _categories =
            categoriesList.map((e) => Map<String, dynamic>.from(e)).toList();
        _filteredCategories = _categories;

        _currentPage = data?["current_page"] ?? 1;
        _totalPages = data?["last_page"] ?? 1;
      });
    } else {
      setState(() {
        _hasError = true;
        _errorMessage = result["message"] ?? "Failed to fetch categories";
      });
    }

    if (mounted) setState(() => _isLoading = false);
  }

  void _searchCategories(String query) {
    setState(() {
      _filteredCategories = _categories
          .where((c) => (c["name"] ?? "")
              .toString()
              .toLowerCase()
              .contains(query.toLowerCase()))
          .toList();
    });
  }

  Future<void> _deleteCategory(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Delete Category"),
        content: const Text("Are you sure you want to delete this?"),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("Cancel")),
          ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text("Delete")),
        ],
      ),
    );

    if (confirm == true) {
      final result = await _categoryService.deleteCategory(id);
      if (result["success"]) {
        fetchCategories(page: _currentPage);
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text("Category deleted")));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(result["message"] ?? "Failed")));
      }
    }
  }

  Future<void> _openCategoryForm({Map<String, dynamic>? category}) async {
    // Open the form and wait for result
    final shouldRefresh = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            CategoryFormPage(token: widget.token, category: category),
      ),
    );

    // If form returned true, reload the list
    if (shouldRefresh == true) {
      fetchCategories(page: _currentPage);
    }
  }

  Widget _buildCategoryCard(Map<String, dynamic> category) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        title: Text(category["name"] ?? "-"),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
                icon: const Icon(Icons.edit, color: Colors.blue),
                onPressed: () => _openCategoryForm(category: category)),
            IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: () => _deleteCategory(category["id"])),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // appBar: AppBar(title: const Text("Categories")),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchController,
              onChanged: _searchCategories,
              decoration: InputDecoration(
                hintText: "Search categories...",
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
                    : _filteredCategories.isEmpty
                        ? const Center(child: Text("No categories found"))
                        : ListView.builder(
                            itemCount: _filteredCategories.length,
                            itemBuilder: (_, index) =>
                                _buildCategoryCard(_filteredCategories[index]),
                          ),
          ),
          if (!_isLoading && !_hasError && _filteredCategories.isNotEmpty)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  onPressed: _currentPage > 1
                      ? () => fetchCategories(page: _currentPage - 1)
                      : null,
                  icon: const Icon(Icons.arrow_back),
                ),
                Text("Page $_currentPage of $_totalPages"),
                IconButton(
                  onPressed: _currentPage < _totalPages
                      ? () => fetchCategories(page: _currentPage + 1)
                      : null,
                  icon: const Icon(Icons.arrow_forward),
                ),
              ],
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openCategoryForm(),
        child: const Icon(Icons.add),
      ),
    );
  }
}
