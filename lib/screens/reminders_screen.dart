// lib/screens/reminders_screen.dart
import 'package:flutter/material.dart';

// CLASE REMINDER (sin cambios respecto a la última versión que ya tiene isTaken, toJson, fromJson)
class Reminder {
  final String medicationName;
  final TimeOfDay time;
  bool isTaken;

  Reminder({
    required this.medicationName,
    required this.time,
    this.isTaken = false,
  });

  String get formattedTime {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  Map<String, dynamic> toJson() {
    return {
      'medicationName': medicationName,
      'hour': time.hour,
      'minute': time.minute,
      'isTaken': isTaken,
    };
  }

  factory Reminder.fromJson(Map<String, dynamic> jsonMap) {
    return Reminder(
      medicationName: jsonMap['medicationName'] as String,
      time: TimeOfDay(hour: jsonMap['hour'] as int, minute: jsonMap['minute'] as int),
      isTaken: jsonMap['isTaken'] as bool? ?? false,
    );
  }

  @override
  String toString() {
    return 'Reminder{medicationName: $medicationName, time: ${time.hour}:${time.minute.toString().padLeft(2,'0')}, isTaken: $isTaken}';
  }
}


class RemindersScreen extends StatefulWidget {
  final List<String> availableMedications;
  final List<Reminder> reminders; // Esta es la lista de recordatorios pendientes
  final Function(Reminder) onAddReminder;
  final Function(Reminder) onTakeReminder;

  const RemindersScreen({
    super.key,
    required this.availableMedications,
    required this.reminders,
    required this.onAddReminder,
    required this.onTakeReminder,
  });

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  String? _selectedMedicationForNewReminder;
  TimeOfDay? _selectedTimeForNewReminder;

  void _createNewReminder() {
    _selectedMedicationForNewReminder = null; // Reset
    _selectedTimeForNewReminder = TimeOfDay.now(); // Reset
    _showCreateReminderDialog();
  }

  Future<void> _showCreateReminderDialog() async {
    // Las variables de selección ya se reinician en _createNewReminder
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder( // Para que el diálogo pueda actualizar su propio estado
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Crear Nuevo Recordatorio'),
              content: SingleChildScrollView(
                child: ListBody(
                  children: <Widget>[
                    if (widget.availableMedications.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 20.0),
                        child: Text(
                          'No hay medicamentos definidos. Por favor, añade algunos en la pantalla "Medicamentos" primero.',
                          style: TextStyle(color: Theme.of(context).colorScheme.error),
                        ),
                      )
                    else
                      DropdownButtonFormField<String>(
                        decoration: const InputDecoration(
                            labelText: 'Medicamento',
                            border: OutlineInputBorder()),
                        value: _selectedMedicationForNewReminder,
                        hint: const Text('Selecciona un medicamento'),
                        isExpanded: true,
                        items: widget.availableMedications
                            .map((String medicationName) {
                          return DropdownMenuItem<String>(
                              value: medicationName, child: Text(medicationName));
                        }).toList(),
                        onChanged: (String? newValue) {
                          setDialogState(() { // Actualiza el estado DENTRO del diálogo
                            _selectedMedicationForNewReminder = newValue;
                          });
                        },
                        validator: (value) => value == null
                            ? 'Por favor selecciona un medicamento'
                            : null,
                      ),
                    const SizedBox(height: 20),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                          'Hora: ${_selectedTimeForNewReminder != null ? _selectedTimeForNewReminder!.format(context) : 'Toca para seleccionar'}'),
                      trailing: const Icon(Icons.edit_calendar_outlined),
                      onTap: () async {
                        final TimeOfDay? pickedTime = await showTimePicker(
                            context: context, // Usar context del StatefulBuilder
                            initialTime: _selectedTimeForNewReminder ?? TimeOfDay.now());
                        if (pickedTime != null) {
                          setDialogState(() { // Actualiza el estado DENTRO del diálogo
                            _selectedTimeForNewReminder = pickedTime;
                          });
                        }
                      },
                    ),
                  ],
                ),
              ),
              actions: <Widget>[
                TextButton(
                    child: const Text('Cancelar'),
                    onPressed: () => Navigator.of(dialogContext).pop()),
                TextButton(
                  child: const Text('Guardar'),
                  onPressed: () {
                    if (_selectedMedicationForNewReminder != null &&
                        _selectedTimeForNewReminder != null) {
                      final newReminder = Reminder(
                        medicationName: _selectedMedicationForNewReminder!,
                        time: _selectedTimeForNewReminder!,
                      );
                      widget.onAddReminder(newReminder); // Llama al callback de MainScreen

                      Navigator.of(dialogContext).pop(); // Cierra el diálogo

                      // --- MODIFICACIÓN IMPORTANTE AQUÍ ---
                      // Forzar la reconstrucción de RemindersScreen para que refleje
                      // inmediatamente el nuevo recordatorio que fue añadido a través
                      // del callback onAddReminder y el setState en MainScreen.
                      if (mounted) {
                        setState(() {});
                      }
                      // --- FIN DE LA MODIFICACIÓN ---

                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Por favor, selecciona un medicamento y una hora.'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    }
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }


  @override
  Widget build(BuildContext context) {
    // print("RemindersScreen build method called. Reminders count: ${widget.reminders.length}"); // Para depuración

    Reminder? nextReminder;
    // Encuentra el primer recordatorio que no esté marcado como tomado (si usáramos 'isTaken' para esto)
    // Por ahora, para la lógica de "Tomar Ahora y Eliminar", el primero de la lista es el candidato.
    // Si la lista _reminders en MainScreen está ordenada por hora, widget.reminders.first es el próximo.
    if (widget.reminders.isNotEmpty) {
      // Si quisiéramos filtrar aquí por !isTaken para el botón "Tomar Ahora",
      // y la lista _reminders pudiera contener elementos con isTaken = true,
      // haríamos algo como:
      // nextReminder = widget.reminders.firstWhere((r) => !r.isTaken, orElse: () => null);
      // Pero como "Tomar Ahora" elimina el elemento, widget.reminders.first es correcto
      // asumiendo que widget.reminders solo contiene los pendientes.
      nextReminder = widget.reminders.first;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Recordatorios'),
        automaticallyImplyLeading: false,
      ),
      body: Column(
        children: [
          // --- SECCIÓN DEL BOTÓN "TOMAR AHORA" ---
          if (nextReminder != null)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Card(
                elevation: 4,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Próximo Recordatorio:',
                        style: Theme.of(context).textTheme.titleLarge,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        nextReminder.medicationName,
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                        textAlign: TextAlign.center,
                      ),
                      Text(
                        'Hora: ${nextReminder.formattedTime}',
                        style: Theme.of(context).textTheme.titleMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.check_circle_outline),
                        label: const Text('Tomar Ahora y Registrar'),
                        style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            textStyle: const TextStyle(fontSize: 16)),
                        onPressed: () {
                          // El setState en MainScreen (llamado por onTakeReminder)
                          // debería ser suficiente para actualizar la lista.
                          // Si no es así, podríamos necesitar un setState aquí también después
                          // de que la acción en MainScreen complete.
                          widget.onTakeReminder(nextReminder!);
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (nextReminder == null && widget.reminders.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 30.0, left: 16.0, right: 16.0),
              child: Center(
                child: Text(
                  '¡Todo al día! No hay recordatorios pendientes.',
                  style: TextStyle(fontSize: 18, color: Colors.green),
                  textAlign: TextAlign.center,
                ),
              ),
            ),

          // --- SECCIÓN DE LA LISTA DE RECORDATORIOS ---
          const Divider(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Text(
              // Si hay un "nextReminder" pero la lista completa está vacía después de tomarlo,
              // el mensaje "No hay más recordatorios programados" es apropiado.
              // Si no hay "nextReminder" (porque la lista original estaba vacía), también.
              widget.reminders.isEmpty
                  ? 'No hay más recordatorios programados'
                  : 'Siguientes Recordatorios:',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          Expanded(
            child: widget.reminders.isEmpty
                ? Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  // Mostrar este mensaje solo si realmente no hay nada (ni siquiera un "nextReminder" que se acaba de tomar)
                  nextReminder != null ? '' : 'No tienes recordatorios programados.\n¡Crea uno nuevo tocando el botón de abajo!',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16, color: Colors.grey),
                ),
              ),
            )
                : ListView.builder(
              padding: const EdgeInsets.all(8.0),
              itemCount: widget.reminders.length,
              itemBuilder: (context, index) {
                final reminder = widget.reminders[index];
                return Card(
                  elevation: 2.0,
                  margin: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
                  child: ListTile(
                    leading: const Icon(Icons.alarm, color: Colors.blueAccent, size: 40),
                    title: Text(
                      reminder.medicationName,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                    subtitle: Text(
                      'Hora programada: ${reminder.formattedTime}',
                      style: const TextStyle(fontSize: 15),
                    ),
                    trailing: IconButton(
                        icon: const Icon(Icons.edit, color: Colors.grey),
                        tooltip: 'Editar recordatorio',
                        onPressed: () {
                          print('Editar recordatorio: ${reminder.medicationName}');
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Función de editar para "${reminder.medicationName}" no implementada aún.')),
                          );
                        }),
                    onTap: () {
                      print('Recordatorio tocado: ${reminder.medicationName}');
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createNewReminder,
        label: const Text('Crear Recordatorio'),
        icon: const Icon(Icons.add_alarm),
        tooltip: 'Crear un nuevo recordatorio',
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }
}

