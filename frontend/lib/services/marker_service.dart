import 'package:google_maps_flutter/google_maps_flutter.dart';

class MarkerService {
  /// Crea un marcador para una combi en el mapa
  static Marker createMarker(String id, LatLng position) {
    return Marker(
      markerId: MarkerId(id),
      position: position,
      infoWindow: InfoWindow(title: 'Combi $id'),
      icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
    );
  }

  /// Crea el marcador para la combi del usuario actual
  static Marker createMyMarker(LatLng position) {
    return Marker(
      markerId: const MarkerId('my_combi'),
      position: position,
      infoWindow: const InfoWindow(title: 'Tu Combi'),
      icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRose),
    );
  }

  /// Crea un marcador para un cluster de usuarios
  static Marker createClusterMarker(String clusterId, LatLng position, int userCount) {
    return Marker(
      markerId: MarkerId(clusterId),
      position: position,
      infoWindow: InfoWindow(title: "Usuarios compartiendo: $userCount"),
      icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
    );
  }
}
