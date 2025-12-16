import 'dart:convert';
import 'package:http/http.dart' as http;

class InventoryService {
  final String baseUrl = "https://rgptechsolution.net/monar_api/public/api";
  final String token;

  InventoryService({required this.token});

  Map<String, String> get _headers => {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      };

  Future<Map<String, dynamic>> fetchStocks({int page = 1}) async {
    try {
      final uri = Uri.parse("$baseUrl/inventories?page=$page");
      final response = await http.get(uri, headers: _headers);

      if (response.statusCode != 200) {
        return {
          "success": false,
          "message": "Server error: ${response.statusCode}"
        };
      }

      final data = jsonDecode(response.body);

      if (data["success"] != true) {
        return {"success": false, "message": "Failed to load inventory"};
      }

      final rawData = data["data"];

      // Ensure we always return a Map
      final Map<String, List<Map<String, dynamic>>> formattedData = {};
      if (rawData is Map) {
        rawData.forEach((key, value) {
          if (value is List) {
            formattedData[key] = value
                .map<Map<String, dynamic>>((e) => Map<String, dynamic>.from(e))
                .toList();
          } else {
            formattedData[key] = [];
          }
        });
      }

      final pagination = data["pagination"] ??
          {"current_page": 1, "last_page": 1, "total": formattedData.length};

      return {"success": true, "data": formattedData, "pagination": pagination};
    } catch (e) {
      return {"success": false, "message": e.toString()};
    }
  }
}
