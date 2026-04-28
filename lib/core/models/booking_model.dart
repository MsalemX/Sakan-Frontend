import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'housing_model.dart';
import 'user_model.dart';
import '../services/api_service.dart';

class BookingRequestModel {
  final int id;
  final int housingId;
  final int? userId;
  final int? studentId;
  final String? startDate;
  final String? endDate;
  final String status;
  final String? studentName;
  final String? createdAt;
  final StudentModel? student;
  final HousingModel? housing;
  final List<Map<String, dynamic>>? selectedServices;
  final List<int>? rawSelectedServiceIds; // raw IDs from backend

  BookingRequestModel({
    required this.id,
    required this.housingId,
    this.userId,
    this.studentId,
    this.startDate,
    this.endDate,
    required this.status,
    this.studentName,
    this.createdAt,
    this.student,
    this.housing,
    this.selectedServices,
    this.rawSelectedServiceIds,
  });

  BookingRequestModel copyWith({
    int? id,
    int? housingId,
    int? userId,
    int? studentId,
    String? startDate,
    String? endDate,
    String? status,
    String? studentName,
    String? createdAt,
    StudentModel? student,
    HousingModel? housing,
    List<Map<String, dynamic>>? selectedServices,
    List<int>? rawSelectedServiceIds,
  }) {
    return BookingRequestModel(
      id: id ?? this.id,
      housingId: housingId ?? this.housingId,
      userId: userId ?? this.userId,
      studentId: studentId ?? this.studentId,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      status: status ?? this.status,
      studentName: studentName ?? this.studentName,
      createdAt: createdAt ?? this.createdAt,
      student: student ?? this.student,
      housing: housing ?? this.housing,
      selectedServices: selectedServices ?? this.selectedServices,
      rawSelectedServiceIds: rawSelectedServiceIds ?? this.rawSelectedServiceIds,
    );
  }

  String get studentDisplayName {
    if (studentName != null && studentName!.isNotEmpty) return studentName!;
    
    // Check nested student data
    if (student != null) {
      final name = student!.fullName;
      if (name != null && name.isNotEmpty) return name;
    }
    
    return 'طالب غير معروف';
  }

  factory BookingRequestModel.fromJson(Map<String, dynamic> json) {
    // Robust name extraction
    String? name = json['student_name']?.toString() ?? 
                  json['student']?['full_name']?.toString() ??
                  json['student']?['user']?['name']?.toString() ??
                  json['student']?['user']?['full_name']?.toString() ??
                  json['student']?['name']?.toString() ??
                  json['user']?['name']?.toString() ??
                  json['user']?['full_name']?.toString() ??
                  json['student_info']?['name']?.toString() ??
                  json['student_info']?['full_name']?.toString();

    // Robust housing extraction
    HousingModel? housingObj;
    if (json['housing'] != null) {
      if (json['housing'] is Map<String, dynamic>) {
        housingObj = HousingModel.fromJson(json['housing']);
      }
    } 
    
    // If housing is null but we have flat fields, try to construct a partial model
    if (housingObj == null) {
       final int hId = int.tryParse(json['housing_id']?.toString() ?? '') ?? 
                       int.tryParse(json['housing']?['id']?.toString() ?? '') ?? 0;
       
       if (hId > 0) {
         housingObj = HousingModel(
           id: hId,
           title: (json['housing_name'] ?? json['housing_title'] ?? '').toString(),
           description: (json['housing_description'] ?? '').toString(),
           price: double.tryParse((json['housing_price'] ?? 0).toString()) ?? 0.0,
           address: (json['housing_address'] ?? '').toString(),
           city: (json['housing_city'] ?? '').toString(),
           images: (() {
             final imgPath = json['housing_image'] ?? json['image'] ?? json['housing_photo'] ?? json['photo'] ?? json['housing_url'] ?? json['image_url'];
             if (imgPath != null) {
               final url = ApiService.getImageUrl(imgPath.toString());
               if (url != null) return [HousingImageModel(id: 0, url: url)];
             }
             return null;
           })(),
         );
       }
    }

    // Parse raw IDs first
    List<int>? rawIds;
    // Look for service IDs in common keys
    dynamic rawVal = json['selected_services'] ?? 
                    json['services'] ?? 
                    json['service_ids'] ?? 
                    json['selected_service_ids'] ??
                    json['booking_services'] ??
                    json['pivot']?['selected_services'] ??
                    json['pivot']?['services'] ??
                    json['pivot']?['service_id'];

    if (rawVal == null) {
      // Fallback: look for ANY key that contains 'service' and has a list or string starting with [ or containing ,
      for (var entry in json.entries) {
        final key = entry.key.toLowerCase();
        if (key.contains('service')) {
          if (entry.value is List) {
            rawVal = entry.value;
            break;
          } else if (entry.value is String && entry.value.toString().isNotEmpty) {
            final s = entry.value.toString();
            if (s.startsWith('[') || s.contains(',')) {
              rawVal = s;
              break;
            }
          }
        }
      }
    }

    if (rawVal is String && rawVal.isNotEmpty) {
      final s = rawVal.trim();
      if (s.startsWith('[') && s.endsWith(']')) {
        try {
          rawVal = jsonDecode(s);
        } catch (e) {
          debugPrint('Error decoding services JSON string: $e');
          // Try to treat as comma separated if JSON fails
          rawVal = s.replaceAll('[', '').replaceAll(']', '').split(',').map((e) => e.trim()).toList();
        }
      } else if (s.contains(',')) {
        rawVal = s.split(',').map((e) => e.trim()).toList();
      } else {
        // Single ID as string
        rawVal = [s];
      }
    }

    if (rawVal is List && rawVal.isNotEmpty && rawVal.first is! Map) {
      rawIds = rawVal.map((e) => int.tryParse(e.toString()) ?? 0).where((id) => id > 0).toList();
    }

    // Parse full service details
    List<Map<String, dynamic>>? resolvedServices;
    
    // 1. Check for explicit details key
    final details = json['selected_services_details'] ?? json['service_details'] ?? json['services_info'];
    if (details != null && details is List && details.isNotEmpty) {
      resolvedServices = List<Map<String, dynamic>>.from(
        details.map((s) => {
          'name': (s['name'] ?? s['title'] ?? '').toString(),
          'extra_price': double.tryParse((s['extra_price'] ?? s['price'] ?? s['cost'] ?? 0).toString()) ?? 0.0,
        }),
      );
    }

    // 2. Check if the list found contains maps directly
    if (resolvedServices == null && rawVal is List && rawVal.isNotEmpty && rawVal.first is Map) {
      resolvedServices = List<Map<String, dynamic>>.from(
        rawVal.map((s) => {
          'name': (s['name'] ?? s['title'] ?? '').toString(),
          'extra_price': double.tryParse((s['extra_price'] ?? s['price'] ?? s['cost'] ?? 0).toString()) ?? 0.0,
        }),
      );
    }

    // 3. Fallback: match IDs against housing services if available
    if ((resolvedServices == null || resolvedServices.isEmpty) && rawIds != null && rawIds.isNotEmpty) {
      final hServices = housingObj?.services;
      if (hServices != null && hServices.isNotEmpty) {
        resolvedServices = hServices
            .where((s) => s.id != null && rawIds!.contains(s.id))
            .map((s) => {
                  'name': s.name,
                  'extra_price': s.extraPrice,
                })
            .toList();
      }
    }

    return BookingRequestModel(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? '') ?? 0,
      housingId: int.tryParse(json['housing_id']?.toString() ?? '') ??
          int.tryParse(json['housing']?['id']?.toString() ?? '') ??
          int.tryParse(json['housing']?['housing_id']?.toString() ?? '') ??
          0,
      userId: json['user_id'] != null
          ? (json['user_id'] is int ? json['user_id'] : int.tryParse(json['user_id'].toString()))
          : null,
      studentId: json['student_id'] != null
          ? (json['student_id'] is int ? json['student_id'] : int.tryParse(json['student_id'].toString()))
          : null,
      startDate: json['start_date']?.toString(),
      endDate: json['end_date']?.toString(),
      status: json['status']?.toString() ?? 'pending',
      studentName: name,
      createdAt: (json['created_at'] ?? json['createdAt'] ?? json['date'] ?? json['booking_date'])?.toString(),
      student: json['student'] != null && json['student'] is Map<String, dynamic> 
          ? StudentModel.fromJson(json['student']) 
          : null,
      housing: housingObj,
      rawSelectedServiceIds: rawIds,
      selectedServices: resolvedServices,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'housing_id': housingId,
      if (userId != null) 'user_id': userId,
      if (studentId != null) 'student_id': studentId,
      'start_date': startDate,
      'end_date': endDate,
      'status': status,
      if (studentName != null) 'student_name': studentName,
      if (createdAt != null) 'created_at': createdAt,
      if (student != null) 'student': student!.toJson(),
      'housing': housing?.toJson(),
      'selected_services': selectedServices,
      'raw_selected_service_ids': rawSelectedServiceIds,
    };
  }
}
