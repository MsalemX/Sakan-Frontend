class RatingModel {
  final int id;
  final int studentId;
  final int? userId; // Adding userId for compatibility
  final int housingId;
  final int rating;
  final String? comment;
  final DateTime? createdAt;
  final String? studentName;

  RatingModel({
    required this.id,
    required this.studentId,
    this.userId,
    required this.housingId,
    required this.rating,
    this.comment,
    this.createdAt,
    this.studentName,
  });

  factory RatingModel.fromJson(Map<String, dynamic> json) {
    return RatingModel(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      studentId: int.tryParse(json['student_id']?.toString() ?? '') ?? 
                 int.tryParse(json['student']?['id']?.toString() ?? '') ?? 0,
      userId: int.tryParse(json['user_id']?.toString() ?? '') ??
              int.tryParse(json['user']?['id']?.toString() ?? '') ??
              int.tryParse(json['student']?['user_id']?.toString() ?? ''),
      housingId: int.tryParse(json['housing_id']?.toString() ?? '') ?? 0,
      rating: int.tryParse(json['rating']?.toString() ?? json['rate']?.toString() ?? '') ?? 0,
      comment: json['comment'],
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'])
          : null,
      studentName: json['user']?['name'] ?? 
                   json['student']?['user']?['name'] ?? 
                   json['student']?['full_name'] ?? 
                   json['student']?['name'] ?? 
                   'طالب',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'student_id': studentId,
      'housing_id': housingId,
      'rating': rating,
      'comment': comment,
      'created_at': createdAt?.toIso8601String(),
    };
  }
}
