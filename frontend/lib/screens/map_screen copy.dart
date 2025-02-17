import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../services/location_service.dart';
import '../services/firebase_service.dart';
import '../widgets/custom_scaffold.dart';

class MapScreen extends StatefulWidget {
  final String bus;
  const MapScreen({super.key, required this.bus});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  late LocationService _locationService;
  late String bus;
  bool simular = false;

  @override
  void initState() {
    super.initState();
    bus = widget.bus;
    _locationService = LocationService(bus);
    _locationService.initialize();
  }

  @override
  Widget build(BuildContext context) {
    return CustomScaffold(
      title: 'PinkBus - Mapa',
      body: ValueListenableBuilder<Set<Marker>>(
        valueListenable: _locationService.markers,
        builder: (context, markers, child) {
          return GoogleMap(
            initialCameraPosition: CameraPosition(
              target: _locationService.currentLocation.value,
              zoom: 14.0,
            ),
            myLocationEnabled: true,
            myLocationButtonEnabled: true,
            markers: markers,
            onMapCreated: _locationService.setMapController,
          );
        },
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton.extended(
            onPressed: _locationService.toggleCombiStatus,
            label: ValueListenableBuilder<bool>(
              valueListenable: _locationService.isCombiActive,
              builder: (context, isActive, child) {
                return Text(isActive ? 'DESACTIVAR UBICACIÓN' : 'ACTIVAR UBICACIÓN');
              },
            ),
            icon: ValueListenableBuilder<bool>(
              valueListenable: _locationService.isCombiActive,
              builder: (context, isActive, child) {
                return Icon(
                  isActive ? Icons.directions_bus : Icons.person,
                  color: Colors.white,
                );
              },
            ),
            backgroundColor: Colors.pinkAccent,
          ),
          SizedBox(height: 10),
          FloatingActionButton(
            onPressed: () {
              setState(() {
                simular = !simular;
              });
              _locationService.simulateUsers();
            },
            child: Icon(Icons.play_arrow),
            backgroundColor: Colors.blue,
            tooltip: "Simular usuarios",
          ),
        ],
      ),
      onSignOut: FirebaseService.signOut,
    );
  }
}
