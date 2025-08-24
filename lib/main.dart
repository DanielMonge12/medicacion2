// lib/main.dart

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ... tus otras importaciones
// Importa MainScreen desde su nueva ubicación en la carpeta 'screens'
// Reemplaza 'medicacion' con el nombre real de tu paquete si es diferente
// (puedes ver el nombre del paquete en tu archivo pubspec.yaml, línea "name:")
import 'package:medicacion2/screens/main_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Medication App',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.red),
        useMaterial3: true,
      ),
      debugShowCheckedModeBanner: false, // Opcional: para quitar el banner de debug
      home: const MainScreen(), // MainScreen ahora se carga desde el archivo importado
    );
  }
}
