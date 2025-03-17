//GEOLOCATION AND FIREBASE SYNC
import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:firebase_database/firebase_database.dart';
import 'firebase_service.dart';
import 'marker_service.dart';

class LocationService {
  final String bus;
  final ValueNotifier<LatLng> currentLocation = ValueNotifier(const LatLng(-12.0464, -77.0428));
  final ValueNotifier<bool> isCombiActive = ValueNotifier(false);
  final ValueNotifier<Set<Marker>> markers = ValueNotifier({});
  GoogleMapController? _mapController;
  final DatabaseReference database = FirebaseDatabase.instance.ref();
  StreamSubscription<Position>? _positionStream;
  String? userId;

  LocationService(this.bus);

  Future<void> initialize() async {
    userId = await FirebaseService.getUserId();
    if (userId != null) {
      //_listenToLocationUpdates();
      _listenToLocationUpdatesClusters();
      _determinePosition();
    }
  }

  void setMapController(GoogleMapController controller) {
    _mapController = controller;
  }

  void _listenToLocationUpdates() {
    database.child("combis/$bus/locations").onValue.listen((event) {
      var data = event.snapshot.value;
      if (data is Map) {
        Set<Marker> newMarkers = {};
        data.forEach((key, value) {
          if (value['isCombiActive'] == true && key != userId) {
            newMarkers.add(MarkerService.createMarker(
              key,
              LatLng(value['latitude'], value['longitude']),
            ));
          }
        });
        markers.value = newMarkers;
      }
    });
  }

  void _listenToLocationUpdatesClusters() {
    database.child("combis/$bus/clusters").onValue.listen((event) {
      var data = event.snapshot.value;
      if (data is List) {
        Set<Marker> newMarkers = {};
        for (var cluster in data) {
          if (cluster is Map && cluster["users"] is Map && !cluster["users"].containsKey(userId)) {
            newMarkers.add(MarkerService.createClusterMarker(
              cluster["id_cluster"],
              LatLng(cluster['lat'], cluster['lng']),
              cluster["users"].keys.length,
            ));
          }
        }
        markers.value = newMarkers;
      }
    });
  }

  Future<void> _determinePosition() async {
    Position position = await Geolocator.getCurrentPosition();
    currentLocation.value = LatLng(position.latitude, position.longitude);
    _mapController?.animateCamera(CameraUpdate.newLatLng(currentLocation.value));
    if (isCombiActive.value) _updateLocation(currentLocation.value);
  }

  Future<void> _updateLocation(LatLng location) async {
    if (userId == null) return;
    await database.child('combis/$bus/locations/$userId').set({
      'latitude': location.latitude,
      'longitude': location.longitude,
      'isCombiActive': isCombiActive.value,
      'lastUpdated': DateTime.now(),
    });
    markers.value = markers.value
      ..removeWhere((m) => m.markerId.value == 'my_combi')
      ..add(MarkerService.createMyMarker(location));
  }

  void toggleCombiStatus() {
    isCombiActive.value = !isCombiActive.value;
    if (isCombiActive.value) {
      _startLocationUpdates();
    } else {
      _stopLocationUpdates();
    }
    _updateLocation(currentLocation.value);
  }

  void _startLocationUpdates() {
    _positionStream = Geolocator.getPositionStream().listen((Position position) {
      currentLocation.value = LatLng(position.latitude, position.longitude);
      _updateLocation(currentLocation.value);
      _mapController?.animateCamera(CameraUpdate.newLatLng(currentLocation.value));
    });
  }

  void _stopLocationUpdates() {
    _positionStream?.cancel();
  }

  void simulateUsers() {
    if (userId == null) return;
    final Random random = Random();
    LatLng userPosition = currentLocation.value;

    LatLng generateOffset(LatLng base, double meters) {
      double degreeOffset = meters / 111320;
      double randomAngle = random.nextDouble() * 2 * pi;
      return LatLng(base.latitude + degreeOffset * cos(randomAngle), base.longitude + degreeOffset * sin(randomAngle));
    }

    for (int i = 0; i < 12; i++) {
      LatLng newPosition = generateOffset(userPosition, 7);
      database.child("combis/$bus/locations/user_$i").update({
        "latitude": newPosition.latitude,
        "longitude": newPosition.longitude,
        "isCombiActive": true,
        'lastUpdated': DateTime.now(),
      });
    }
  }
}
