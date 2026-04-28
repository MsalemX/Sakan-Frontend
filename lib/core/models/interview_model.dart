import 'booking_model.dart';
import 'housing_model.dart';

class InterviewModel {
  final int id;
  final int bookingRequestId;
  final String scheduledAt;
  final String? result;
  final String? status;
  final String? notes;
  final BookingRequestModel? bookingRequest;
  final HousingModel? housing;
  final Map<String, dynamic>? student;
  final String? studentName;
  
  String get studentDisplayName {
    // 1. Try explicitly extracted studentName
    if (studentName != null && studentName!.isNotEmpty) return studentName!;

    // 2. Try student map directly (Interview Level)
    if (student != null) {
      final name = student!['full_name'] ?? 
                 student!['name'] ?? 
                 student!['student_name'] ??
                 student!['user']?['name'] ??
                 student!['user']?['full_name'];
      if (name != null) return name.toString();
    }
    
    // 3. Try booking request student fields
    if (bookingRequest != null) {
      // 3a. Explicit student name in request
      if (bookingRequest!.studentName != null && bookingRequest!.studentName!.isNotEmpty) {
        return bookingRequest!.studentName!;
      }
      
      // 3b. Student model in request
      if (bookingRequest!.student?.fullName != null && bookingRequest!.student!.fullName!.isNotEmpty) {
        return bookingRequest!.student!.fullName!;
      }
    }
    
    // 4. Last resort: check if there's a name in the booking request map itself if not parsed
    return 'طالب غير معروف';
  }

  InterviewModel({
    required this.id,
    required this.bookingRequestId,
    required this.scheduledAt,
    this.result,
    this.status,
    this.notes,
    this.bookingRequest,
    this.housing,
    this.student,
    this.studentName,
  });

  factory InterviewModel.fromJson(Map<String, dynamic> json) {
    return InterviewModel(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? '') ?? 0,
      bookingRequestId: json['booking_request_id'] is int 
          ? json['booking_request_id'] 
          : int.tryParse(json['booking_request_id']?.toString() ?? '') ?? 0,
      scheduledAt: (json['scheduled_at'] ?? json['scheduledAt'] ?? json['interview_date'] ?? json['date'])?.toString() ?? '',
      result: (json['interview_result'] ?? json['result'])?.toString(),
      status: (json['interview_status'] ?? json['status'])?.toString(),
      notes: json['notes']?.toString(),
      bookingRequest: (json['booking_request'] ?? json['request']) != null && 
                      (json['booking_request'] ?? json['request']) is Map<String, dynamic>
          ? BookingRequestModel.fromJson(json['booking_request'] ?? json['request'])
          : null,
      housing: json['housing'] != null && json['housing'] is Map<String, dynamic>
          ? HousingModel.fromJson(json['housing'])
          : (json['housing_id'] != null 
              ? HousingModel(
                  id: int.tryParse(json['housing_id'].toString()) ?? 0,
                  title: '',
                  description: '',
                  price: 0,
                  address: '',
                  city: '',
                )
              : null),
      student: (json['student'] ?? json['user'] ?? json['student_info'] ?? json['user_info']) is Map<String, dynamic> 
          ? (json['student'] ?? json['user'] ?? json['student_info'] ?? json['user_info']) 
          : null,
      studentName: json['student_name']?.toString() ?? 
                  json['student']?['full_name']?.toString() ??
                  json['student']?['name']?.toString() ??
                  json['student']?['user']?['name']?.toString() ??
                  json['user']?['name']?.toString() ??
                  json['user']?['full_name']?.toString() ??
                  json['booking_request']?['student_name']?.toString() ??
                  json['booking']?['student_name']?.toString() ??
                  json['booking_request']?['student']?['full_name']?.toString() ??
                  json['booking']?['student']?['full_name']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'booking_request_id': bookingRequestId,
      'scheduled_at': scheduledAt,
      'result': result,
      'status': status,
      'notes': notes,
      'booking_request': bookingRequest?.toJson(),
      'housing': housing?.toJson(),
      'student': student,
      'student_name': studentName,
    };
  }
}
