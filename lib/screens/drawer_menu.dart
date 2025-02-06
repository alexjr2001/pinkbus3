import 'package:flutter/material.dart';

class DrawerMenu extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          const DrawerHeader(
            decoration: BoxDecoration(
              color: Colors.deepPurple,
            ),
            child: Text('Opciones'),
          ),
          ListTile(
            title: const Text('Configuración'),
            onTap: () {
              // Acción para abrir la configuración
            },
          ),
          ListTile(
            title: const Text('Acerca de'),
            onTap: () {
              // Acción para abrir la sección de "Acerca de"
            },
          ),
        ],
      ),
    );
  }
}
