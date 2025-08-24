// lib/screens/medication_list_screen.dart
import 'package:flutter/material.dart';

class MedicationListScreen extends StatefulWidget {
  final List<String> medications;
  final Function(String) onAddMedication;

  const MedicationListScreen({
    super.key,
    required this.medications,
    required this.onAddMedication,
  });

  @override
  State<MedicationListScreen> createState() => _MedicationListScreenState();
}

class _MedicationListScreenState extends State<MedicationListScreen> {
  String? _selectedMedication;
  final TextEditingController _medicationNameController = TextEditingController();

  Future<void> _showAddMedicationDialog() async {
    _medicationNameController.clear(); // Limpiar el campo antes de mostrar el diálogo
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Agregar Nuevo Medicamento'),
          content: SingleChildScrollView(
            child: ListBody(
              children: <Widget>[
                const Text('Por favor, ingresa el nombre del medicamento.'),
                TextField(
                  controller: _medicationNameController,
                  autofocus: true,
                  decoration: const InputDecoration(hintText: "Nombre del medicamento"),
                  onSubmitted: (_) { // Opcional: permitir agregar con la tecla Enter del teclado
                    _handleAddMedication(dialogContext);
                  },
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancelar'),
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
            ),
            TextButton(
              child: const Text('Agregar'),
              onPressed: () {
                _handleAddMedication(dialogContext);
              },
            ),
          ],
        );
      },
    );
  }

  // Función auxiliar para manejar la lógica de agregar, llamada por el botón y onSubmitted
  void _handleAddMedication(BuildContext dialogContext) {
    final String newMedicationName = _medicationNameController.text.trim();
    if (newMedicationName.isNotEmpty) {
      // Verificar si ya existe ANTES de llamar al callback
      if (!widget.medications.any((med) => med.toLowerCase() == newMedicationName.toLowerCase())) {
        widget.onAddMedication(newMedicationName); // Llama al callback de MainScreen

        // --- ESTA ES LA LÍNEA IMPORTANTE AÑADIDA ---
        setState(() {}); // Notifica a MedicationListScreen que necesita reconstruirse
        // --- FIN DE LA LÍNEA AÑADIDA ---

      } else {
        ScaffoldMessenger.of(dialogContext) // Usar dialogContext para el SnackBar
            .showSnackBar(
          SnackBar(
            content: Text("El medicamento '$newMedicationName' ya existe."),
            duration: const Duration(seconds: 2),
          ),
        );
        // No cerrar el diálogo si el medicamento ya existe, para que el usuario pueda corregir
        return; // Salir de la función aquí
      }
      Navigator.of(dialogContext).pop(); // Cierra el diálogo SOLO si se agregó o no estaba vacío
    } else {
      // Mostrar un mensaje si el campo está vacío
      ScaffoldMessenger.of(dialogContext) // Usar dialogContext para el SnackBar
          .showSnackBar(
        const SnackBar(
          content: Text("El nombre del medicamento no puede estar vacío."),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }


  @override
  void dispose() {
    _medicationNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Si _selectedMedication no está en la lista actual (quizás se eliminó), resetearlo
    // Esto es más relevante si se implementa la eliminación de medicamentos.
    if (_selectedMedication != null && !widget.medications.contains(_selectedMedication)) {
      // Si el medicamento seleccionado ya no está en la lista (p. ej. fue eliminado)
      // deseleccionarlo.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) { // Verificar si el widget todavía está montado
          setState(() {
            _selectedMedication = null;
          });
        }
      });
    }


    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis Medicamentos'),
        automaticallyImplyLeading: false, // No mostrar flecha de retroceso
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(
              '¡Bienvenido/a a tu gestor de medicación!',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            const Text(
              'Medicamentos Registrados:',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 10),
            if (widget.medications.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8.0),
                child: Text('No tienes medicamentos guardados.'),
              )
            else
              DropdownButtonFormField<String>(
                key: ValueKey(widget.medications.length), // Añadir una key para ayudar a la reconstrucción
                decoration: const InputDecoration(
                  labelText: 'Selecciona un medicamento',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.medication_outlined),
                ),
                value: _selectedMedication,
                hint: const Text('Ver mis medicamentos'),
                isExpanded: true,
                items: widget.medications.map((String medicationName) {
                  return DropdownMenuItem<String>(
                    value: medicationName,
                    child: Text(medicationName),
                  );
                }).toList(),
                onChanged: (String? newValue) {
                  setState(() {
                    _selectedMedication = newValue;
                  });
                },
                // Opcional: Añadir un validador si este campo fuera parte de un formulario más grande
                // validator: (value) => value == null ? 'Campo requerido' : null,
              ),
            const SizedBox(height: 30),
            Center(
              child: ElevatedButton.icon(
                icon: const Icon(Icons.add_circle_outline),
                label: const Text('Agregar Nuevo Medicamento'),
                onPressed: _showAddMedicationDialog,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  textStyle: const TextStyle(fontSize: 16),
                ),
              ),
            ),
            const Spacer(), // Empuja el contenido hacia arriba si hay espacio
          ],
        ),
      ),
    );
  }
}

