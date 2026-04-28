import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../services/api_service.dart';

class HousingImageModel {
  final int id;
  final String url;

  HousingImageModel({required this.id, required this.url});

  factory HousingImageModel.fromJson(Map<String, dynamic> json) {
    return HousingImageModel(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? '') ?? 0,
      url: ApiService.getImageUrl((json['url'] ?? json['image_url'] ?? json['image_path'] ?? json['path'] ?? json['image']).toString()) ?? '',
    );
  }
}

class HousingModel {
  final int id;
  final String title;
  final String description;
  final double price;
  final String address;
  final String city;
  final String? status;
  final List<HousingImageModel>? images;
  final int? ownerId;
  final DateTime? createdAt;
  final int? capacity;
  final int? remainingCapacity;
  final List<String>? features;
  final double? latitude;
  final double? longitude;
  final List<HousingServiceModel>? services;
  final String? ownerName;
  final List<String>? conditions;

  List<String> get imageUrls => images?.map((i) => i.url).toList() ?? [];
  List<int> get imageIds => images?.map((i) => i.id).toList() ?? [];

  HousingModel({
    required this.id,
    required this.title,
    required this.description,
    required this.price,
    required this.address,
    required this.city,
    this.status,
    this.images,
    this.ownerId,
    this.createdAt,
    this.capacity,
    this.remainingCapacity,
    this.features,
    this.latitude,
    this.longitude,
    this.services,
    this.ownerName,
    this.conditions,
  });

  factory HousingModel.fromJson(Map<String, dynamic> json) {
    // Handle nested 'data' if present
    final Map<String, dynamic> data = json['data'] != null && json['data'] is Map<String, dynamic> 
        ? json['data'] 
        : json;

    return HousingModel(
      id: data['id'] is int
          ? data['id']
          : int.tryParse(data['id']?.toString() ?? '') ??
              int.tryParse(data['housing_id']?.toString() ?? '') ??
              0,
      title: data['name'] ?? data['title'] ?? '',
      description: data['description'] ?? '',
      price:
          double.tryParse(
            (data['base_price'] ?? data['price'] ?? 0).toString(),
          ) ??
          0.0,
      address: data['address'] ?? 
               data['detailed_address'] ?? 
               data['detailedAddress'] ?? 
               data['address_detail'] ??
               data['address_details'] ??
               data['location_detail'] ??
               data['location_details'] ??
               data['location'] ?? 
               data['location_address'] ??
               data['street'] ?? 
               data['street_name'] ??
               data['full_address'] ?? 
               '',
      city: data['city'] ?? data['cityName'] ?? data['region'] ?? '',
      status: (data['status'] ?? data['is_approved'] ?? data['verification_status'])?.toString(),
      images: () {
        dynamic rawImages = data['images'] ?? data['gallery'] ?? data['photos'];
        
        if (rawImages is String && rawImages.isNotEmpty) {
          try {
            rawImages = jsonDecode(rawImages);
          } catch (e) {
            debugPrint('Error decoding images string: $e');
          }
        }

        List<HousingImageModel> parsedImages = [];
        
        if (rawImages is List) {
          for (var img in rawImages) {
            if (img is Map) {
              final id = img['id'];
              final path = img['url'] ?? 
                           img['image_url'] ?? 
                           img['image_path'] ?? 
                           img['path'] ?? 
                           img['image'] ?? 
                           img['original_url'] ??
                           img['name'] ??
                           img['filename'];
              
              if (path != null) {
                final url = ApiService.getImageUrl(path.toString());
                if (url != null) {
                  parsedImages.add(HousingImageModel(
                    id: id is int ? id : int.tryParse(id?.toString() ?? '') ?? 0, 
                    url: url
                  ));
                }
              }
            } else if (img is String) {
              final url = ApiService.getImageUrl(img);
              if (url != null) {
                parsedImages.add(HousingImageModel(id: 0, url: url));
              }
            }
          }
        }

        // Single image fallback if list is empty
        if (parsedImages.isEmpty) {
          final singleImagePath = data['image'] ?? 
                                 data['image_url'] ?? 
                                 data['image_path'] ?? 
                                 data['main_image'] ??
                                 data['photo'] ??
                                 data['housing_image'] ??
                                 data['property_image'] ??
                                 data['img'] ??
                                 data['thumbnail'] ??
                                 data['picture'];
          if (singleImagePath != null) {
            final url = ApiService.getImageUrl(singleImagePath.toString());
            if (url != null) {
              parsedImages.add(HousingImageModel(id: 0, url: url));
            }
          }
        }

        return parsedImages.isNotEmpty ? parsedImages : null;
      }(),
      ownerId: data['owner_id'] ?? data['housing_owner_id'],
      createdAt: data['created_at'] != null
          ? DateTime.tryParse(data['created_at'].toString())
          : null,
      capacity: data['capacity'],
      remainingCapacity: data['remaining_capacity'],
      features: data['features'] != null
          ? List<String>.from(data['features'])
          : null,
      latitude: data['latitude'] != null
          ? double.tryParse(data['latitude'].toString())
          : null,
      longitude: data['longitude'] != null
          ? double.tryParse(data['longitude'].toString())
          : null,
      services: data['services'] != null
          ? (data['services'] as List)
                .map((s) => HousingServiceModel.fromJson(s))
                .toList()
          : null,
      ownerName: data['owner_name'] ??
                 data['owner']?['name'] ??
                 data['user']?['name'] ??
                 data['owner']?['user']?['name'] ??
                 data['housing_owner']?['user']?['name'] ??
                 data['owner_details']?['name'] ??
                 data['full_name'] ??
                 data['owner_full_name'] ??
                 data['landlord_name'],
      conditions: data['conditions'] != null
          ? (data['conditions'] is String 
              ? (data['conditions'] as String).split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList()
              : List<String>.from(data['conditions']))
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': title,
      'description': description,
      'base_price': price,
      'address': address,
      'city': city,
      'status': status,
      'images': images,
      'capacity': capacity,
      'remaining_capacity': remainingCapacity,
      'features': features,
      'latitude': latitude,
      'longitude': longitude,
      'services': services?.map((s) => s.toJson()).toList(),
      'conditions': conditions,
    };
  }

  bool get isAccepted {
    if (status == null) return false;
    final s = status!.toLowerCase();
    return s == 'accepted' ||
        s == 'approved' ||
        s == '1' ||
        s == 'active' ||
        s == 'true' ||
        s == 'verified';
  }
}

class HousingServiceModel {
  final int? id;
  final String name;
  final double extraPrice;
  final bool status;

  HousingServiceModel({
    this.id,
    required this.name,
    required this.extraPrice,
    this.status = true,
  });

  factory HousingServiceModel.fromJson(Map<String, dynamic> json) {
    return HousingServiceModel(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? ''),
      name: json['name'] ?? '',
      extraPrice: double.tryParse((json['extra_price'] ?? 0).toString()) ?? 0.0,
      status: json['status'] == 1 || json['status'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {'name': name, 'extra_price': extraPrice, 'status': status};
  }
}
