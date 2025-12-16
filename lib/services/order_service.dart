import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

class OrderService {
  final String baseUrl = "https://rgptechsolution.net/monar_api/public/api";

  Future<Map<String, dynamic>> processPayment({
    required String token,
    required int bankId,
    required double paymentAmount,
    File? proofPayment,
  }) async {
    var uri = Uri.parse('$baseUrl/orders/process-payment');

    var request = http.MultipartRequest('POST', uri)
      ..headers.addAll({
        "Accept": "application/json",
        "Authorization": "Bearer $token",
        "Content-Type": "application/json",
      })
      ..fields['bank_id'] = bankId.toString()
      ..fields['payment_amount'] = paymentAmount.toString();

    if (proofPayment != null) {
      request.files.add(
        await http.MultipartFile.fromPath(
          "proof_payment",
          proofPayment.path,
          filename: proofPayment.path.split('/').last,
        ),
      );
    }

    final response = await request.send();
    final respStr = await response.stream.bytesToString();

    if (response.statusCode == 200 || response.statusCode == 201) {
      return json.decode(respStr);
    } else if (response.statusCode == 422) {
      final data = json.decode(respStr);
      return {'success': false, 'errors': data['errors']};
    } else {
      throw Exception('Failed to process payment: $respStr');
    }
  }

  Future<List<Map<String, dynamic>>> fetchOrders(String token) async {
    final uri = Uri.parse('$baseUrl/orders');
    final response = await http.get(uri, headers: {
      "Accept": "application/json",
      "Authorization": "Bearer $token",
    });

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      // use 'orders' key from API response
      return List<Map<String, dynamic>>.from(data['orders']);
    } else {
      throw Exception('Failed to fetch orders: ${response.body}');
    }
  }

  Future<Map<String, dynamic>> submitReview({
    required String token,
    required int orderId,
    required int productId,
    required int rating,
    required String comment,
  }) async {
    final uri =
        Uri.parse('$baseUrl/order/reviews'); // adjust API endpoint if different
    final response = await http.post(uri,
        headers: {
          "Accept": "application/json",
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
        body: json.encode({
          "order_id": orderId,
          "product_id": productId,
          "rating": rating,
          "comment": comment,
        }));

    if (response.statusCode == 200 || response.statusCode == 201) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to submit review: ${response.body}');
    }
  }

  Future<List<Map<String, dynamic>>> fetchOrderReviews({
    required String token,
    required int orderId,
  }) async {
    final uri = Uri.parse('$baseUrl/orders/$orderId/reviews');
    final response = await http.get(uri, headers: {
      "Accept": "application/json",
      "Authorization": "Bearer $token",
    });

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      // 'items' key contains the products with reviews
      return List<Map<String, dynamic>>.from(data['items']);
    } else {
      throw Exception('Failed to fetch order reviews: ${response.body}');
    }
  }

  Future<List<Map<String, dynamic>>> fetchPendingOrders(String token) async {
    final uri = Uri.parse('$baseUrl/pending/orders');
    final response = await http.get(uri, headers: {
      "Accept": "application/json",
      "Authorization": "Bearer $token",
    });

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      // use 'orders' key from API response
      return List<Map<String, dynamic>>.from(data['orders']);
    } else {
      throw Exception('Failed to fetch orders: ${response.body}');
    }
  }

  Future<Map<String, dynamic>> markOrderAsReceived({
    required String token,
    required int orderId,
  }) async {
    final url = Uri.parse("$baseUrl/orders/$orderId/mark-received");

    final response = await http.put(
      url,
      headers: {
        "Accept": "application/json",
        "Authorization": "Bearer $token",
        "Content-Type": "application/json",
      },
      body: jsonEncode({"status": "completed"}),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to update order status');
    }
  }

  Future<Map<String, dynamic>> markOrderAsCancelled({
    required String token,
    required int orderId,
  }) async {
    final url = Uri.parse("$baseUrl/orders/$orderId/mark-cancelled");

    final response = await http.put(
      url,
      headers: {
        "Accept": "application/json",
        "Authorization": "Bearer $token",
        "Content-Type": "application/json",
      },
      body: jsonEncode({"status": "cancelled"}),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to update order status');
    }
  }

  Future<List<Map<String, dynamic>>> fetchCompletedOrders(String token) async {
    final uri = Uri.parse('$baseUrl/completed/orders');
    final response = await http.get(uri, headers: {
      "Accept": "application/json",
      "Authorization": "Bearer $token",
    });

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      // use 'orders' key from API response
      return List<Map<String, dynamic>>.from(data['orders']);
    } else {
      throw Exception('Failed to fetch orders: ${response.body}');
    }
  }

  Future<Map<String, dynamic>> getNotificationCount(String token) async {
    final url = Uri.parse("$baseUrl/notification/count");

    final response = await http.get(
      url,
      headers: {
        "Accept": "application/json",
        "Authorization": "Bearer $token",
      },
    );

    if (response.statusCode != 200) {
      throw Exception("Failed to get notification count: ${response.body}");
    }

    final res = jsonDecode(response.body);
    return {
      "success": res['success'] ?? false,
      "count": res['count'] ?? 0,
    };
  }

  Future<List<Map<String, dynamic>>> fetchNotifications(String token) async {
    final uri = Uri.parse('$baseUrl/notifications');
    final response = await http.get(uri, headers: {
      "Accept": "application/json",
      "Authorization": "Bearer $token",
    });

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return List<Map<String, dynamic>>.from(data['notifications']);
    } else {
      throw Exception('Failed to fetch notifcations: ${response.body}');
    }
  }

  Future<Map<String, dynamic>> markNotificationRead({
    required String token,
    required int notificationId,
  }) async {
    final url = Uri.parse("$baseUrl/notifications/$notificationId/mark-read");

    final response = await http.put(
      url,
      headers: {
        "Accept": "application/json",
        "Authorization": "Bearer $token",
        "Content-Type": "application/json",
      },
      body: jsonEncode({"status": "read"}),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to update notification status');
    }
  }
}
