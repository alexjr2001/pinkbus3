import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'dart:math';


class CustomCluster {
  final int id; // Identificador único del cluster
  LatLng center; // Centro promedio del cluster
  List<String> userIds; // Lista de IDs de usuarios en el cluster
  int userCount; // Número de usuarios en el cluster
  Map<String, LatLng> _userPositions = {};
  
  CustomCluster({
    required this.id,
    required this.center,
    List<String>? userIds,
  })  : userIds = userIds ?? [],
        userCount = userIds?.length ?? 0;

  /// Agrega un usuario al cluster y actualiza el centro
  void addUser(String userId, LatLng position) {
    userIds.add(userId);
    userCount++;
    _updateCenter(position, add: true);
  }

  /// Elimina un usuario del cluster y actualiza el centro
  void removeUser(String userId, LatLng position) {
    if (!userIds.contains(userId)) return;

    userIds.remove(userId);
    userCount--;

    if (userCount > 0) {
      _updateCenter(position, add: false);
    } else {
      // Si no quedan usuarios, el centro no tiene sentido
      center = LatLng(0, 0);
    }
  }

  /// Actualiza el centro del cluster al agregar o eliminar usuarios
  void _updateCenter(LatLng position, {required bool add}) {
    double lat = center.latitude;
    double lng = center.longitude;

    if (add) {
      // Al agregar un usuario
      lat = (lat * (userCount - 1) + position.latitude) / userCount;
      lng = (lng * (userCount - 1) + position.longitude) / userCount;
    } else {
      // Al eliminar un usuario
      lat = (lat * (userCount + 1) - position.latitude) / userCount;
      lng = (lng * (userCount + 1) - position.longitude) / userCount;
    }

    center = LatLng(lat, lng);
  }

  /// Verifica si una posición está dentro del radio del cluster
  bool isWithinRadius(LatLng position, double radiusInMeters) {
    double distance = _calculateDistance(center, position);
    return distance <= radiusInMeters;
  }

  /// Calcula la distancia entre dos posiciones en metros
  double _calculateDistance(LatLng pos1, LatLng pos2) {
    const int earthRadius = 6371000; // Radio de la Tierra en metros
    double dLat = _degreesToRadians(pos2.latitude - pos1.latitude);
    double dLng = _degreesToRadians(pos2.longitude - pos1.longitude);

    double a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_degreesToRadians(pos1.latitude)) *
            cos(_degreesToRadians(pos2.latitude)) *
            sin(dLng / 2) *
            sin(dLng / 2);

    double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadius * c;
  }

  void updateUserPosition(String userId, LatLng newPosition) {
    if (!userIds.contains(userId)) return;

    // Reemplazar la posición anterior con la nueva
    _userPositions[userId] = newPosition;

    // 🔥 Recalcular el centro del cluster con la nueva media de posiciones
    double sumLat = 0;
    double sumLng = 0;

    for (var position in _userPositions.values) {
      sumLat += position.latitude;
      sumLng += position.longitude;
    }

    center = LatLng(sumLat / _userPositions.length, sumLng / _userPositions.length);
  }


  /// Convierte grados a radianes
  double _degreesToRadians(double degrees) {
    return degrees * pi / 180;
  }
}