// lib/screens/main_screen.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

import 'medication_list_screen.dart';
import 'reminders_screen.dart';
import 'history_screen.dart'; // Asegúrate de que este archivo existe y tiene HistoryEntry y HistoryScreen

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  // Listas de datos y claves de persistencia
  List<String> _medications = [];
  static const String _medicationsKey = 'user_medications';

  List<Reminder> _reminders = [];
  static const String _remindersKey = 'user_reminders';

  List<HistoryEntry> _history = [];
  static const String _historyKey = 'user_history';

  List<Widget> _widgetOptions = [];

  @override
  void initState() {
    super.initState();
    _loadDataAndInitializeWidgets();
  }

  Future<void> _loadDataAndInitializeWidgets() async {
    await _loadMedications();
    await _loadReminders();
    await _loadHistory();

    // Inicializar widgetOptions después de que todos los datos estén cargados
    _updateWidgetOptions();

    if (mounted) {
      setState(() {});
    }
  }

  // Método para actualizar _widgetOptions y mantener _loadDataAndInitializeWidgets más limpio
  void _updateWidgetOptions() {
    _widgetOptions = <Widget>[
      MedicationListScreen(
        medications: _medications,
        onAddMedication: _addMedicationToList,
      ),
      RemindersScreen(
        availableMedications: _medications,
        reminders: _reminders,
        onAddReminder: _addReminderToList,
        onTakeReminder: _takeAndRegisterReminder,
      ),
      HistoryScreen(historyEntries: _history), // <--- USO REAL DE HISTORYSCREEN
    ];
  }

  // --- MÉTODOS PARA MEDICAMENTOS ---
  Future<void> _loadMedications() async {
    final prefs = await SharedPreferences.getInstance();
    final loadedMedications = prefs.getStringList(_medicationsKey);
    if (mounted) {
      setState(() {
        _medications = loadedMedications ?? [];
        _medications.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
      });
    }
  }

  Future<void> _saveMedications() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_medicationsKey, _medications);
  }

  void _addMedicationToList(String newMedicationName) {
    if (newMedicationName.isNotEmpty) {
      if (!_medications.any((med) => med.toLowerCase() == newMedicationName.toLowerCase())) {
        if (mounted) {
          setState(() {
            _medications.add(newMedicationName);
            _medications.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
            _updateWidgetOptions(); // Actualizar opciones si _medications afecta a RemindersScreen
          });
        }
        _saveMedications();
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("El medicamento '$newMedicationName' ya existe.")),
          );
        }
      }
    }
  }

  // --- MÉTODOS PARA RECORDATORIOS ---
  Future<void> _loadReminders() async {
    final prefs = await SharedPreferences.getInstance();
    final String? remindersJsonString = prefs.getString(_remindersKey);
    if (remindersJsonString != null && remindersJsonString.isNotEmpty) {
      try {
        final List<dynamic> decodedList = jsonDecode(remindersJsonString);
        if (mounted) {
          setState(() {
            _reminders = decodedList
                .map((jsonItem) => Reminder.fromJson(jsonItem as Map<String, dynamic>))
                .toList();
            _reminders.sort((a, b) {
              final aDateTime = DateTime(2000, 1, 1, a.time.hour, a.time.minute);
              final bDateTime = DateTime(2000, 1, 1, b.time.hour, b.time.minute);
              int timeComparison = aDateTime.compareTo(bDateTime);
              if (timeComparison != 0) return timeComparison;
              return a.medicationName.toLowerCase().compareTo(b.medicationName.toLowerCase());
            });
          });
        }
      } catch (e) {
        print("Error al decodificar recordatorios: $e");
      }
    } else {
      if (mounted) { setState(() { _reminders = []; });}
    }
  }

  Future<void> _saveReminders() async {
    final prefs = await SharedPreferences.getInstance();
    final List<Map<String, dynamic>> remindersAsJsonCompatibleList =
    _reminders.map((reminder) => reminder.toJson()).toList();
    final String remindersJsonString = jsonEncode(remindersAsJsonCompatibleList);
    await prefs.setString(_remindersKey, remindersJsonString);
    print("Recordatorios guardados: ${_reminders.length} elementos");
  }

  void _addReminderToList(Reminder newReminder) {
    bool exists = _reminders.any((r) =>
    r.medicationName.toLowerCase() == newReminder.medicationName.toLowerCase() &&
        r.time.hour == newReminder.time.hour &&
        r.time.minute == newReminder.time.minute);
    if (!exists) {
      if (mounted) {
        setState(() {
          _reminders.add(newReminder);
          _reminders.sort((a, b) {
            final aDateTime = DateTime(2000, 1, 1, a.time.hour, a.time.minute);
            final bDateTime = DateTime(2000, 1, 1, b.time.hour, b.time.minute);
            int timeComparison = aDateTime.compareTo(bDateTime);
            if (timeComparison != 0) return timeComparison;
            return a.medicationName.toLowerCase().compareTo(b.medicationName.toLowerCase());
          });
          _updateWidgetOptions(); // Actualizar opciones para RemindersScreen
        });
      }
      _saveReminders();
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
                  "El recordatorio para '${newReminder.medicationName}' a las ${newReminder.time.format(context)} ya existe.")),
        );
      }
    }
  }

  // --- MÉTODO PARA "TOMAR" RECORDATORIO Y REGISTRAR EN HISTORIAL ---
  void _takeAndRegisterReminder(Reminder reminderToTake) {
    final newHistoryEntry = HistoryEntry(
      medicationName: reminderToTake.medicationName,
      scheduledTime: reminderToTake.time,
      takenTime: DateTime.now(),
    );

    if (mounted) {
      setState(() {
        _reminders.removeWhere((r) =>
        r.medicationName == reminderToTake.medicationName &&
            r.time.hour == reminderToTake.time.hour &&
            r.time.minute == reminderToTake.time.minute);
        _history.add(newHistoryEntry);
        _history.sort((a, b) => b.takenTime.compareTo(a.takenTime)); // Más reciente primero
        _updateWidgetOptions(); // Actualizar opciones para RemindersScreen y HistoryScreen
      });
    }

    _saveReminders();
    _saveHistory();

    print('Medicamento tomado y movido al historial: ${reminderToTake.medicationName}');
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${reminderToTake.medicationName} registrado en el historial.'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  // --- MÉTODOS PARA PERSISTENCIA DEL HISTORIAL ---
  Future<void> _loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final String? historyJsonString = prefs.getString(_historyKey);
    if (historyJsonString != null && historyJsonString.isNotEmpty) {
      try {
        final List<dynamic> decodedList = jsonDecode(historyJsonString);
        if (mounted) {
          setState(() {
            _history = decodedList
                .map((jsonItem) => HistoryEntry.fromJson(jsonItem as Map<String, dynamic>))
                .toList();
            _history.sort((a, b) => b.takenTime.compareTo(a.takenTime)); // Más reciente primero
          });
        }
      } catch (e) {
        print("Error al decodificar historial: $e");
      }
    } else {
      if (mounted) {
        setState(() {
          _history = [];
        });
      }
    }
  }

  Future<void> _saveHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final List<Map<String, dynamic>> historyAsJsonCompatibleList =
    _history.map((entry) => entry.toJson()).toList();
    final String historyJsonString = jsonEncode(historyAsJsonCompatibleList);
    await prefs.setString(_historyKey, historyJsonString);
    print("Historial guardado: ${_history.length} entradas");
  }

  // --- NAVEGACIÓN ---
  void _onItemTapped(int index) {
    if (mounted) {
      setState(() {
        _selectedIndex = index;
        // No es estrictamente necesario llamar a _updateWidgetOptions() aquí
        // si las listas de datos no cambian solo por cambiar de pestaña,
        // ya que _widgetOptions[index] simplemente mostrará el widget ya configurado.
        // Pero si quieres forzar una reconstrucción de la pestaña seleccionada con los datos más frescos:
        // _updateWidgetOptions();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_widgetOptions.isEmpty) {
      // Muestra un indicador de carga mientras los datos y widgets se inicializan
      return Scaffold(
        body: const Center(child: CircularProgressIndicator()),
        bottomNavigationBar: BottomNavigationBar( // Un BottomNav básico para el estado de carga
          items: const <BottomNavigationBarItem>[
            BottomNavigationBarItem(icon: Icon(Icons.list_alt), label: 'Medicamentos'),
            BottomNavigationBarItem(icon: Icon(Icons.notifications_active), label: 'Recordatorios'),
            BottomNavigationBarItem(icon: Icon(Icons.history), label: 'Historial'),
          ],
          currentIndex: _selectedIndex,
          onTap: (index) {}, // No hacer nada en el estado de carga
        ),
      );
    }

    return Scaffold(
      body: Center(
        child: _widgetOptions.elementAt(_selectedIndex),
      ),
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(icon: Icon(Icons.list_alt), label: 'Medicamentos'),
          BottomNavigationBarItem(icon: Icon(Icons.notifications_active), label: 'Recordatorios'),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: 'Historial'),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: Theme.of(context).primaryColor, // Usa el color primario del tema
        unselectedItemColor: Colors.grey,
        onTap: _onItemTapped,
      ),
    );
  }
}
