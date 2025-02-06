import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../widgets/custom_scaffold.dart';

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

  @override
  void initState() {
    super.initState();
    //_loadBusIcon();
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

  void _listenToLocationUpdates() {
    database.child("combis/$bus/locations").onValue.listen((event) {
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
                icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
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

  bool simular = false;
  Future<void> _updateLocation(LatLng currentLocation) async {
    if (userId == null) return;
    await database.child('combis/$bus/locations/$userId').set({
      'latitude': currentLocation.latitude,
      'longitude': currentLocation.longitude,
      'isCombiActive': _isCombiActive.value,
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
      await database.child('combis/$bus/locations/$userId').update({'isCombiActive': false});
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


  /*Future<void> _loadBusIcon() async {
    _busIcon = await BitmapDescriptor.asset( // Ruta del asset
      ImageConfiguration(size: Size(48, 48)),
      'assets/images/bus_icon.png' // Configuración de imagen
    );
  }*/

  void _simulateUsers() {
    if (userId == null) return; // 🔥 Ensure user is authenticated

    final database = FirebaseDatabase.instance.ref();
    final Random random = Random();
    final List<double> distance=[7,1000,2000];
    

    // 🔥 Get the current user's position
    LatLng userPosition = _currentLocation.value;


    // Function to generate new positions with an offset
    LatLng generateOffset(LatLng base, double meters) {
      double degreeOffset = meters / 111320; // 🔥 Convert meters to degrees
      double randomAngle = random.nextDouble() * 2 * 3.141592653589793; // 🔥 Random angle

      double offsetLat = degreeOffset * cos(randomAngle);
      double offsetLng = degreeOffset * sin(randomAngle);

      return LatLng(base.latitude + offsetLat, base.longitude + offsetLng);
    }

    for (int userId=0;userId<12;userId++){
      LatLng newPosition = generateOffset(userPosition, 7); // ±7 meters
      database.child("combis/$bus/locations/user_$userId").update({
        "latitude": newPosition.latitude,
        "longitude": newPosition.longitude,
        "isCombiActive": true,
      });
    }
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
