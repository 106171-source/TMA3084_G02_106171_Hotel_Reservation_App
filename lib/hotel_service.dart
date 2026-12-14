import 'package:flutter/material.dart';

/// One hotel service, for example Laundry or Airport transfer.
class HotelService {
  const HotelService({
    this.id = '',
    required this.title,
    required this.description,
    required this.iconKey,
  });

  /// The Firestore document id. Empty until the service is saved.
  final String id;
  final String title;
  final String description;

  /// The name of the icon, see [kServiceIconOptions].
  final String iconKey;

  IconData get icon => iconForKey(iconKey);

  Map<String, dynamic> toMap() => {
    'title': title,
    'description': description,
    'icon': iconKey,
  };

  factory HotelService.fromMap(String id, Map<String, dynamic> data) {
    return HotelService(
      id: id,
      title: (data['title'] ?? '').toString(),
      description: (data['description'] ?? '').toString(),
      iconKey: (data['icon'] ?? '').toString(),
    );
  }

  HotelService copyWith({
    String? id,
    String? title,
    String? description,
    String? iconKey,
  }) {
    return HotelService(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      iconKey: iconKey ?? this.iconKey,
    );
  }
}

/// An icon the user can pick for a service.
class ServiceIconOption {
  const ServiceIconOption(this.key, this.label, this.icon);

  final String key;
  final String label;
  final IconData icon;
}

const List<ServiceIconOption> kServiceIconOptions = [
  ServiceIconOption('room_service', 'Room service', Icons.room_service),
  ServiceIconOption('laundry', 'Laundry', Icons.local_laundry_service),
  ServiceIconOption('spa', 'Spa', Icons.spa),
  ServiceIconOption('restaurant', 'Restaurant', Icons.restaurant),
  ServiceIconOption('airport', 'Airport transfer', Icons.airport_shuttle),
  ServiceIconOption('gym', 'Gym', Icons.fitness_center),
  ServiceIconOption('pool', 'Pool', Icons.pool),
  ServiceIconOption('wifi', 'Wi-Fi', Icons.wifi),
];

IconData iconForKey(String key) {
  for (final option in kServiceIconOptions) {
    if (option.key == key) return option.icon;
  }
  return Icons.miscellaneous_services;
}

/// The guest must say what they need, but a short note is enough.
String? validateServiceDescription(String? value) {
  final description = value?.trim() ?? '';
  if (description.isEmpty) return 'Please describe what you need';
  if (description.length < 3) return 'Please add a little more detail';
  return null;
}
