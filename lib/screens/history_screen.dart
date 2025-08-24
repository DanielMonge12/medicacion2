// lib/screens/history_screen.dart
import 'package:flutter/material.dart';


// --- DEFINICIÓN DE LA CLASE HISTORYENTRY ---
class HistoryEntry {
  final String medicationName;
  final TimeOfDay scheduledTime; // Hora a la que estaba programado
  final DateTime takenTime;     // Fecha y Hora exactas de cuándo se tomó

  HistoryEntry({
    required this.medicationName,
    required this.scheduledTime,
    required this.takenTime,
  });

  // Para convertir a JSON
  Map<String, dynamic> toJson() {
    return {
      'medicationName': medicationName,
      'scheduledHour': scheduledTime.hour,
      'scheduledMinute': scheduledTime.minute,
      'takenTime': takenTime.toIso8601String(), // Guardar DateTime como String ISO
    };
  }

  // Para crear desde JSON
  factory HistoryEntry.fromJson(Map<String, dynamic> jsonMap) {
    return HistoryEntry(
      medicationName: jsonMap['medicationName'] as String,
      scheduledTime: TimeOfDay(
        hour: jsonMap['scheduledHour'] as int,
        minute: jsonMap['scheduledMinute'] as int,
      ),
      takenTime: DateTime.parse(jsonMap['takenTime'] as String), // Convertir String ISO a DateTime
    );
  }

  // Opcional: Para facilitar la depuración y visualización
  @override
  String toString() {
    final String formattedScheduledTime =
        '${scheduledTime.hour.toString().padLeft(2, '0')}:${scheduledTime.minute.toString().padLeft(2, '0')}';
    // Para un formateo más avanzado de takenTime, podrías usar el paquete intl aquí.
    // Ejemplo: final String formattedTakenTime = DateFormat('yyyy-MM-dd HH:mm:ss').format(takenTime);
    return 'HistoryEntry{medication: $medicationName, scheduled: $formattedScheduledTime, taken: ${takenTime.toIso8601String()}}';
  }
}
// --- FIN DE LA CLASE HISTORYENTRY ---


// --- WIDGET HISTORYSCREEN ---
class HistoryScreen extends StatelessWidget {
  final List<HistoryEntry> historyEntries;

  const HistoryScreen({
    super.key,
    required this.historyEntries,
  });

  @override
  Widget build(BuildContext context) {
    // La lista _history en MainScreen ya se ordena por takenTime descendente (más reciente primero)
    // así que no necesitamos ordenarla aquí a menos que queramos un orden diferente.

    return Scaffold(
      appBar: AppBar(
        title: const Text('Historial de Tomas'),
        automaticallyImplyLeading: false, // Oculta el botón de retroceso si es una pestaña principal
      ),
      body: historyEntries.isEmpty
          ? const Center(
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: Text(
            'Aún no hay medicamentos registrados en el historial.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18, color: Colors.grey),
          ),
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.all(8.0),
        itemCount: historyEntries.length,
        itemBuilder: (context, index) {
          final entry = historyEntries[index];

          // Formateo simple de DateTime por ahora.
          // Para un mejor formateo, considera usar el paquete 'intl'.
          // Ejemplo con intl (después de añadir la dependencia y la importación):
          // final String formattedTakenTime = DateFormat('dd MMM, yyyy HH:mm').format(entry.takenTime);
          final String formattedTakenTime =
              "${entry.takenTime.day.toString().padLeft(2, '0')}/"
              "${entry.takenTime.month.toString().padLeft(2, '0')}/"
              "${entry.takenTime.year} "
              "${entry.takenTime.hour.toString().padLeft(2, '0')}:"
              "${entry.takenTime.minute.toString().padLeft(2, '0')}";

          final String formattedScheduledTime = entry.scheduledTime.format(context);

          return Card(
            elevation: 2.0,
            margin: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
            child: ListTile(
              leading: Icon(
                Icons.check_circle,
                color: Colors.green[700],
                size: 40,
              ),
              title: Text(
                entry.medicationName,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Programado para: $formattedScheduledTime', style: const TextStyle(fontSize: 15)),
                  Text('Tomado el: $formattedTakenTime', style: const TextStyle(fontSize: 15)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
// --- FIN DEL WIDGET HISTORYSCREEN ---
