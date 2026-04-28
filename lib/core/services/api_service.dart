// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/user_model.dart';
import '../models/housing_model.dart';
import '../models/booking_model.dart';
import '../models/interview_model.dart';
import '../models/notification_model.dart';
import '../models/rating_model.dart';
import 'notification_service.dart';

class ApiService {
  static const String baseUrl = 'http://10.145.122.77:8000/api';

  static String? getImageUrl(String? path) {
    if (path == null || path.isEmpty) return null;

    // 1. إذا كان رابطاً خارجياً (مثل جوجل)
    if (path.startsWith('http') && !path.contains('10.145.122.77')) {
      return path;
    }

    final serverHost = baseUrl.replaceFirst('/api', '');
    String cleanPath = path;

    // 2. إذا كان رابطاً كاملاً من السيرفر، نستخرج المسار منه
    if (cleanPath.startsWith('http')) {
      try {
        final uri = Uri.parse(cleanPath);
        cleanPath = uri.path;
      } catch (e) {}
    }

    // 3. تنظيف المسار
    const redundant = ['/', 'storage/', 'public/', 'app/', 'api/'];
    bool found = true;
    while (found) {
      found = false;
      for (var prefix in redundant) {
        if (cleanPath.startsWith(prefix)) {
          cleanPath = cleanPath.substring(prefix.length);
          found = true;
          break;
        }
      }
    }

    return '$serverHost/storage/$cleanPath';
  }

  static String? getRelativePath(String? url) {
    if (url == null || url.isEmpty) return null;
    if (!url.contains('/storage/')) return url;

    // Split by /storage/ and take the last part
    // e.g. http://ip:8000/storage/housings/img.jpg -> housings/img.jpg
    final parts = url.split('/storage/');
    if (parts.length > 1) {
      return parts.last;
    }
    return url;
  }

  static Future<Map<String, dynamic>> login(
    String email,
    String password,
  ) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/login'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({
              'email': email,
              'password': password,
              'fcm_token': await NotificationService.getFCMToken(),
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode >= 500) {
        return {
          'success': false,
          'message':
              'حدث خطأ في الخادم (500). يرجى التأكد من إعدادات الباكند وقاعدة البيانات.',
        };
      }

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return {
          'success': true,
          'token': data['access_token'],
          'user': UserModel.fromJson(data['user']),
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'فشل تسجيل الدخول: بيانات غير صحيحة',
        };
      }
    } catch (e) {
      debugPrint('Login Error: $e');
      String errorMsg = 'خطأ في الاتصال: $e';
      if (baseUrl.contains('localhost') || baseUrl.contains('127.0.0.1')) {
        errorMsg += '\nتأكد من تشغيل السيرفر محلياً.';
      } else {
        errorMsg += '\nتأكد من اتصالك بالإنترنت وصحة رابط السيرفر ($baseUrl)';
      }
      return {'success': false, 'message': errorMsg};
    }
  }

  static Future<Map<String, dynamic>> register(
    Map<String, dynamic> userData, {
    Map<String, File>? images,
  }) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/register'),
      );
      request.headers['Accept'] = 'application/json';

      // Add all text fields (skip nulls and File values)
      userData.forEach((key, value) {
        if (value != null && value is! File) {
          request.fields[key] = value.toString();
        }
      });

      // إرسال توكن الإشعارات أثناء التسجيل
      final fcmToken = await NotificationService.getFCMToken();
      if (fcmToken != null) {
        request.fields['fcm_token'] = fcmToken;
      }

      // Add image files as actual file attachments
      if (images != null) {
        for (var entry in images.entries) {
          if (entry.value.existsSync()) {
            request.files.add(
              await http.MultipartFile.fromPath(entry.key, entry.value.path),
            );
          }
        }
      }

      final streamed = await request.send().timeout(
        const Duration(seconds: 30),
      );
      final response = await http.Response.fromStream(streamed);

      if (response.statusCode >= 500) {
        return {
          'success': false,
          'message':
              'حدث خطأ في الخادم (500) أثناء التسجيل. يرجى مراجعة سجلات الباكند.',
        };
      }

      final data = jsonDecode(response.body);

      if (response.statusCode == 201 || response.statusCode == 200) {
        return {
          'success': true,
          'token': data['access_token'],
          'user': UserModel.fromJson(data['user']),
        };
      } else {
        // Extract first validation error message if available
        String message =
            data['message'] ?? data['error'] ?? 'فشل عملية التسجيل';
        if (data['errors'] != null) {
          final errors = data['errors'] as Map<String, dynamic>;
          final firstError = errors.values.first;
          if (firstError is List && firstError.isNotEmpty) {
            message = firstError.first.toString();
          }
        }
        return {'success': false, 'message': message};
      }
    } catch (e) {
      debugPrint('Register Error: $e');
      return {'success': false, 'message': 'خطأ في الاتصال: $e'};
    }
  }

  // --- Housings ---
  static Future<Map<String, dynamic>> getHousings(String token) async {
    try {
      debugPrint('Fetching housings from: $baseUrl/housing');
      final response = await http
          .get(
            Uri.parse('$baseUrl/housing'),
            headers: {
              'Accept': 'application/json',
              if (token.isNotEmpty) 'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 15));

      debugPrint('GetHousings status: ${response.statusCode}');

      if (response.statusCode >= 500) {
        return {
          'success': false,
          'message': 'خطأ داخلي في الخادم (500). يرجى مراجعة سجلات الباكند.',
        };
      }

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        // Handle various JSON structures: direct list, data wrapper, or housings wrapper
        List housingsData = [];
        if (data is List) {
          housingsData = data;
        } else if (data is Map) {
          housingsData = data['data'] ?? data['housings'] ?? [];
        }

        debugPrint('Fetched ${housingsData.length} items from server');

        final List<HousingModel> housingsList = [];
        for (var item in housingsData) {
          try {
            housingsList.add(HousingModel.fromJson(item));
          } catch (e) {
            debugPrint('Error parsing an individual housing item: $e');
            // Skip broken items instead of failing the whole list
          }
        }

        return {'success': true, 'housings': housingsList};
      } else {
        debugPrint('Failed to get housings: ${response.body}');
        return {
          'success': false,
          'message':
              data['message'] ??
              'فشل جلب قائمة المساكن: (كود ${response.statusCode})',
        };
      }
    } catch (e) {
      debugPrint('Error in getHousings: $e');
      return {'success': false, 'message': 'خطأ في الاتصال أو البيانات: $e'};
    }
  }

  static Future<Map<String, dynamic>> getOwnerHousings(String token) async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/housing/mine'),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        // The backend returns a list directly or wrapped in data
        final List housingsData = (data is List) ? data : (data['data'] ?? []);
        return {
          'success': true,
          'housings': housingsData
              .map((json) => HousingModel.fromJson(json))
              .toList(),
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'فشل جلب مساكنك الخاصة',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'خطأ في الاتصال: $e'};
    }
  }

  // --- Booking Requests ---
  static Future<Map<String, dynamic>> createBookingRequest({
    required int housingId,
    required String token,
    List<int>? serviceIds,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/booking-requests'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'housing_id': housingId,
              'selected_services':
                  serviceIds ?? [], // Send list of selected service IDs
            }),
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);

      if (response.statusCode == 201) {
        return {'success': true, 'message': 'تم إرسال طلب الحجز بنجاح'};
      } else if (response.statusCode == 200) {
        return {
          'success': true,
          'message': 'تم إعادة تفعيل طلب الحجز السابق بنجاح',
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'فشل إرسال طلب الحجز',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'خطأ في الاتصال: $e'};
    }
  }

  static Future<Map<String, dynamic>> getBookingRequests(String token) async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/booking-requests'),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);
      debugPrint('Raw Booking Requests Response: ${response.body}');

      if (response.statusCode == 200) {
        final List bookingsData = (data is List) ? data : (data['data'] ?? []);
        if (bookingsData.isNotEmpty) {
          debugPrint('First Booking Item Keys: ${bookingsData.first.keys}');
          debugPrint(
            'First Booking Student Object: ${bookingsData.first['student']}',
          );
        }

        List<BookingRequestModel> bookings = [];
        for (var item in bookingsData) {
          try {
            bookings.add(BookingRequestModel.fromJson(item));
          } catch (e) {
            debugPrint('Error parsing individual booking record: $e');
          }
        }

        return {'success': true, 'bookings': bookings};
      } else {
        return {
          'success': false,
          'message':
              data['message'] ??
              'فشل جلب طلبات الحجز (الكود ${response.statusCode})',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'خطأ في الاتصال: $e'};
    }
  }

  static Future<Map<String, dynamic>> getMyBookings(String token) async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/my-bookings'),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 15));

      debugPrint('--- [DEBUG] Raw /my-bookings Response ---');
      debugPrint('Status Code: ${response.statusCode}');
      debugPrint('Body: ${response.body}');
      debugPrint('-------------------------------------------');

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        // Handle various JSON structures: list, data['data'], data['bookings'], data['data']['bookings']
        dynamic rawList = [];
        if (data is List) {
          rawList = data;
        } else if (data is Map) {
          rawList =
              data['bookings'] ??
              data['data']?['bookings'] ??
              data['data'] ??
              [];
        }

        final List jsonList = rawList is List ? rawList : [rawList];

        List<BookingRequestModel> bookings = [];
        for (var item in jsonList) {
          try {
            bookings.add(BookingRequestModel.fromJson(item));
          } catch (e) {
            debugPrint('Failed to parse booking item: $item. Error: $e');
          }
        }

        return {'success': true, 'bookings': bookings};
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'فشل جلب الحجوزات',
        };
      }
    } catch (e) {
      debugPrint('--- [DEBUG] /my-bookings Connection Error: $e ---');
      return {'success': false, 'message': 'خطأ في الاتصال: $e'};
    }
  }

  static Future<Map<String, dynamic>> cancelBooking(
    int bookingId,
    String token,
  ) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/booking-requests/$bookingId/cancel'),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        return {'success': true, 'message': 'تم إلغاء الحجز بنجاح'};
      } else {
        final data = jsonDecode(response.body);
        return {
          'success': false,
          'message': data['message'] ?? 'فشل إلغاء الحجز',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'خطأ في الاتصال: $e'};
    }
  }

  // --- Interviews ---
  static Future<Map<String, dynamic>> getInterviews(
    String token, {
    bool isOwner = false,
  }) async {
    try {
      final endpoint = isOwner ? '/owner/interviews' : '/interviews';
      debugPrint('API Request: GET $baseUrl$endpoint');
      final response = await http
          .get(
            Uri.parse('$baseUrl$endpoint'),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 15));

      debugPrint('API Response Status: ${response.statusCode}');
      debugPrint('API Response Body: ${response.body}');
      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        final List interviewsData = (data is List)
            ? data
            : (data['data'] ?? []);
        return {
          'success': true,
          'interviews': interviewsData
              .map((json) => InterviewModel.fromJson(json))
              .toList(),
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'فشل جلب المواعيد',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'خطأ في الاتصال: $e'};
    }
  }

  static Future<Map<String, dynamic>> scheduleInterview({
    required int requestId,
    required String date,
    String? notes,
    required String token,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/interviews'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'request_id': requestId,
              'interview_date': date,
              'notes': notes,
            }),
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);

      if (response.statusCode == 201 || response.statusCode == 200) {
        return {
          'success': true,
          'message': data['message'] ?? 'تم تحديد موعد المقابلة بنجاح',
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'فشل تحديد موعد المقابلة',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'خطأ في الاتصال: $e'};
    }
  }

  static Future<Map<String, dynamic>> updateInterviewResult({
    required int interviewId,
    required String result, // 'passed' or 'failed'
    String? notes,
    required String token,
  }) async {
    try {
      final response = await http
          .patch(
            Uri.parse('$baseUrl/interviews/$interviewId/result'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({'interview_result': result, 'notes': notes}),
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return {
          'success': true,
          'message': data['message'] ?? 'تم تحديث نتيجة المقابلة بنجاح',
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'فشل تحديث نتيجة المقابلة',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'خطأ في الاتصال: $e'};
    }
  }

  static Future<Map<String, dynamic>> updateInterviewDate({
    required int interviewId,
    required String date,
    required String token,
  }) async {
    try {
      final response = await http
          .patch(
            Uri.parse('$baseUrl/interviews/$interviewId/date'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({'interview_date': date}),
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return {
          'success': true,
          'message': data['message'] ?? 'تم تحديث موعد المقابلة بنجاح',
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'فشل تحديث موعد المقابلة',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'خطأ في الاتصال: $e'};
    }
  }

  // --- Notifications ---
  static Future<Map<String, dynamic>> getNotifications(String token) async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/notifications'),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        final List jsonList = (data is List)
            ? data
            : (data['notifications'] ?? data['data'] ?? []);

        return {
          'success': true,
          'notifications': jsonList
              .map((json) => NotificationModel.fromJson(json))
              .toList(),
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'فشل جلب التنبيهات',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'خطأ في الاتصال: $e'};
    }
  }

  // --- Ratings ---
  static Future<Map<String, dynamic>> createRating({
    required int housingId,
    required int rating,
    required String comment,
    required String token,
  }) async {
    try {
      final body = {
        'housing_id': housingId,
        'rating': rating,
        'rate': rating, // Most backends use 'rate' or 'rating'
        'comment': comment,
      };

      debugPrint('Sending Rating Request: $baseUrl/ratings');
      debugPrint('Rating Body: ${jsonEncode(body)}');

      final response = await http
          .post(
            Uri.parse('$baseUrl/ratings'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));

      debugPrint('Rating Response Status: ${response.statusCode}');
      debugPrint('Rating Response Body: ${response.body}');

      if (response.statusCode == 201 || response.statusCode == 200) {
        return {'success': true, 'message': 'تم إضافة التقييم بنجاح'};
      } else {
        final data = jsonDecode(response.body);
        return {
          'success': false,
          'message': data['message'] ?? data['error'] ?? 'فشل إضافة التقييم',
        };
      }
    } catch (e) {
      debugPrint('createRating error: $e');
      return {'success': false, 'message': 'خطأ في الاتصال: $e'};
    }
  }

  static Future<Map<String, dynamic>> getRatings(
    int housingId,
    String token,
  ) async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/ratings?housing_id=$housingId'),
            headers: {
              'Accept': 'application/json',
              if (token.isNotEmpty) 'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        final List ratingsData = data is List ? data : (data['data'] ?? []);
        return {
          'success': true,
          'ratings': ratingsData
              .map((json) => RatingModel.fromJson(json))
              .toList(),
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'فشل جلب التقييمات',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'خطأ في الاتصال: $e'};
    }
  }

  static Future<Map<String, dynamic>> getAverageRating(
    int housingId,
    String token,
  ) async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/ratings/average?housing_id=$housingId'),
            headers: {
              'Accept': 'application/json',
              if (token.isNotEmpty) 'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return {
          'success': true,
          'average': double.tryParse(data['average'].toString()) ?? 0.0,
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'فشل جلب متوسط التقييم',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'خطأ في الاتصال: $e'};
    }
  }

  static Future<Map<String, dynamic>> updateRating({
    required int id,
    required int rating,
    required String comment,
    required String token,
  }) async {
    try {
      final body = {'rate': rating, 'comment': comment};

      final response = await http
          .patch(
            Uri.parse('$baseUrl/ratings/$id'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        return {'success': true, 'message': 'تم تحديث التقييم بنجاح'};
      } else {
        final data = jsonDecode(response.body);
        return {
          'success': false,
          'message': data['message'] ?? 'فشل تحديث التقييم',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'خطأ في الاتصال: $e'};
    }
  }

  static Future<Map<String, dynamic>> deleteRating(int id, String token) async {
    try {
      final response = await http
          .delete(
            Uri.parse('$baseUrl/ratings/$id'),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        return {'success': true, 'message': 'تم حذف التقييم بنجاح'};
      } else {
        final data = jsonDecode(response.body);
        return {
          'success': false,
          'message': data['message'] ?? 'فشل حذف التقييم',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'خطأ في الاتصال: $e'};
    }
  }

  // --- Owner Operations ---
  static Future<Map<String, dynamic>> createHousing(
    Map<String, dynamic> housingData,
    String token, {
    List<File> images = const [],
  }) async {
    try {
      http.Response response;
      if (images.isEmpty) {
        response = await http
            .post(
              Uri.parse('$baseUrl/housing'),
              headers: {
                'Content-Type': 'application/json',
                'Accept': 'application/json',
                'Authorization': 'Bearer $token',
              },
              body: jsonEncode(housingData),
            )
            .timeout(const Duration(seconds: 15));
      } else {
        final request = http.MultipartRequest(
          'POST',
          Uri.parse('$baseUrl/housing'),
        );
        request.headers.addAll({
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        });
        housingData.forEach((key, value) {
          if (value == null) return;
          if (value is List) {
            for (int i = 0; i < value.length; i++) {
              final item = value[i];
              if (item is Map) {
                item.forEach((subKey, subValue) {
                  if (subValue != null) {
                    request.fields['$key[$i][$subKey]'] = subValue.toString();
                  }
                });
              } else {
                request.fields['$key[$i]'] = item.toString();
              }
            }
          } else {
            request.fields[key] = value.toString();
          }
        });
        for (final image in images) {
          request.files.add(
            await http.MultipartFile.fromPath('images[]', image.path),
          );
        }
        final streamed = await request.send().timeout(
          const Duration(seconds: 30),
        );
        response = await http.Response.fromStream(streamed);
      }
      final data = jsonDecode(response.body);
      if (response.statusCode == 201 || response.statusCode == 200) {
        return {'success': true, 'message': 'تم إضافة السكن بنجاح'};
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'فشل إضافة السكن',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'خطأ في الاتصال: $e'};
    }
  }

  static Future<Map<String, dynamic>> updateHousing(
    int id,
    Map<String, dynamic> housingData,
    String token, {
    List<File> images = const [],
  }) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/housing/$id'),
      );
      request.headers.addAll({
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      });
      request.fields['_method'] = 'PUT';

      housingData.forEach((key, value) {
        if (value == null) return;
        if (value is List) {
          for (int i = 0; i < value.length; i++) {
            final item = value[i];
            if (item is Map) {
              item.forEach((subKey, subValue) {
                if (subValue != null) {
                  request.fields['$key[$i][$subKey]'] = subValue.toString();
                }
              });
            } else {
              request.fields['$key[$i]'] = item.toString();
            }
          }
        } else {
          request.fields[key] = value.toString();
        }
      });

      for (final image in images) {
        request.files.add(
          await http.MultipartFile.fromPath('images[]', image.path),
        );
      }

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 30),
      );
      final response = await http.Response.fromStream(streamedResponse);
      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return {
          'success': true,
          'message': data['message'] ?? 'تم تحديث السكن بنجاح',
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'فشل تحديث السكن',
        };
      }
    } catch (e) {
      debugPrint('updateHousing error: $e');
      return {'success': false, 'message': 'خطأ في الاتصال: $e'};
    }
  }

  static Future<Map<String, dynamic>> getHousingById(
    int id,
    String token,
  ) async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/housing/$id'),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        // Handle both data wrapper and direct object
        final housingJson = data['data'] ?? data;
        return {'success': true, 'housing': HousingModel.fromJson(housingJson)};
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'فشل جلب تفاصيل السكن',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'خطأ في الاتصال: $e'};
    }
  }

  static Future<Map<String, dynamic>> deleteHousing(
    int id,
    String token,
  ) async {
    try {
      final response = await http
          .delete(
            Uri.parse('$baseUrl/housing/$id'),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        return {'success': true, 'message': 'تم حذف السكن بنجاح'};
      } else {
        final data = jsonDecode(response.body);
        return {
          'success': false,
          'message': data['message'] ?? 'فشل حذف السكن',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'خطأ في الاتصال: $e'};
    }
  }

  static Future<Map<String, dynamic>> updateBookingStatus(
    int bookingId,
    String status,
    String token,
  ) async {
    try {
      final response = await http
          .patch(
            Uri.parse('$baseUrl/booking-requests/$bookingId/status'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({'status': status}),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        return {'success': true, 'message': 'تم تحديث حالة الطلب بنجاح'};
      } else {
        final data = jsonDecode(response.body);
        return {
          'success': false,
          'message': data['message'] ?? 'فشل تحديث حالة الطلب',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'خطأ في الاتصال: $e'};
    }
  }

  // --- Admin Operations ---

  static Future<Map<String, dynamic>> getAllUsers(String token) async {
    try {
      debugPrint('Fetching all users via admin route...');
      final response = await http
          .get(
            Uri.parse('$baseUrl/admin/users'),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 15));

      debugPrint('GetUsers status: ${response.statusCode}');
      debugPrint('GetUsers body: ${response.body}');

      if (response.statusCode == 200) {
        final dynamic data = jsonDecode(response.body);
        List usersData = [];

        if (data is List) {
          usersData = data;
        } else if (data is Map) {
          if (data.containsKey('users')) {
            usersData = data['users'] as List;
          } else if (data.containsKey('data')) {
            final dynamic dataField = data['data'];
            if (dataField is List) {
              usersData = dataField;
            } else if (dataField is Map) {
              usersData = [dataField];
            }
          } else if (data.containsKey('id')) {
            usersData = [data];
          }
        }

        return {
          'success': true,
          'users': usersData.map((u) => UserModel.fromJson(u)).toList(),
        };
      } else {
        final data = jsonDecode(response.body);
        return {
          'success': false,
          'message': data['message'] ?? 'فشل جلب المستخدمين',
        };
      }
    } catch (e) {
      debugPrint('GetUsers error: $e');
      return {'success': false, 'message': 'خطأ في الاتصال: $e'};
    }
  }

  static Future<Map<String, dynamic>> deleteUser(int id, String token) async {
    try {
      debugPrint('Deleting user $id via admin route...');
      final response = await http
          .delete(
            Uri.parse('$baseUrl/admin/users/$id'),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 15));

      debugPrint('DeleteUser status: ${response.statusCode}');
      debugPrint('DeleteUser body: ${response.body}');

      if (response.statusCode == 200) {
        return {'success': true, 'message': 'تم حذف المستخدم بنجاح'};
      } else {
        final data = jsonDecode(response.body);
        return {
          'success': false,
          'message': data['message'] ?? 'فشل حذف المستخدم',
        };
      }
    } catch (e) {
      debugPrint('DeleteUser error: $e');
      return {'success': false, 'message': 'خطأ في الاتصال: $e'};
    }
  }

  static Future<Map<String, dynamic>> verifyHousing(
    int id,
    bool status,
    String token,
  ) async {
    try {
      final String action = status ? 'approve' : 'reject';
      final response = await http
          .post(
            Uri.parse('$baseUrl/admin/$action-housing/$id'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        return {
          'success': true,
          'message': status ? 'تم توثيق السكن بنجاح' : 'تم رفض السكن بنجاح',
        };
      } else {
        final data = jsonDecode(response.body);
        return {
          'success': false,
          'message': data['message'] ?? 'فشل تحديث حالة السكن',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'خطأ في الاتصال: $e'};
    }
  }

  static Future<Map<String, dynamic>> getPlatformStats(String token) async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/admin/stats'),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        // The backend returns the object directly, not wrapped in a 'stats' key
        return {'success': true, 'stats': data};
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'فشل جلب الإحصائيات',
        };
      }
    } catch (e) {
      // Return mock stats if endpoint fails during dev
      return {
        'success': true,
        'stats': {'users_count': 150, 'housings_count': 45},
      };
    }
  }

  static Future<Map<String, dynamic>> getPendingOwners(String token) async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/admin/pending-owners'),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final List ownersData = jsonDecode(response.body);
        return {
          'success': true,
          'owners': ownersData.map((u) => UserModel.fromJson(u)).toList(),
        };
      } else {
        final data = jsonDecode(response.body);
        debugPrint('API Error ${response.statusCode}: ${response.body}');
        return _getMockOwners(
          'خطأ ${response.statusCode}: ${data['message'] ?? 'فشل جلب البيانات'}',
        );
      }
    } catch (e) {
      debugPrint('Connection Error: $e');
      return _getMockOwners('خطأ في الاتصال: $e');
    }
  }

  static Map<String, dynamic> _getMockOwners(String message) {
    return {
      'success': true,
      'message': message,
      'is_mock': true,
      'owners': [
        UserModel(
          id: 99,
          name: 'تجربة مالك 1 (بيانات تجريبية)',
          email: 'owner1@test.com',
          role: RoleModel(id: 2, name: 'HousingOwner'),
          housingOwner: HousingOwnerModel(
            commercialRegister: '123456789',
            isApproved: false,
          ),
        ),
        UserModel(
          id: 100,
          name: 'تجربة مالك 2 (بيانات تجريبية)',
          email: 'owner2@test.com',
          role: RoleModel(id: 2, name: 'HousingOwner'),
          housingOwner: HousingOwnerModel(
            commercialRegister: '987654321',
            isApproved: false,
          ),
        ),
      ],
    };
  }

  static Future<Map<String, dynamic>> approveOwner(
    int userId,
    String token,
  ) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/admin/approve-owner/$userId'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        return {'success': true, 'message': 'تم تفعيل حساب المالك بنجاح'};
      } else {
        final data = jsonDecode(response.body);
        return {
          'success': false,
          'message': data['message'] ?? 'فشل تفعيل حساب المالك',
        };
      }
    } catch (e) {
      return {'success': true, 'message': 'تمت العملية بنجاح (بيئة تجريبية)'};
    }
  }

  static Future<Map<String, dynamic>> rejectOwner(
    int userId,
    String token,
  ) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/admin/reject-owner/$userId'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        return {'success': true, 'message': 'تم رفض الطلب وحذف الحساب بنجاح'};
      } else {
        final data = jsonDecode(response.body);
        return {
          'success': false,
          'message': data['message'] ?? 'فشل رفض الحساب',
        };
      }
    } catch (e) {
      return {'success': true, 'message': 'تمت العملية بنجاح (بيئة تجريبية)'};
    }
  }

  static Future<Map<String, dynamic>> getPendingHousings(String token) async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/admin/pending-housings'),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final dynamic data = jsonDecode(response.body);
        List housingsData = [];

        if (data is List) {
          housingsData = data;
        } else if (data is Map) {
          if (data.containsKey('data')) {
            final dynamic dataField = data['data'];
            if (dataField is List) {
              housingsData = dataField;
            }
          }
        }

        return {
          'success': true,
          'housings': housingsData
              .map((h) => HousingModel.fromJson(h))
              .toList(),
        };
      } else {
        return {'success': false, 'message': 'فشل جلب السكنات المعلقة'};
      }
    } catch (e) {
      debugPrint('Error in getPendingHousings: $e');
      return {
        'success': true,
        'housings': [], // Fallback empty
      };
    }
  }

  static Future<Map<String, dynamic>> updateAdminProfile(
    String token,
    String name,
    String? imagePath,
  ) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/admin/profile'),
      );
      request.headers.addAll({
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      });

      request.fields['name'] = name;

      if (imagePath != null && imagePath.isNotEmpty) {
        request.files.add(
          await http.MultipartFile.fromPath('image', imagePath),
        );
      }

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 20),
      );
      final response = await http.Response.fromStream(streamedResponse);
      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return {
          'success': true,
          'message': data['message'] ?? 'تم تحديث الملف الشخصي بنجاح',
          'user': data['user'],
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'فشل تحديث الملف الشخصي',
        };
      }
    } catch (e) {
      debugPrint('updateAdminProfile error: $e');
      return {'success': false, 'message': 'خطأ في الاتصال: $e'};
    }
  }

  static Future<Map<String, dynamic>> updateOwnerProfile(
    String token,
    String name,
    String? imagePath,
  ) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/owner/profile'),
      );
      request.headers.addAll({
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      });

      request.fields['name'] = name;

      if (imagePath != null && imagePath.isNotEmpty) {
        request.files.add(
          await http.MultipartFile.fromPath('image', imagePath),
        );
      }

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 20),
      );
      final response = await http.Response.fromStream(streamedResponse);
      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return {
          'success': true,
          'message': data['message'] ?? 'تم تحديث الملف الشخصي بنجاح',
          'user': data['user'],
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'فشل تحديث الملف الشخصي',
        };
      }
    } catch (e) {
      debugPrint('updateOwnerProfile error: $e');
      return {'success': false, 'message': 'خطأ في الاتصال: $e'};
    }
  }

  static Future<Map<String, dynamic>> getOwnerStats(String token) async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/admin/owner-stats'),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {
          'success': true,
          'stats': data, // The backend returns an array of stats objects
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'فشل جلب إحصائيات الملاك',
        };
      }
    } catch (e) {
      debugPrint('Error in getOwnerStats: $e');
      return {'success': false, 'message': 'خطأ في الاتصال: $e'};
    }
  }

  static Future<Map<String, dynamic>> removeStudentFromHousing({
    required int housingId,
    required int studentId,
    required String token,
  }) async {
    try {
      final response = await http
          .delete(
            Uri.parse('$baseUrl/housing/$housingId/remove-student'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({'student_id': studentId}),
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {
          'success': true,
          'message': data['message'] ?? 'تم إخراج الطالبة من السكن بنجاح',
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'فشل إخراج الطالبة من السكن',
        };
      }
    } catch (e) {
      debugPrint('Error in removeStudentFromHousing: $e');
      return {'success': false, 'message': 'خطأ في الاتصال: $e'};
    }
  }

  static Future<Map<String, dynamic>> getStudentProfile(String token) async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/student/profile'),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return {
          'success': true,
          'student': StudentModel.fromJson(data['student']),
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'فشل جلب ملف الطالب',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'خطأ في الاتصال: $e'};
    }
  }

  static Future<Map<String, dynamic>> updateStudentProfile({
    required String token,
    required Map<String, String> fields,
    Map<String, File>? images,
  }) async {
    try {
      // Laravel PATCH often has issues with MultipartRequest, so we use POST with _method=PATCH
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/student/profile'),
      );

      request.headers.addAll({
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      });

      request.fields['_method'] = 'PATCH';
      request.fields.addAll(fields);

      if (images != null) {
        for (var entry in images.entries) {
          if (entry.value.existsSync()) {
            request.files.add(
              await http.MultipartFile.fromPath(entry.key, entry.value.path),
            );
          }
        }
      }

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 40),
      );
      final response = await http.Response.fromStream(streamedResponse);
      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return {
          'success': true,
          'message': data['message'] ?? 'تم تحديث الملف الشخصي بنجاح',
          'student': data['student'] != null
              ? StudentModel.fromJson(data['student'])
              : null,
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'فشل تحديث الملف الشخصي',
        };
      }
    } catch (e) {
      debugPrint('updateStudentProfile error: $e');
      return {'success': false, 'message': 'خطأ في الاتصال: $e'};
    }
  }
}
