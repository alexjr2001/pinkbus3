import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../widgets/custom_scaffold.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';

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
  final List<Marker> _combiMarkers = [];
  final DatabaseReference database = FirebaseDatabase.instance.ref();
  StreamSubscription<Position>? _positionStream;
  Marker? _myCombiMarker;
  String? userId;
  late String bus;
  BitmapDescriptor?  _busIcon;

  @override
  void initState() {
    super.initState();
    _loadBusIcon();
    bus=widget.bus;
    _getUserId();
  }

  Future<void> _getUserId() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      userId = user.uid;
      _listenToLocationUpdates();
      _determinePosition();
    } else {
      Navigator.pop(context);
    }
  }

  void _startForegroundTask() async {
    await FlutterForegroundTask.startService(
      notificationTitle: 'PinkBus activo',
      notificationText: 'Compartiendo ubicación en tiempo real',
      callback: _updateLocationInBackground,
    );
  }

  void _updateLocationInBackground() async {
    Position position = await Geolocator.getCurrentPosition();
    _updateLocation(LatLng(position.latitude, position.longitude));
  }

  void _listenToLocationUpdates() {
    database.child(bus).onValue.listen((event) {
      var data = event.snapshot.value;
      if (data != null && data is Map) {
        _combiMarkers.clear();
        for (var key in data.keys) {
          if (data[key]['isCombiActive'] == true && key != userId) {
            double latitude = data[key]['latitude'];
            double longitude = data[key]['longitude'];
            _combiMarkers.add(
              Marker(
                markerId: MarkerId(key),
                position: LatLng(latitude, longitude),
                infoWindow: InfoWindow(title: key),
                icon: _busIcon?? BitmapDescriptor.defaultMarker,
              ),
            );
          }
        }
        setState(() {});
      }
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

  Future<void> _updateLocation(LatLng currentLocation) async {
    if (userId == null) return;
    await database.child('$bus/$userId').set({
      'latitude': currentLocation.latitude,
      'longitude': currentLocation.longitude,
      'isCombiActive': _isCombiActive.value,
    });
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
      _myCombiMarker = null; // 🔹 Elimina el marcador del usuario
      //setState(() {});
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


  Future<void> _loadBusIcon() async {
    _busIcon = await BitmapDescriptor.asset( // Ruta del asset
      ImageConfiguration(size: Size(48, 48)),
      'assets/images/bus_icon.png' // Configuración de imagen
    );
  }



  @override
  void dispose() {
    _positionStream?.cancel();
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
      floatingActionButton: FloatingActionButton.extended(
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
      onSignOut: _signOutAndDisableLocation,
    );
  }
}
