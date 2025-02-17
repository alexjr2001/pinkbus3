import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'map_screen.dart';
import '../widgets/custom_scaffold.dart';
import 'route_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final DatabaseReference database = FirebaseDatabase.instance.ref();
  List<Map<String, String>> combis = []; // List to store combi data

  @override
  void initState() {
    super.initState();
    _fetchCombis();
  }

  // 🔥 Fetches Combis from Firebase
  Future<void> _fetchCombis() async {
    DatabaseEvent event = await database.child("combisAvailable").once();
    var data = event.snapshot.value;

    if (data != null && data is Map) {
      List<Map<String, String>> loadedCombis = [];

      data.forEach((key, value) {
        if (value is Map) {
          loadedCombis.add({
            "id": key,
            "name": value["name"] ?? "Sin Nombre",
            "image": value["image"] ?? "assets/default_combi.jpg", // Default image if missing
          });
        }
      });

      setState(() {
        combis = loadedCombis;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return CustomScaffold(
      title: 'PinkBus - Inicio',
      body: Padding(
        padding: const EdgeInsets.all(10.0),
        child: Column(
          children: [
            Expanded(
              child: combis.isEmpty
                  ? const Center(child: CircularProgressIndicator()) // 🔄 Loader mientras carga
                  : GridView.builder(
                      itemCount: combis.length,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 1, // 1 columna por fila
                        childAspectRatio: 3, // Ajuste de proporción
                        mainAxisSpacing: 10,
                      ),
                      itemBuilder: (context, index) {
                        return _buildCard(
                          context,
                          combis[index]["name"]!,
                          combis[index]["image"]!,
                          combis[index]["id"]!,
                          () {
                            // ✅ Navegar a MapScreen (ubicación en tiempo real)
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => MapScreen(bus: combis[index]["id"]!),
                              ),
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // 🔥 Crea cada tarjeta de combi con botón "RUTA"
  Widget _buildCard(BuildContext context, String title, String imagePath, String busId, VoidCallback onTap) {
    return Stack(
      children: [
        // 🔥 Card completa sigue siendo un botón
        GestureDetector(
          onTap: onTap, // 🚀 Abre el mapa normal (MapScreen)
          child: Container(
            width: double.infinity,
            height: 150,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              image: DecorationImage(
                image: AssetImage(imagePath),
                fit: BoxFit.cover,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.3),
                  blurRadius: 5,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                color: Colors.black.withOpacity(0.5),
              ),
              child: Center(
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    shadows: [
                      Shadow(
                        color: Colors.black,
                        blurRadius: 5,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),

        // 🔥 Botón "RUTA" en la esquina superior derecha
        Positioned(
          top: 8,
          right: 8,
          child: ElevatedButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => RouteScreen(busId: busId),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green, // ✅ Botón verde
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            ),
            child: const Text(
              "RUTA",
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }
}