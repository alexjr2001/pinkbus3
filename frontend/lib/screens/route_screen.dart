import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter/services.dart' show rootBundle;

class RouteScreen extends StatefulWidget {
  final String busId;

  const RouteScreen({super.key, required this.busId});

  @override
  _RouteScreenState createState() => _RouteScreenState();
}

class _RouteScreenState extends State<RouteScreen> {
  List<LatLng> routeIda = [];
  List<LatLng> routeVuelta = [];
  late GoogleMapController _mapController;
  String _mapStyle = '';
  String _selectedRoute = "TODO";
  Set<Marker> _markers={};


  @override
  void initState() {
    super.initState();
    _loadRoute();
    _loadMapStyle();
  }

  Future<void> _loadMapStyle() async {
    String style = await rootBundle.loadString('assets/map_style.json');
    setState(() {
      _mapStyle = style;
    });
  }

  Future<void> _loadRoute() async {
    String geoJsonString = await rootBundle.loadString('assets/routes/${widget.busId}.geojson');
    Map<String, dynamic> geoJsonData = json.decode(geoJsonString);
    List<dynamic> coordinates = geoJsonData["features"][0]["geometry"]["coordinates"];

    List<LatLng> fullRoute = coordinates.map((coord) => LatLng(coord[1], coord[0])).toList();

    setState(() {
      int mitad = (fullRoute.length / 2).floor();
      routeIda = fullRoute.sublist(0, mitad);
      routeVuelta = fullRoute.sublist(mitad);

      _updateMarkers();
    });

    if (fullRoute.isNotEmpty) {
      _moveCameraToRoute(fullRoute);
    }
  }
  void _updateMarkers(){
    _markers.clear();
    String markerType="";
    if(_selectedRoute=="VUELTA"){
      markerType="FIN DE RECORRIDO";
    }
    else if (_selectedRoute == "TODO" || _selectedRoute=="IDA"){
      markerType="COMIENZO DE RECORRIDO";
    }
    if(routeIda.isNotEmpty) {
      _markers.add(
        Marker(
          markerId: MarkerId("start_marker"),
          position: routeIda.first,
          infoWindow: InfoWindow(title: markerType),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
        ),
      );
    }
  }
  void _moveCameraToRoute(List<LatLng> points) {
    LatLngBounds bounds = _calculateBounds(points);
    _mapController.animateCamera(CameraUpdate.newLatLngBounds(bounds, 50));
  }

  LatLngBounds _calculateBounds(List<LatLng> points) {
    double minLat = points.first.latitude;
    double maxLat = points.first.latitude;
    double minLng = points.first.longitude;
    double maxLng = points.first.longitude;

    for (var point in points) {
      if (point.latitude < minLat) minLat = point.latitude;
      if (point.latitude > maxLat) maxLat = point.latitude;
      if (point.longitude < minLng) minLng = point.longitude;
      if (point.longitude > maxLng) maxLng = point.longitude;
    }

    return LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );
  }

  void _changeRoute(String type) {
    setState(() {
      _selectedRoute = type;
      _updateMarkers();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Ruta - ${widget.busId}')),
      body: Stack(
        children: [
          GoogleMap(
            style: _mapStyle,
            initialCameraPosition: CameraPosition(
              target: routeIda.isNotEmpty ? routeIda[0] : LatLng(-16.42579, -71.57506),
              zoom: 14.0,
            ),
            myLocationEnabled: true,
            myLocationButtonEnabled: true,
            onMapCreated: (GoogleMapController controller) {
              _mapController = controller;
              if (_markers.isNotEmpty) {
                Future.delayed(Duration(milliseconds: 500), () {
                  _mapController.showMarkerInfoWindow(MarkerId("start_marker"));
                });
              }
              if (routeIda.isNotEmpty) {
                _moveCameraToRoute([...routeIda, ...routeVuelta]);
              }
            },
            markers: _markers,
            polylines: {
              if (_selectedRoute == "TODO" && routeIda.isNotEmpty && routeVuelta.isNotEmpty)
                Polyline(
                  polylineId: PolylineId("route_todo"),
                  color: Colors.black,
                  width: 5,
                  points: [...routeIda, ...routeVuelta],
                ),
              if (_selectedRoute == "IDA" && routeIda.isNotEmpty)
                Polyline(
                  polylineId: PolylineId("route_ida"),
                  color: Colors.blue,
                  width: 5,
                  points: routeIda,
                ),
              if (_selectedRoute == "VUELTA" && routeVuelta.isNotEmpty)
                Polyline(
                  polylineId: PolylineId("route_vuelta"),
                  color: Colors.red,
                  width: 5,
                  points: routeVuelta,
                ),
            },
          ),
          Positioned(
            top: 20,
            left: 20,
            child: Container(
              padding: EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 5)],
              ),
              child: Column(
                children: [
                  for (var route in ["TODO", "IDA", "VUELTA"])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: ElevatedButton(
                        onPressed: () => _changeRoute(route),
                        style: ElevatedButton.styleFrom(
                          minimumSize: Size(100, 40),
                          backgroundColor: _selectedRoute == route ?
                            (route == "TODO" ? Colors.black : route == "IDA" ? Colors.blue : Colors.red) : Colors.white,
                          foregroundColor: _selectedRoute == route ? Colors.white : Colors.black,
                        ),
                        child: Text(route),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
