import 'dart:convert';
import 'package:http/http.dart' as http;

class SellerService {
  final String baseUrl = "https://rgptechsolution.net/monar_api/public/api";
  final String token;

  SellerService({required this.token});

  Map<String, String> get headers => {
        "Accept": "application/json",
        "Authorization": "Bearer $token",
        "Content-Type": "application/json",
      };

  /// 📌 Get all sellers (paginated)
  Future<Map<String, dynamic>> fetchSellers(
      {int page = 1, String search = ""}) async {
    try {
      final queryParameters = {
        'page': page.toString(),
        if (search.isNotEmpty) 'search': search,
      };

      final uri = Uri.parse("$baseUrl/sellers")
          .replace(queryParameters: queryParameters);

      final response = await http.get(uri, headers: headers);
      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data["success"] == true) {
        final pagination = data["data"];
        return {
          "success": true,
          "data": List<Map<String, dynamic>>.from(
              pagination["data"]), // the list of sellers
          "current_page": pagination["current_page"],
          "total_pages": pagination["last_page"],
          "total": pagination["total"],
        };
      }

      return {"success": false, "message": data["message"] ?? "Failed to load"};
    } catch (e) {
      return {"success": false, "message": "Error: $e"};
    }
  }

  /// 📌 Add a seller account
  Future<Map<String, dynamic>> addSeller({
    required String name,
    required String email,
    String? password,
    String? company,
  }) async {
    try {
      final body = {
        "name": name,
        "email": email,
        if (password != null && password.isNotEmpty) "password": password,
        if (company != null && company.isNotEmpty) "company": company,
      };

      final response = await http.post(
        Uri.parse("$baseUrl/sellers"),
        headers: headers,
        body: jsonEncode(body),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 201) {
        return {"success": true, "data": data};
      }

      return {"success": false, "message": data["message"] ?? "Failed"};
    } catch (e) {
      return {"success": false, "message": "Error: $e"};
    }
  }

  /// 📌 Update a seller account
  Future<Map<String, dynamic>> updateSeller({
    required int id,
    required String name,
    required String email,
    String? password,
    String? company,
  }) async {
    try {
      final body = {
        "name": name,
        "email": email,
        if (password != null && password.isNotEmpty) "password": password,
        if (company != null && company.isNotEmpty) "company": company,
      };

      final response = await http.put(
        Uri.parse("$baseUrl/sellers/$id"),
        headers: headers,
        body: jsonEncode(body),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return {"success": true, "data": data};
      }

      return {"success": false, "message": data["message"] ?? "Failed"};
    } catch (e) {
      return {"success": false, "message": "Error: $e"};
    }
  }

  /// 📌 Delete a seller account
  Future<Map<String, dynamic>> deleteSeller(int id) async {
    try {
      final response = await http.delete(
        Uri.parse("$baseUrl/sellers/$id"),
        headers: headers,
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return {"success": true, "message": data["message"]};
      }

      return {"success": false, "message": data["message"] ?? "Failed"};
    } catch (e) {
      return {"success": false, "message": "Error: $e"};
    }
  }

  /// 📌 Get single seller
  Future<Map<String, dynamic>> getSeller(int id) async {
    try {
      final response = await http.get(
        Uri.parse("$baseUrl/sellers/$id"),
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
}
