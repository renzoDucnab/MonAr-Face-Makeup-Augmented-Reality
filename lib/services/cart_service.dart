import 'dart:convert';
import 'package:http/http.dart' as http;

class CartService {
  final String baseUrl = "https://rgptechsolution.net/monar_api/public/api";

  Future<void> addToCart({
    required String token,
    required int productId,
    required int quantity,
    int? productVariationId,
  }) async {
    final url = Uri.parse("$baseUrl/cart/add");

    print(quantity);
    print(productVariationId);
    print(productId);

    final body = {
      "product_id": productId,
      "quantity": quantity,
    };

    // Include variation ID if provided
    if (productVariationId != null) {
      body["product_variation_id"] = productVariationId;
    }

    final response = await http.post(
      url,
      headers: {
        "Accept": "application/json",
        "Authorization": "Bearer $token",
        "Content-Type": "application/json",
      },
      body: jsonEncode(body),
    );

    if (response.statusCode != 200) {
      throw Exception("Failed to add to cart: ${response.body}");
    }

    final res = jsonDecode(response.body);
    if (res['success'] != true) {
      throw Exception(res['message'] ?? "Failed to add to cart");
    }
  }

  Future<Map<String, dynamic>> getCartCount(String token) async {
    final url = Uri.parse("$baseUrl/cart/count");

    final response = await http.get(
      url,
      headers: {
        "Accept": "application/json",
        "Authorization": "Bearer $token",
      },
    );

    if (response.statusCode != 200) {
      throw Exception("Failed to get cart count: ${response.body}");
    }

    final res = jsonDecode(response.body);
    return {
      "success": res['success'] ?? false,
      "count": res['count'] ?? 0,
    };
  }

  Future<List<dynamic>> getCartItems(String token) async {
    final url = Uri.parse("$baseUrl/cart");

    final response = await http.get(
      url,
      headers: {
        "Accept": "application/json",
        "Authorization": "Bearer $token",
      },
    );

    if (response.statusCode != 200) {
      throw Exception("Failed to get cart items: ${response.body}");
    }

    final res = jsonDecode(response.body);
    if (res['success'] != true) {
      throw Exception(res['message'] ?? "Failed to fetch cart");
    }

    return res['data'] ?? [];
  }

  Future<void> updateQuantity({
    required String token,
    required int productId,
    required int quantity,
  }) async {
    final url = Uri.parse("$baseUrl/cart/update");

    final response = await http.put(
      url,
      headers: {
        "Accept": "application/json",
        "Authorization": "Bearer $token",
        "Content-Type": "application/json",
      },
      body: jsonEncode({
        "product_id": productId,
        "quantity": quantity,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception("Failed to update cart item: ${response.body}");
    }

    final res = jsonDecode(response.body);
    if (res['success'] != true) {
      throw Exception(res['message'] ?? "Failed to update cart item");
    }
  }

  Future<void> deleteCartItem({
    required String token,
    required int productId,
  }) async {
    final url = Uri.parse("$baseUrl/cart/delete/$productId");

    final response = await http.delete(
      url,
      headers: {
        "Accept": "application/json",
        "Authorization": "Bearer $token",
      },
    );

    if (response.statusCode != 200) {
      throw Exception("Failed to delete cart item: ${response.body}");
    }

    final res = jsonDecode(response.body);
    if (res['success'] != true) {
      throw Exception(res['message'] ?? "Failed to delete cart item");
    }
  }
}
