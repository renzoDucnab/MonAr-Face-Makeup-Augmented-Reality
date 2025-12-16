import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/product_service.dart';
import '../../services/variations_service.dart';

class ProductFormPage extends StatefulWidget {
  final String token;
  final Map<String, dynamic>? product; // null for add

  const ProductFormPage({super.key, required this.token, this.product});

  @override
  State<ProductFormPage> createState() => _ProductFormPageState();
}

class _ProductFormPageState extends State<ProductFormPage> {
  final _formKey = GlobalKey<FormState>();
  late ProductService _productService;
  late VariationService _variationService;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _saleDiscountController = TextEditingController();

  File? _mainImage; // newly picked main image
  String? _existingMainImage; // existing main image URL

  List<File> _additionalImages = []; // newly picked additional images
  List<String> _existingAdditionalImages = []; // existing additional image URLs

  bool _isLoading = false;
  List<Map<String, dynamic>> _categories = [];
  int? _selectedCategoryId;
  bool _isOnSale = false;

  Map<String, List<Map<String, dynamic>>> _variations = {};
  List<Map<String, dynamic>> _selectedVariations = [];

  @override
  void initState() {
    super.initState();
    _productService = ProductService(token: widget.token);
    _variationService = VariationService(token: widget.token);

    _loadCategories();
    _loadVariations();

    if (widget.product != null && widget.product!['id'] != null) {
      _loadProduct(widget.product!['id']);
    }
  }

  Future<void> _loadProduct(int id) async {
    setState(() => _isLoading = true);
    final result = await _productService.getProduct(id);

    if (result['success']) {
      final data = result['data'];
      widget.product?.addAll(data);
      _prefillProductData();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result['message'] ?? 'Failed to load product')),
      );
    }

    setState(() => _isLoading = false);
  }

  void _prefillProductData() {
    final p = widget.product;
    if (p != null) {
      _nameController.text = p['name'] ?? '';
      _descController.text = p['description'] ?? '';
      _priceController.text = p['price']?.toString() ?? '';
      _selectedCategoryId = p['category_id'];

      if (p['is_sale'] != null && (p['is_sale'] == 1 || p['is_sale'] == true)) {
        _isOnSale = true;
        _saleDiscountController.text = (p['sale_discount'] ?? 0).toString();
      }

      if (p['variations'] != null && p['variations'] is List) {
        _selectedVariations =
            (p['variations'] as List).map<Map<String, dynamic>>((v) {
          return {"variation_id": v['id'], "qty": v['pivot']?['qty'] ?? 1};
        }).toList();
      }

      // Main image
      if (p['image'] != null) {
        _existingMainImage = p['image'];
      }

      // Additional images
      if (p['product_images'] != null && p['product_images'] is List) {
        _existingAdditionalImages = (p['product_images'] as List)
            .map<String>((img) => img['image'] as String)
            .toList();
      }

      setState(() {});
    }
  }

  Future<void> _loadCategories() async {
    final result = await _productService.fetchCategories(selectOnly: true);
    if (result["success"]) {
      setState(
          () => _categories = List<Map<String, dynamic>>.from(result["data"]));
    }
  }

  Future<void> _loadVariations() async {
    setState(() => _isLoading = true);
    final result = await _variationService.fetchVariations();
    if (result["success"]) {
      setState(() {
        _variations =
            Map<String, List<Map<String, dynamic>>>.from(result["data"]);
        _isLoading = false;
        if (widget.product != null) _prefillProductData();
      });
    } else {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(result["message"] ?? "Failed to load variations")),
      );
    }
  }

  Future<void> _pickMainImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) setState(() => _mainImage = File(pickedFile.path));
  }

  Future<void> _pickAdditionalImages() async {
    final picker = ImagePicker();
    final pickedFiles = await picker.pickMultiImage();
    if (pickedFiles != null) {
      setState(
          () => _additionalImages.addAll(pickedFiles.map((e) => File(e.path))));
    }
  }

  void _toggleVariation(Map<String, dynamic> option, bool selected) {
    final variationId = option['id'];
    setState(() {
      if (selected) {
        if (!_selectedVariations.any((v) => v['variation_id'] == variationId)) {
          _selectedVariations.add({"variation_id": variationId, "qty": 1});
        }
      } else {
        _selectedVariations
            .removeWhere((v) => v['variation_id'] == variationId);
      }
    });
  }

  void _updateVariationQty(int variationId, String qty) {
    final index =
        _selectedVariations.indexWhere((v) => v["variation_id"] == variationId);
    if (index != -1)
      setState(
          () => _selectedVariations[index]["qty"] = int.tryParse(qty) ?? 1);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final name = _nameController.text.trim();
    final description = _descController.text.trim();
    final price = double.tryParse(_priceController.text.trim()) ?? 0.0;
    final categoryId = _selectedCategoryId ?? 1;
    final saleDiscount =
        _isOnSale ? int.tryParse(_saleDiscountController.text.trim()) ?? 0 : 0;

    Map<String, dynamic> result;

    if (widget.product == null) {
      // Add product
      result = await _productService.addProduct(
        name: name,
        description: description.isEmpty ? null : description,
        price: price,
        categoryId: categoryId,
        image: _mainImage,
        additionalImages: _additionalImages,
        saleDiscount: saleDiscount,
        isOnSale: _isOnSale,
        variations: _selectedVariations,
      );
    } else {
      // Update product
      result = await _productService.updateProduct(
        id: widget.product!['id'],
        name: name,
        description: description.isEmpty ? null : description,
        price: price,
        categoryId: categoryId,
        image: _mainImage,
        existingMainImage: _existingMainImage,
        additionalImages: _additionalImages,
        existingImages: _existingAdditionalImages,
        saleDiscount: saleDiscount,
        isOnSale: _isOnSale,
        variations: _selectedVariations,
      );
    }

    setState(() => _isLoading = false);

    if (result['success']) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Product saved successfully!')));
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(result['message'] ?? 'Failed')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isUpdate = widget.product != null;

    return Scaffold(
      appBar: AppBar(title: Text(isUpdate ? "Update Product" : "Add Product")),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    // Main image
                    GestureDetector(
                      onTap: _pickMainImage,
                      child: Container(
                        width: 150,
                        height: 150,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey),
                          borderRadius: BorderRadius.circular(8),
                          image: _mainImage != null
                              ? DecorationImage(
                                  image: FileImage(_mainImage!),
                                  fit: BoxFit.contain,
                                )
                              : _existingMainImage != null
                                  ? DecorationImage(
                                      image: NetworkImage(_existingMainImage!),
                                      fit: BoxFit.contain,
                                    )
                                  : null,
                          color: Colors.black12,
                        ),
                        child: _mainImage == null && _existingMainImage == null
                            ? const Center(
                                child: Text("Tap to select main image"))
                            : null,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Additional images
                    Row(
                      children: [
                        ElevatedButton.icon(
                          onPressed: _pickAdditionalImages,
                          icon: const Icon(Icons.add_photo_alternate),
                          label: const Text("Add Images"),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    (_existingAdditionalImages.isEmpty &&
                            _additionalImages.isEmpty)
                        ? const SizedBox.shrink()
                        : Wrap(
                            spacing: 8,
                            children: [
                              // Existing images
                              ..._existingAdditionalImages.map((url) {
                                return Stack(
                                  children: [
                                    Image.network(url,
                                        width: 80,
                                        height: 80,
                                        fit: BoxFit.cover),
                                    Positioned(
                                      top: 0,
                                      right: 0,
                                      child: GestureDetector(
                                        onTap: () {
                                          setState(() =>
                                              _existingAdditionalImages
                                                  .remove(url));
                                        },
                                        child: const Icon(Icons.close,
                                            color: Colors.red),
                                      ),
                                    )
                                  ],
                                );
                              }).toList(),

                              // New picked images
                              ..._additionalImages.map((img) {
                                return Stack(
                                  children: [
                                    Image.file(img,
                                        width: 80,
                                        height: 80,
                                        fit: BoxFit.cover),
                                    Positioned(
                                      top: 0,
                                      right: 0,
                                      child: GestureDetector(
                                        onTap: () => setState(() =>
                                            _additionalImages.remove(img)),
                                        child: const Icon(Icons.close,
                                            color: Colors.red),
                                      ),
                                    )
                                  ],
                                );
                              }).toList(),
                            ],
                          ),

                    const SizedBox(height: 16),
                    _buildTextField(_nameController, "Name"),
                    _buildTextField(_descController, "Description",
                        maxLines: 3),
                    _buildTextField(_priceController, "Price",
                        keyboardType: TextInputType.number),
                    const SizedBox(height: 16),
                    _buildCategoryDropdown(),
                    const SizedBox(height: 20),
                    _buildSaleOptions(),
                    const Divider(thickness: 1, height: 30),
                    _buildVariationSection(),
                    const SizedBox(height: 30),
                    ElevatedButton.icon(
                      onPressed: _submit,
                      icon: const Icon(Icons.save),
                      label: Text(isUpdate ? "Update" : "Add Product"),
                      style: ElevatedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 50)),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label,
      {int maxLines = 1, TextInputType? keyboardType}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        decoration: InputDecoration(labelText: label),
        validator: (val) => val == null || val.isEmpty ? "Required" : null,
      ),
    );
  }

  Widget _buildCategoryDropdown() {
    return DropdownButtonFormField<int>(
      value: _selectedCategoryId,
      items: _categories
          .map((c) =>
              DropdownMenuItem<int>(value: c['id'], child: Text(c['name'])))
          .toList(),
      onChanged: (val) => setState(() => _selectedCategoryId = val),
      decoration: const InputDecoration(labelText: "Category"),
      validator: (val) => val == null ? "Please select a category" : null,
    );
  }

  Widget _buildSaleOptions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text("Set to Sale:"),
            const SizedBox(width: 10),
            Expanded(
              child: Row(
                children: [
                  Radio<bool>(
                      value: true,
                      groupValue: _isOnSale,
                      onChanged: (val) =>
                          setState(() => _isOnSale = val ?? false)),
                  const Text("Yes"),
                  Radio<bool>(
                      value: false,
                      groupValue: _isOnSale,
                      onChanged: (val) =>
                          setState(() => _isOnSale = val ?? false)),
                  const Text("No"),
                ],
              ),
            ),
          ],
        ),
        if (_isOnSale)
          TextFormField(
            controller: _saleDiscountController,
            decoration: const InputDecoration(labelText: "Sale Discount (%)"),
            keyboardType: TextInputType.number,
            validator: (val) {
              if (_isOnSale &&
                  (val == null || val.isEmpty || int.tryParse(val) == null))
                return "Please enter a valid discount";
              return null;
            },
          ),
      ],
    );
  }

  Widget _buildVariationSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: _variations.entries.map((entry) {
        final type = entry.key;
        final options = entry.value;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(type,
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 8),
            ...options.map((option) {
              final variationId = option['id'];
              final selectedVariation = _selectedVariations.firstWhere(
                  (v) => v['variation_id'] == variationId,
                  orElse: () => {});
              final isSelected = selectedVariation.isNotEmpty;
              final qty = isSelected ? selectedVariation['qty'] : 1;

              return Row(
                children: [
                  Checkbox(
                      value: isSelected,
                      onChanged: (val) =>
                          _toggleVariation(option, val ?? false)),
                  Expanded(
                      child: Text(option['variation_option'] ??
                          option['option'] ??
                          "")),
                  if (isSelected)
                    SizedBox(
                      width: 70,
                      child: TextFormField(
                        initialValue: qty.toString(),
                        onChanged: (val) =>
                            _updateVariationQty(variationId, val),
                        decoration: const InputDecoration(
                            labelText: "Qty", isDense: true),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                ],
              );
            }).toList(),
            const Divider(),
          ],
        );
      }).toList(),
    );
  }
}
