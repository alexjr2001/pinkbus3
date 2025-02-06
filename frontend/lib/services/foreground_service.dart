import 'dart:async';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:geolocator/geolocator.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

@pragma('vm:entry-point')
void startCallback() {
  print("🚀 startCallback() llamado. Intentando iniciar el servicio...");
  FlutterForegroundTask.setTaskHandler(MyLocationTaskHandler());
}

class MyLocationTaskHandler extends TaskHandler {
  StreamSubscription<Position>? _locationStream;
  String? userId;

  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    userId = await _getUserId();
    if (userId == null) {
      print("🚨 No se pudo obtener el userId. No se actualizará Firebase.");
      return;
    }

    print("✅ Servicio en segundo plano iniciado correctamente para el usuario: $userId");

    _locationStream = Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 5,
      ),
    ).listen((Position position) {
      print("📍 Nueva ubicación obtenida en segundo plano: ${position.latitude}, ${position.longitude}");

      _updateLocationFirebase(position.latitude, position.longitude);

      FlutterForegroundTask.sendDataToMain({
        "latitude": position.latitude,
        "longitude": position.longitude,
      });

      FlutterForegroundTask.updateService(
        notificationText: "Ubicación: ${position.latitude}, ${position.longitude}",
      );
    });
  }

  @override
  void onRepeatEvent(DateTime timestamp) {
    print("⏳ Evento repetido en segundo plano: $timestamp");
  }

  @override
  Future<void> onDestroy(DateTime timestamp) async {
    _locationStream?.cancel();
    if (userId != null) {
      final database = FirebaseDatabase.instance.ref();
      await database.child('locations/$userId').update({'isCombiActive': false});
    }
  }

  Future<String?> _getUserId() async {
    final user = FirebaseAuth.instance.currentUser;
    return user?.uid;
  }

  Future<void> _updateLocationFirebase(double latitude, double longitude) async {
    if (userId == null) return;
    final database = FirebaseDatabase.instance.ref();
    await database.child('locations/$userId').set({
      'latitude': latitude,
      'longitude': longitude,
      'isCombiActive': true,
    });
  }
}
