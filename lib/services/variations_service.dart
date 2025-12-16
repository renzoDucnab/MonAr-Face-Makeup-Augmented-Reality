// lib/services/variation_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;

class VariationService {
  final String baseUrl =
      "https://rgptechsolution.net/monar_api/public/api"; // API base URL
  final String token;

  VariationService({required this.token});

  Map<String, String> get _headers => {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      };

  // // Fetch all variations (paginated & grouped)
  // Future<Map<String, dynamic>> fetchVariations({int page = 1}) async {
  //   try {
  //     final response = await http.get(
  //       Uri.parse("$baseUrl/variations?page=$page"),
  //       headers: _headers,
  //     );

  //     final data = jsonDecode(response.body);

  //     if (!data["success"]) {
  //       return {"success": false, "message": "Failed to load variations"};
  //     }

  //     // Backend already grouped by variation_type
  //     final Map<String, dynamic> grouped = data["data"] ?? {};

  //     final pagination = {
  //       "current_page": data["pagination"]["current_page"],
  //       "last_page": data["pagination"]["last_page"],
  //       "total": data["pagination"]["total"],
  //     };

  //     // Ensure structure is consistent
  //     Map<String, List<Map<String, dynamic>>> formatted = {};
  //     grouped.forEach((type, list) {
  //       formatted[type] = List<Map<String, dynamic>>.from(list);
  //     });

  //     return {
  //       "success": true,
  //       "data": formatted,
  //       "pagination": pagination,
  //     };
  //   } catch (e) {
  //     return {"success": false, "message": e.toString()};
  //   }
  // }

  Future<Map<String, dynamic>> fetchVariations({int page = 1}) async {
    try {
      final response = await http.get(
        Uri.parse("$baseUrl/variations?page=$page"),
        headers: _headers,
      );

      final data = jsonDecode(response.body);

      if (!data["success"]) {
        return {"success": false, "message": "Failed to load variations"};
      }

      // Backend might return list or map
      final groupedRaw = data["data"];
      Map<String, List<Map<String, dynamic>>> grouped = {};

      if (groupedRaw is Map) {
        groupedRaw.forEach((type, list) {
          if (list is List) {
            grouped[type] = list.map<Map<String, dynamic>>((e) {
              return e is Map ? Map<String, dynamic>.from(e) : {};
            }).toList();
          } else {
            grouped[type] = [];
          }
        });
      } else {
        // fallback when data is list or null
        grouped = {};
      }

      final pagination = {
        "current_page": data["pagination"]?["current_page"] ?? 1,
        "last_page": data["pagination"]?["last_page"] ?? 1,
        "total": data["pagination"]?["total"] ?? 0,
      };

      return {
        "success": true,
        "data": grouped,
        "pagination": pagination,
      };
    } catch (e) {
      return {"success": false, "message": e.toString()};
    }
  }

  // Add multiple variations
  Future<Map<String, dynamic>> addVariations(
      {required List<Map<String, dynamic>> variations}) async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/variations"),
        headers: _headers,
        body: jsonEncode({"variations": variations}),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 201) {
        return {"success": true, "data": data["data"]};
      } else {
        return {
          "success": false,
          "message": data["message"] ?? "Failed to add variations"
        };
      }
    } catch (e) {
      return {"success": false, "message": e.toString()};
    }
  }

  // Update multiple variations
  Future<Map<String, dynamic>> updateVariations({
    required List<Map<String, dynamic>> variations,
    List<int>? deletedIds,
  }) async {
    try {
      final body = {
        "variations": variations,
        if (deletedIds != null && deletedIds.isNotEmpty)
          "deleted_ids": deletedIds,
      };

      final response = await http.put(
        Uri.parse("$baseUrl/variations"),
        headers: _headers,
        body: jsonEncode(body),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {"success": true, "data": data["data"]};
      } else {
        return {
          "success": false,
          "message": data["message"] ?? "Failed to update variations"
        };
      }
    } catch (e) {
      return {"success": false, "message": e.toString()};
    }
  }

  // Delete a variation type
  Future<Map<String, dynamic>> deleteVariation(String type) async {
    try {
      final response = await http.delete(
        Uri.parse("$baseUrl/variations/$type"),
        headers: _headers,
      );

      final data = jsonDecode(response.body);
      return data;
    } catch (e) {
      return {"success": false, "message": e.toString()};
    }
  }

  // Delete a variation option
  Future<Map<String, dynamic>> deleteVariationOption(int id) async {
    try {
      final response = await http.delete(
        Uri.parse("$baseUrl/variation/option/$id"),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {
          "success": false,
          "message": "Server responded with ${response.statusCode}"
        };
      }
    } catch (e) {
      return {"success": false, "message": e.toString()};
    }
  }
}
