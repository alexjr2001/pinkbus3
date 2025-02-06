import 'package:flutter/material.dart';
import 'map_screen.dart';
import '../widgets/custom_scaffold.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomScaffold(
      title: 'PinkBus - Inicio',
      body: Padding(
        padding: const EdgeInsets.all(10.0),
        child: Column(
          children: [
            Expanded(
              child: GridView.count(
                crossAxisCount: 1, // 1 columna para ocupar el ancho completo
                childAspectRatio: 3, // Relación para mostrar 3 tarjetas por pantalla
                mainAxisSpacing: 10,
                children: [
                  _buildCard(
                    context,
                    "SACHACA - TIABAYA ROSA",
                    "assets/combiSachaca.jpg",
                    () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const MapScreen(bus: "SachacaTiabaya"),
                        ),
                      );
                    },
                  ),
                  _buildCard(
                    context,
                    "Corazoncito Sachaca",
                    "assets/combiSachaca.jpg",
                    () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const MapScreen(bus: "CorazoncitoSachaca"),
                        ),
                      );
                    },
                  ),
                  _buildCard(
                    context,
                    "COTUM",
                    "assets/combiSachaca.jpg",
                    () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const MapScreen(bus: "COTUM"),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard(BuildContext context, String title, String imagePath, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 150, // Ajuste de altura para que se vean bien las imágenes
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          image: DecorationImage(
            image: AssetImage(imagePath),
            fit: BoxFit.cover, // Ajusta la imagen al tamaño del contenedor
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
            color: Colors.black.withOpacity(0.5), // Oscurece la imagen para que el texto resalte
          ),
          child: Center(
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white, // Color blanco para contrastar con la imagen de fondo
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
    );
  }
}
