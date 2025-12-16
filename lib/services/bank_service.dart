import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

class BankService {
  final String baseUrl = "https://rgptechsolution.net/monar_api/public/api";
  final String token;

  BankService({required this.token});

  Map<String, String> get headers => {
        "Accept": "application/json",
        "Authorization": "Bearer $token",
      };

  Future<List<Map<String, dynamic>>> fetchBanks() async {
    try {
      final response = await http.get(
        Uri.parse("$baseUrl/banks"),
        headers: headers,
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data["success"] == true) {
        final List<dynamic> banks = data["bank"] ?? [];

        return banks.map((b) {
          final Map<String, dynamic> bankMap = Map<String, dynamic>.from(b);
          if (bankMap["qr_code"] == null ||
              bankMap["qr_code"].toString().isEmpty) {
            bankMap["qr_code"] =
                "https://via.placeholder.com/150?text=No+Image";
          }
          return bankMap;
        }).toList();
      }

      return [];
    } catch (e) {
      return [];
    }
  }

  Future<Map<String, dynamic>> addBank({
    required String bankName,
    String? accountName,
    String? accountNumber,
    required String status,
    File? qrImage,
  }) async {
    try {
      var uri = Uri.parse("$baseUrl/banks");
      var request = http.MultipartRequest("POST", uri);
      request.headers.addAll(headers);

      request.fields["bank_name"] = bankName;
      request.fields["account_name"] = accountName ?? "";
      request.fields["account_number"] = accountNumber ?? "";
      request.fields["status"] = status;

      if (qrImage != null && await qrImage.exists()) {
        request.files.add(await http.MultipartFile.fromPath(
          "qr_code",
          qrImage.path,
          filename: qrImage.path.split('/').last,
        ));
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      final responseData = jsonDecode(response.body);

      if (response.statusCode == 201) {
        return {"success": true, "data": responseData['data']};
      }

      // Return validation errors if any
      return {
        "success": false,
        "message": responseData['errors'] ?? responseData['message'] ?? "Failed"
      };
    } catch (e) {
      return {"success": false, "message": "Error: $e"};
    }
  }

  Future<Map<String, dynamic>> updateBank({
    required int id,
    required String bankName,
    String? accountName,
    String? accountNumber,
    required String status,
    File? qrImage,
  }) async {
    try {
      var uri = Uri.parse("$baseUrl/banks/$id");
      var request = http.MultipartRequest("POST", uri);
      request.headers.addAll(headers);
      request.fields["_method"] = "PUT"; // Laravel method override

      request.fields["bank_name"] = bankName;
      request.fields["account_name"] = accountName ?? "";
      request.fields["account_number"] = accountNumber ?? "";
      request.fields["status"] = status;

      if (qrImage != null && await qrImage.exists()) {
        request.files.add(await http.MultipartFile.fromPath(
          "qr_code",
          qrImage.path,
          filename: qrImage.path.split('/').last,
        ));
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return {"success": true, "data": responseData['data']};
      }

      return {
        "success": false,
        "message": responseData['errors'] ?? responseData['message'] ?? "Failed"
      };
    } catch (e) {
      return {"success": false, "message": "Error: $e"};
    }
  }

  Future<Map<String, dynamic>> deleteBank(int id) async {
    try {
      final response = await http.delete(
        Uri.parse("$baseUrl/banks/$id"),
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
}
