import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../widgets/custom_scaffold.dart';
import '../services/cluster_manager.dart';
//import 'package:flutter_foreground_task/flutter_foreground_task.dart';

class MapScreen extends StatefulWidget {
  final String bus;
  const MapScreen({super.key,required this.bus });

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  late GoogleMapController _mapController;
  final ValueNotifier<LatLng> _currentLocation =
      ValueNotifier(const LatLng(-12.0464, -77.0428)); // Ubicación inicial
  final ValueNotifier<bool> _isCombiActive = ValueNotifier(false);
  
  final CustomClusterManager _clusterManager = CustomClusterManager();
  int _nroCluster = 0;

  final List<Marker> _combiMarkers = [];
  final DatabaseReference database = FirebaseDatabase.instance.ref();
  StreamSubscription<Position>? _positionStream;
  StreamSubscription<DatabaseEvent>? _databaseSubscription;

  Marker? _myCombiMarker;
  String? userId;
  late String bus;

  @override
  void initState() {
    super.initState();
    bus=widget.bus;
    _getUserId();
    _loadClustersFromFirebase();
  }

  Future<void> _loadClustersFromFirebase() async {
    print("🔄 Cargando clusters existentes desde Firebase...");
    DatabaseEvent event = await database.child(bus).once();
    var data = event.snapshot.value;

    if (data != null && data is Map) {
      _clusterManager.clearClusters(); // 🔥 Limpiamos los clusters antes de cargar
      for (var key in data.keys) {
        int clusterId = data[key]['cluster'] ?? 0;
        bool isActive = data[key]['isCombiActive'] ?? false;
        double latitude = (data[key]['latitude'] as num).toDouble();
        double longitude = (data[key]['longitude'] as num).toDouble();

        if (isActive && clusterId > 0) {
          LatLng position = LatLng(latitude, longitude);

          // 🔥 Asegurar que el cluster existe en memoria
          if (!_clusterManager.clusterExists(clusterId)) {
            _clusterManager.createCluster(clusterId, position);
          }

          // 🔥 Añadir el usuario a su cluster
          _clusterManager.addUserToCluster(clusterId, key, position);
        }
      }
      print(_clusterManager.getClusterMarkers());
    }
    print(_clusterManager.getClusterMarkers());
    _updateMapMarkers();
  }

  Future<void> _getUserId() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      userId = user.uid;
      _determinePosition();
      _listenToLocationUpdates();
    } else {
      Navigator.pop(context);
    }
  }

  /*void _startForegroundTask() async {
    await FlutterForegroundTask.startService(
      notificationTitle: 'PinkBus activo',
      notificationText: 'Compartiendo ubicación en tiempo real',
      callback: _updateLocationInBackground,
    );
  
  void _updateLocationInBackground() async {
    Position position = await Geolocator.getCurrentPosition();
    _updateLocation(LatLng(position.latitude, position.longitude));
  }*/
  void _updateMapMarkers() {
    print(_clusterManager.getClusterMarkers());
    setState(() {
      _combiMarkers.clear();
      _combiMarkers.addAll(_clusterManager.getClusterMarkers());
    });
  }


  void _listenToLocationUpdates() {
    _databaseSubscription = database.child(bus).onValue.listen((event) {
      print("ListenToLocationUpdates");
      var data = event.snapshot.value;
      if (data != null && data is Map) {
        bool markersUpdated = false;
        for (var key in data.keys) {
          int storedCluster= data[key]['cluster'];
          bool isActive = data[key]['isCombiActive'];
          LatLng position = LatLng(data[key]['latitude'], data[key]['longitude']);

          if (isActive) {
            _nroCluster=storedCluster;
            
            // Si el usuario no tiene cluster asignado en memoria, lo asignamos
            if (_nroCluster == 0) {
              _nroCluster = _clusterManager.assignCluster(key, position);
            } else {
              // 🔥 Solo actualizar la posición dentro del cluster en vez de cambiarlo
              _clusterManager.updateClusterPosition(key, position);
            }
            // 🔥 Solo actualizar Firebase si el cluster realmente cambió
            if (_nroCluster != storedCluster) {
              print("ACTUALIZA BASE DE DATOS");
              database.child('${widget.bus}/$key').update({'cluster': _nroCluster});
              markersUpdated = true;
            }
          }  
          else if (storedCluster > 0) {
            _clusterManager.removeFromCluster(key, storedCluster);
            database.child('${widget.bus}/$key').update({'cluster': 0});
            markersUpdated=true;
          }
        }
        if(markersUpdated) _updateMapMarkers();
      }
      //setState(() {});
    });
  }

  Future<void> _determinePosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return Future.error('Los servicios de ubicación están deshabilitados.');
    }
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return Future.error('Permiso de ubicación denegado');
      }
    }
    Position position = await Geolocator.getCurrentPosition();
    _currentLocation.value = LatLng(position.latitude, position.longitude);
    _mapController.animateCamera(
      CameraUpdate.newLatLng(_currentLocation.value),
    );
    if (_isCombiActive.value) {
      _updateLocation(_currentLocation.value);
    }
  }

  bool simular=false;
  Future<void> _updateLocation(LatLng currentLocation) async {
    if (userId == null) return;
    await database.child('$bus/$userId').set({
      'latitude': currentLocation.latitude,
      'longitude': currentLocation.longitude,
      'isCombiActive': _isCombiActive.value,
      'cluster': _nroCluster,
    });
    if(simular) _simulateUsers();
    if (_isCombiActive.value) {
      _myCombiMarker = Marker(
        markerId: const MarkerId('my_combi'),
        position: currentLocation,
        infoWindow: const InfoWindow(title: 'Tu Combi'),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRose),
      );
    } else {
      _myCombiMarker = null;
    }
    setState(() {});
  }


  Future<void> _signOutAndDisableLocation() async {
    if (userId != null) {
      await database.child('$bus/$userId').update({'isCombiActive': false});
    }
    await FirebaseAuth.instance.signOut();
  }

  void _toggleCombiStatus() async {
    _isCombiActive.value = !_isCombiActive.value;
    if (_isCombiActive.value) {
      //_startForegroundTask();
      _startLocationUpdates();
    } else {
      //FlutterForegroundTask.stopService(); // 🔹 Detiene el rastreo
      //_myCombiMarker = null; // 🔹 Elimina el marcador del usuario
      //setState(() {});
      _stopLocationUpdates();
    }
  }

  void _startLocationUpdates() {
    _positionStream = Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 5,
      ),
    ).listen((Position position) {
      _currentLocation.value = LatLng(position.latitude, position.longitude);
      _updateLocation(_currentLocation.value);
      _mapController.animateCamera(CameraUpdate.newLatLng(_currentLocation.value));
    });
  }

  void _stopLocationUpdates() async {
    _myCombiMarker = null;
    await _updateLocation(LatLng(0,0));
    _positionStream?.cancel();
  }
  void _simulateUsers() {
    if (userId == null) return; // 🔥 Asegurarnos de que el usuario esté autenticado

    final database = FirebaseDatabase.instance.ref();
    final Random random = Random();
    final List<String> userIds = ["user_1", "user_2", "user_3", "user_4", "user_5"];

    // 🔥 Obtener la posición del usuario actual
    LatLng userPosition = _currentLocation.value;

    for (var userId in userIds) {
      // 🔥 Generar una variación dentro de un radio de 7 metros (~0.000063 grados)
      double offsetLat = (random.nextDouble() - 0.5) * 0.000126; // 🔥 ±7 metros en latitud
      double offsetLng = (random.nextDouble() - 0.5) * 0.000126; // 🔥 ±7 metros en longitud

      double newLat = userPosition.latitude + offsetLat;
      double newLng = userPosition.longitude + offsetLng;

      bool isActive = true; // 🔥 Hacemos que los usuarios simulados siempre estén activos

      database.child("$bus/$userId").update({
        "latitude": newLat,
        "longitude": newLng,
        "isCombiActive": isActive,
      });

      print("📍 Usuario $userId movido cerca del usuario actual a: ($newLat, $newLng)");
    }
  }


    

  @override
  void dispose() {
    _positionStream?.cancel();
    _databaseSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    bus=widget.bus;
    return CustomScaffold(
      title: 'PinkBus - Mapa',
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: _currentLocation.value,
              zoom: 14.0,
            ),
            myLocationEnabled: true,
            myLocationButtonEnabled: true,
            markers: Set<Marker>.of(_combiMarkers)
              ..addAll(_myCombiMarker != null ? {_myCombiMarker!} : {}),
            onMapCreated: (GoogleMapController controller) {
              _mapController = controller;
            },
          ),
        ],
      ),
      floatingActionButton:  Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton.extended(
            onPressed: _toggleCombiStatus,
            label: ValueListenableBuilder<bool>(
              valueListenable: _isCombiActive,
              builder: (context, isActive, child) {
                return Text(
                  isActive ? 'DESACTIVAR UBICACIÓN' : 'ACTIVAR UBICACIÓN',
                  style: TextStyle(fontWeight: FontWeight.bold),
                );
              },
            ),
            icon: ValueListenableBuilder<bool>(
              valueListenable: _isCombiActive,
              builder: (context, isActive, child) {
                return Icon(
                  isActive ? Icons.directions_bus : Icons.person,
                  color: Colors.white,
                );
              },
            ),
            backgroundColor: Colors.pinkAccent,
          ),

          SizedBox(height: 10), // 🔥 Espaciado entre botones

          FloatingActionButton(
            onPressed:  () {
              setState(() {
                simular = !simular; // 🔥 Cambia el estado correctamente
              });
            }, // 🔥 Llama a la función de simulación
            child: Icon(Icons.play_arrow),
            backgroundColor: Colors.blue, // 🔥 Color para distinguirlo
            tooltip: "Simular usuarios",
          ),
        ],
      ),
      onSignOut: _signOutAndDisableLocation,
    );
  }
}