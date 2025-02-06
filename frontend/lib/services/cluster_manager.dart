import '../utils/cluster.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class CustomClusterManager {
  List<CustomCluster> _clusters = [];
  int _nextClusterId = 1;

  int getClusterIdForUser(String userId) {
    for (var cluster in _clusters) {
      if (cluster.userIds.contains(userId)) {
        return cluster.id; // 🔥 Retorna el cluster del usuario
      }
    }
    return 0; // Si no está en un cluster, retorna 0
  }


  /// Asigna un usuario a un cluster o crea uno nuevo si no hay cercanos
  int assignCluster(String userId, LatLng position) {
    // Verificar si el usuario ya está en un cluster y si sigue dentro del radio
    for (var cluster in _clusters) {
      if (cluster.userIds.contains(userId)) {
        if (cluster.isWithinRadius(position, 25.0)) {
          return cluster.id; // Ya está en el cluster correcto, no hacemos nada
        } else {
          removeFromCluster(userId, cluster.id); // Lo sacamos del cluster actual
        }
      }
    }

    // Buscar un cluster cercano
    for (var cluster in _clusters) {
      if (cluster.isWithinRadius(position, 10.0)) {
        cluster.addUser(userId, position);
        return cluster.id;
      }
    }

    // Si no hay clusters cercanos, crear uno nuevo
    int newClusterId = _nextClusterId++;
    CustomCluster newCluster = CustomCluster(id: newClusterId, center: position, userIds: [userId]);
    _clusters.add(newCluster);

    return newClusterId;
  }

  /// Elimina un usuario de su cluster y lo borra si queda vacío
  void removeFromCluster(String userId, int clusterId) {
    CustomCluster? cluster = _clusters.firstWhere(
      (c) => c.id == clusterId,
      orElse: () => CustomCluster(id: 0, center: LatLng(0, 0)),
    );

    if (cluster.id != 0) {
      cluster.removeUser(userId, cluster.center);

      if (cluster.userCount == 0) {
        _clusters.removeWhere((c) => c.id == clusterId); // 🔥 Eliminamos el cluster vacío
      }
    }
  }


  List<Marker> getClusterMarkers() {
    List<Marker> markers = [];

    for (var cluster in _clusters) {
      markers.add(
        Marker(
          markerId: MarkerId('cluster_${cluster.id}'),
          position: cluster.center,
          infoWindow: InfoWindow(
            title: 'Usuarios en el área',
            snippet: '${cluster.userCount} usuarios',
          ),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue), // 🔹 Azul para clusters
        ),
      );
    }

    return markers;
  }

  void updateClusterPosition(String userId, LatLng newPosition) {
    for (var cluster in _clusters) {
      if (cluster.userIds.contains(userId)) {
        cluster.updateUserPosition(userId, newPosition);
        return;
      }
    }
  }

  void clearClusters() {
    _clusters.clear();
    _nextClusterId = 1;
  }

  bool clusterExists(int clusterId) {
    return _clusters.any((cluster) => cluster.id == clusterId);
  }

  void createCluster(int clusterId, LatLng center) {
    _clusters.add(CustomCluster(id: clusterId, center: center, userIds: []));
  }

  CustomCluster? findClusterById(int clusterId) {
    return _clusters.firstWhere(
      (c) => c.id == clusterId,
      orElse: () => CustomCluster(id: -1, center: LatLng(0, 0), userIds: []), // 🔥 Devuelve un cluster "falso"
    );
  }


  void addUserToCluster(int clusterId, String userId, LatLng position) {
    CustomCluster? cluster = findClusterById(clusterId);
    if (cluster != null && cluster.id != -1) {
      cluster.addUser(userId, position);
    }
  }



}