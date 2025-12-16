import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

class ProductService {
  final String baseUrl = "https://rgptechsolution.net/monar_api/public/api";
  final String token; // ✅ pass token dynamically

  ProductService({required this.token});

  Map<String, String> get headers => {
        "Accept": "application/json",
        "Authorization": "Bearer $token",
      };

  /// 📌 Get all products (paginated)
  Future<Map<String, dynamic>> fetchProducts({int page = 1}) async {
    try {
      final response = await http.get(
        Uri.parse("$baseUrl/products?page=$page"),
        headers: headers,
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data["success"] == true) {
        final productData = data["product"];
        final List<dynamic> products = productData["data"] ?? [];

        // Ensure each product has a valid image URL
        final List<Map<String, dynamic>> productsList = products.map((p) {
          final Map<String, dynamic> productMap = Map<String, dynamic>.from(p);
          if (productMap["image"] == null ||
              productMap["image"].toString().isEmpty) {
            productMap["image"] =
                "https://via.placeholder.com/150?text=No+Image";
          }
          return productMap;
        }).toList();

        return {
          "success": true,
          "data": {
            "data": productsList, // keep "data" key to match your widget
            "current_page": productData["current_page"] ?? 1,
            "last_page": productData["last_page"] ?? 1,
          }
        };
      }

      return {"success": false, "message": data["message"] ?? "Failed to load"};
    } catch (e) {
      return {"success": false, "message": "Error: $e"};
    }
  }

  /// Fetch categories
  Future<Map<String, dynamic>> fetchCategories(
      {bool selectOnly = false}) async {
    try {
      final url = selectOnly
          ? "$baseUrl/categories?selectcat=1"
          : "$baseUrl/categories";

      final response = await http.get(Uri.parse(url), headers: headers);
      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data["success"] == true) {
        if (selectOnly) {
          // For dropdown: data is a List
          final categories = (data["data"] as List?)
                  ?.map((c) => Map<String, dynamic>.from(c))
                  .toList() ??
              [];
          return {"success": true, "data": categories};
        } else {
          // For pagination: data is an object
          final paginated = data["data"];
          final categories = (paginated["data"] as List?)
                  ?.map((c) => Map<String, dynamic>.from(c))
                  .toList() ??
              [];
          return {
            "success": true,
            "data": categories,
            "current_page": paginated["current_page"] ?? 1,
            "last_page": paginated["last_page"] ?? 1,
          };
        }
      }

      return {"success": false, "message": data["message"] ?? "Failed"};
    } catch (e) {
      return {"success": false, "message": "Error: $e"};
    }
  }

  /// Add product with main + additional images
  Future<Map<String, dynamic>> addProduct({
    required String name,
    String? description,
    required double price,
    required int categoryId,
    File? image, // main image
    List<File> additionalImages = const [], // additional images
    int saleDiscount = 0,
    bool isOnSale = false,
    List<Map<String, dynamic>> variations = const [],
  }) async {
    try {
      var uri = Uri.parse("$baseUrl/products");
      var request = http.MultipartRequest("POST", uri);
      request.headers.addAll(headers);

      // Fields
      request.fields["name"] = name;
      if (description != null && description.isNotEmpty)
        request.fields["description"] = description;
      request.fields["price"] = price.toString();
      request.fields["category_id"] = categoryId.toString();
      request.fields["is_sale"] = isOnSale ? "1" : "0";
      request.fields["sale_discount"] = saleDiscount.toString();

      if (variations.isNotEmpty)
        request.fields["variations"] = jsonEncode(variations);

      // Main image
      if (image != null && await image.exists()) {
        request.files.add(await http.MultipartFile.fromPath(
          "image",
          image.path,
          filename: image.path.split('/').last,
        ));
      }

      // Additional images
      for (var img in additionalImages) {
        if (await img.exists()) {
          request.files.add(await http.MultipartFile.fromPath(
            "images[]", // Laravel expects array input for multiple files
            img.path,
            filename: img.path.split('/').last,
          ));
        }
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      final responseData = jsonDecode(response.body);

      if (response.statusCode == 201) {
        return {"success": true, "data": responseData};
      } else {
        return {
          "success": false,
          "message": responseData["message"] ?? "Failed to add product"
        };
      }
    } catch (e) {
      return {"success": false, "message": "Error: $e"};
    }
  }

  /// Update product with main + additional images
  Future<Map<String, dynamic>> updateProduct({
    required int id,
    required String name,
    String? description,
    required double price,
    required int categoryId,
    File? image, // newly picked main image
    String? existingMainImage, // existing main image URL
    List<File> additionalImages = const [], // newly picked additional images
    List<String> existingImages = const [], // existing additional images URLs
    int saleDiscount = 0,
    bool isOnSale = false,
    List<Map<String, dynamic>> variations = const [],
  }) async {
    try {
      var uri = Uri.parse("$baseUrl/products/$id");
      var request = http.MultipartRequest("POST", uri);
      request.headers.addAll(headers);

      // Laravel PUT override
      request.fields["_method"] = "PUT";
      request.fields["name"] = name;
      if (description != null && description.isNotEmpty) {
        request.fields["description"] = description;
      }
      request.fields["price"] = price.toString();
      request.fields["category_id"] = categoryId.toString();
      request.fields["is_sale"] = isOnSale ? "1" : "0";
      request.fields["sale_discount"] = saleDiscount.toString();

      if (variations.isNotEmpty) {
        request.fields["variations"] = jsonEncode(variations);
      }

      // Main image
      if (image != null && await image.exists()) {
        request.files.add(await http.MultipartFile.fromPath(
          "image",
          image.path,
          filename: image.path.split('/').last,
        ));
      } else if (existingMainImage != null) {
        request.fields["existing_image"] = existingMainImage;
      }

      // Existing additional images as proper array for Laravel
      if (existingImages.isNotEmpty) {
        for (int i = 0; i < existingImages.length; i++) {
          request.fields["existing_images[$i]"] = existingImages[i];
        }
      }

      // New additional images
      for (var img in additionalImages) {
        if (await img.exists()) {
          request.files.add(await http.MultipartFile.fromPath(
            "images[]",
            img.path,
            filename: img.path.split('/').last,
          ));
        }
      }

      // Send request
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return {"success": true, "data": responseData};
      } else {
        return {
          "success": false,
          "message": responseData["message"] ?? "Failed to update product"
        };
      }
    } catch (e) {
      return {"success": false, "message": "Error: $e"};
    }
  }

  /// 📌 Delete product
  Future<Map<String, dynamic>> deleteProduct(int id) async {
    try {
      final response = await http.delete(
        Uri.parse("$baseUrl/products/$id"),
        headers: headers,
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {"success": true, "message": data["message"]};
      }
      return {
        "success": false,
        "message": data["message"] ?? "Failed to delete"
      };
    } catch (e) {
      return {"success": false, "message": "Error: $e"};
    }
  }

  /// 📌 Get single product
  Future<Map<String, dynamic>> getProduct(int id) async {
    try {
      final response = await http.get(
        Uri.parse("$baseUrl/products/$id"),
        headers: headers,
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {"success": true, "data": data};
      }
      return {"success": false, "message": data["message"] ?? "Not found"};
    } catch (e) {
      return {"success": false, "message": "Error: $e"};
    }
  }

  // Future<Map<String, dynamic>> fetchVariations() async {
  //   try {
  //     final response = await http.get(
  //       Uri.parse("$baseUrl/variations/select"),
  //       headers: headers,
  //     );

  //     final data = jsonDecode(response.body);
  //     if (response.statusCode == 200 && data["success"] == true) {
  //       return {"success": true, "data": data["data"]};
  //     }
  //     return {
  //       "success": false,
  //       "message": data["message"] ?? "Failed to load variations"
  //     };
  //   } catch (e) {
  //     return {"success": false, "message": "Error: $e"};
  //   }
  // }
}
