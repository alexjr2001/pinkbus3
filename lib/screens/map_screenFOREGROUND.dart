import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../widgets/custom_scaffold.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import '../services/foreground_service.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  late GoogleMapController _mapController;
  final ValueNotifier<LatLng> _currentLocation =
      ValueNotifier(const LatLng(-12.0464, -77.0428)); // Ubicación inicial
  final ValueNotifier<bool> _isCombiActive = ValueNotifier(false);
  final List<Marker> _combiMarkers = [];
  final DatabaseReference database = FirebaseDatabase.instance.ref();
  StreamSubscription<Position>? _positionStream;
  Marker? _myCombiMarker;
  String? userId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startForegroundTask();
    });
    _getUserId();
    FlutterForegroundTask.addTaskDataCallback(_onReceiveTaskData);
  }

  Future<void> _getUserId() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      userId = user.uid;
      print("✅ Usuario autenticado: $userId");
      await _requestLocationPermissions();
      _listenToLocationUpdates();
      _determinePosition();
    } else {
      print("⚠️ Usuario no autenticado.");
      Navigator.pop(context);
    }
  }

  Future<void> _requestLocationPermissions() async {
    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      print("⛔ Permiso de ubicación DENEGADO. Solicitando...");
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        print("❌ Permiso de ubicación DENEGADO nuevamente.");
        return Future.error('Permiso de ubicación denegado');
      }
    }

    if (permission == LocationPermission.whileInUse) {
      permission = await Geolocator.requestPermission(); // ✅ Intenta obtener "always"
      if (permission != LocationPermission.always) {
        print("⚠️ Permiso en segundo plano no concedido. La ubicación se detendrá en background.");
      }
    }

    if (permission == LocationPermission.deniedForever) {
      print("❌ Permiso de ubicación DENEGADO permanentemente. Redirigiendo a configuración...");
      Geolocator.openAppSettings();
    }

    print("✅ Permiso de ubicación concedido correctamente.");
  }


  Future<void> _determinePosition() async {
    bool isLocationServiceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!isLocationServiceEnabled) {
      print("❌ Los servicios de ubicación están deshabilitados.");
      return Future.error('Los servicios de ubicación están deshabilitados.');
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      print("⛔ Permiso de ubicación DENEGADO. Solicitando...");
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        print("❌ Permiso de ubicación DENEGADO nuevamente.");
        return Future.error('Permiso de ubicación denegado');
      }
    }

    Position position = await Geolocator.getCurrentPosition();
    _currentLocation.value = LatLng(position.latitude, position.longitude);

    print("📍 Posición inicial obtenida: $_currentLocation");

    _mapController.animateCamera(
      CameraUpdate.newLatLng(_currentLocation.value),
    );

    if (_isCombiActive.value) {
      _updateLocation(_currentLocation.value);
    }
  }

  void _startForegroundTask() async {
    if (await FlutterForegroundTask.isRunningService) {
      print("⚠️ El servicio ya está en ejecución.");
      return;
    }

    print("🚀 Iniciando servicio en segundo plano...");

    await FlutterForegroundTask.startService(
      notificationTitle: 'PinkBus activo',
      notificationText: 'Compartiendo ubicación en tiempo real',
      callback: startCallback,
    );

    print("✅ Servicio en segundo plano iniciado.");
  }

  void _onReceiveTaskData(Object data) {
    print("📡 Datos recibidos desde Foreground Service: $data");

    if (data is Map<String, dynamic>) {
      final double latitude = data["latitude"];
      final double longitude = data["longitude"];

      LatLng newLocation = LatLng(latitude, longitude);
      print("✅ Ubicación recibida en la UI: $newLocation");

      _currentLocation.value = newLocation;

      _myCombiMarker = Marker(
        markerId: const MarkerId('my_combi'),
        position: newLocation,
        infoWindow: const InfoWindow(title: 'Tu Combi'),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRose),
      );

      setState(() {
        print("🔄 UI actualizada con nueva ubicación.");
      });

      _updateLocation(newLocation);
    }
  }

  void _listenToLocationUpdates() {
    print("📡 Escuchando cambios en Firebase...");

    database.child('locations').onValue.listen((event) {
      var data = event.snapshot.value;
      if (data != null && data is Map) {
        _combiMarkers.clear();

        for (var key in data.keys) {
          if (data[key]['isCombiActive'] == true) {
            double latitude = data[key]['latitude'];
            double longitude = data[key]['longitude'];

            print("🚌 Nueva combi detectada en Firebase: ID=$key, Ubicación=($latitude, $longitude)");

            _combiMarkers.add(
              Marker(
                markerId: MarkerId(key),
                position: LatLng(latitude, longitude),
                infoWindow: InfoWindow(title: "Combi: $key"),
              ),
            );
          }
        }
        setState(() {
          print("🔄 UI actualizada con nuevas ubicaciones de combis.");
        });
      }
    });
  }

  Future<void> _updateLocation(LatLng currentLocation) async {
    if (userId == null) {
      print("⚠️ No se pudo actualizar Firebase: userId es nulo.");
      return;
    }

    print("⬆️ Actualizando Firebase con ubicación: $currentLocation");

    await database.child('locations/$userId').set({
      'latitude': currentLocation.latitude,
      'longitude': currentLocation.longitude,
      'isCombiActive': _isCombiActive.value,
    });

    print("✅ Firebase actualizado correctamente.");
  }

  void _toggleCombiStatus() async {
    _isCombiActive.value = !_isCombiActive.value;
    if (_isCombiActive.value) {
      _startLocationUpdates();
    } else {
      _stopLocationUpdates();
    }
    await _updateLocation(_currentLocation.value);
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

  void _stopLocationUpdates() {
    _myCombiMarker = null;
    _positionStream?.cancel();
  }

  @override
  void dispose() {
    _positionStream?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _toggleCombiStatus,
        label: Text(_isCombiActive.value ? 'DESACTIVAR UBICACIÓN' : 'ACTIVAR UBICACIÓN'),
        icon: Icon(_isCombiActive.value ? Icons.directions_bus : Icons.person, color: Colors.white),
        backgroundColor: Colors.pinkAccent,
      ),
    );
  }
}
