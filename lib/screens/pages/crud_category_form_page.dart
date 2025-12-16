import 'package:flutter/material.dart';
import '../../services/categories_service.dart';

class CategoryFormPage extends StatefulWidget {
  final String token;
  final Map<String, dynamic>? category;

  const CategoryFormPage({super.key, required this.token, this.category});

  @override
  State<CategoryFormPage> createState() => _CategoryFormPageState();
}

class _CategoryFormPageState extends State<CategoryFormPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  late CategoriesService _categoryService;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _categoryService = CategoriesService(token: widget.token);
    if (widget.category != null) {
      _nameController.text = widget.category!['name'] ?? '';
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final name = _nameController.text.trim();
    Map<String, dynamic> result;

    if (widget.category == null) {
      result = await _categoryService.addCategory(name: name);
    } else {
      result = await _categoryService.updateCategory(
          id: widget.category!['id'], name: name);
    }

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result['success']) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.category == null
              ? "Category added!"
              : "Category updated!"),
        ),
      );

      // Pop and return true to indicate the list should refresh
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result['message'] ?? "Failed")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isUpdate = widget.category != null;

    return Scaffold(
      appBar:
          AppBar(title: Text(isUpdate ? "Update Category" : "Add Category")),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      controller: _nameController,
                      decoration:
                          const InputDecoration(labelText: "Category Name"),
                      validator: (val) =>
                          val == null || val.isEmpty ? "Required" : null,
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: _submit,
                      icon: const Icon(Icons.save),
                      label: Text(isUpdate ? "Update" : "Add Category"),
                      style: ElevatedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 50)),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
