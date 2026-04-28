class UserModel {
  final int id;
  final String name;
  final String email;
  final String? profileImage;
  final RoleModel? role;
  final StudentModel? student;
  final HousingOwnerModel? housingOwner;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.profileImage,
    this.role,
    this.student,
    this.housingOwner,
  });

  UserModel copyWith({
    int? id,
    String? name,
    String? email,
    String? profileImage,
    RoleModel? role,
    StudentModel? student,
    HousingOwnerModel? housingOwner,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      profileImage: profileImage ?? this.profileImage,
      role: role ?? this.role,
      student: student ?? this.student,
      housingOwner: housingOwner ?? this.housingOwner,
    );
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final housingOwnerModel = json['housing_owner'] != null
        ? HousingOwnerModel.fromJson(json['housing_owner'])
        : null;
    final studentModel = json['student'] != null
        ? StudentModel.fromJson(json['student'])
        : null;
        
    return UserModel(
      id: json['id'],
      name: json['name'],
      email: json['email'],
      profileImage: json['profile_image'] ?? 
                   json['image'] ?? 
                   json['avatar'] ?? // ← إضافة دعم حقل avatar القادم من Google
                   studentModel?.profileImage ?? 
                   housingOwnerModel?.profileImage,
      role: json['role'] != null ? RoleModel.fromJson(json['role']) : null,
      student: studentModel,
      housingOwner: housingOwnerModel,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'profile_image': profileImage,
      'role': role?.toJson(),
      'student': student?.toJson(),
      'housing_owner': housingOwner?.toJson(),
    };
  }
}

class RoleModel {
  final int id;
  final String name;

  RoleModel({required this.id, required this.name});

  factory RoleModel.fromJson(Map<String, dynamic> json) {
    return RoleModel(id: json['id'], name: json['name']);
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'name': name};
  }
}

class StudentModel {
  final int? id;
  final String? fullName;
  final String? universityName;
  final String? major;
  final String? academicLevel;
  final String? phoneNumber;
  final String? address;
  final String? nationality;
  final String? personalIdImage;
  final String? fatherIdImage;
  final String? universityCardImage;
  final String? proofOfEnrollment;
  final String? profileImage;

  StudentModel({
    this.id,
    this.fullName,
    this.universityName,
    this.major,
    this.academicLevel,
    this.phoneNumber,
    this.address,
    this.nationality,
    this.personalIdImage,
    this.fatherIdImage,
    this.universityCardImage,
    this.proofOfEnrollment,
    this.profileImage,
  });

  factory StudentModel.fromJson(Map<String, dynamic> json) {
    return StudentModel(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? '') ?? 0,
      fullName: json['full_name']?.toString() ?? json['name']?.toString() ?? json['user']?['name']?.toString(),
      universityName: json['university_name']?.toString() ?? json['university']?.toString(),
      major: json['major']?.toString() ?? json['specialization']?.toString(),
      academicLevel: json['academic_level']?.toString() ?? json['level']?.toString() ?? json['study_level']?.toString(),
      phoneNumber: json['phone_number']?.toString() ?? json['phone']?.toString() ?? json['mobile']?.toString(),
      address: json['address']?.toString() ?? json['location']?.toString(),
      nationality: json['nationality']?.toString() ?? json['country']?.toString(),
      personalIdImage: json['personal_id_image']?.toString(),
      fatherIdImage: json['father_id_image']?.toString(),
      universityCardImage: json['university_card_image']?.toString(),
      proofOfEnrollment: json['proof_of_enrollment']?.toString(),
      profileImage: json['image']?.toString() ?? json['profile_image']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'full_name': fullName,
      'university_name': universityName,
      'major': major,
      'academic_level': academicLevel,
      'phone_number': phoneNumber,
      'address': address,
      'nationality': nationality,
      'personal_id_image': personalIdImage,
      'father_id_image': fatherIdImage,
      'university_card_image': universityCardImage,
      'proof_of_enrollment': proofOfEnrollment,
      'image': profileImage,
    };
  }
}

class HousingOwnerModel {
  final String? commercialRegister;
  final bool isApproved;
  final String? profileImage;

  HousingOwnerModel({this.commercialRegister, required this.isApproved, this.profileImage});

  factory HousingOwnerModel.fromJson(Map<String, dynamic> json) {
    return HousingOwnerModel(
      commercialRegister: json['commercial_register'],
      isApproved: json['is_approved'] == 1 || json['is_approved'] == true,
      profileImage: json['profile_image']?.toString() ?? json['image']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'commercial_register': commercialRegister,
      'is_approved': isApproved,
    };
  }
}
