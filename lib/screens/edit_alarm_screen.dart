import 'package:flutter/material.dart';
import '../models/alarm_model.dart';
import '../services/storage_service.dart';
import '../services/alarm_service.dart';
import '../utils/time_utils.dart';

class EditAlarmScreen extends StatefulWidget {
  final AlarmModel? alarm;

  const EditAlarmScreen({super.key, this.alarm});

  @override
  State<EditAlarmScreen> createState() => _EditAlarmScreenState();
}

class _EditAlarmScreenState extends State<EditAlarmScreen> {
  final StorageService _storageService = StorageService();
  
  late TimeOfDay _selectedTime;
  final TextEditingController _cancelCommandController = TextEditingController();
  final TextEditingController _snoozeCommandController = TextEditingController();
  int _snoozeDuration = 5;

  @override
  void initState() {
    super.initState();
    if (widget.alarm != null) {
      _selectedTime = TimeOfDay.fromDateTime(widget.alarm!.time);
      _cancelCommandController.text = widget.alarm!.cancelCommand;
      _snoozeCommandController.text = widget.alarm!.snoozeCommand;
      _snoozeDuration = widget.alarm!.snoozeDuration;
    } else {
      _selectedTime = TimeOfDay.now();
      _cancelCommandController.text = 'apagar';
      _snoozeCommandController.text = 'posponer';
      _snoozeDuration = 5;
    }
  }

  @override
  void dispose() {
    _cancelCommandController.dispose();
    _snoozeCommandController.dispose();
    super.dispose();
  }

  Future<void> _selectTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null && picked != _selectedTime) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  Future<void> _saveAlarm() async {
    final now = DateTime.now();
    DateTime alarmTime = DateTime(
      now.year,
      now.month,
      now.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );

    // If time is in the past for today, schedule for tomorrow
    if (alarmTime.isBefore(now)) {
      alarmTime = alarmTime.add(const Duration(days: 1));
    }

    final newAlarm = AlarmModel(
      id: widget.alarm?.id ?? DateTime.now().millisecondsSinceEpoch % 100000,
      time: alarmTime,
      cancelCommand: _cancelCommandController.text.trim().toLowerCase(),
      snoozeCommand: _snoozeCommandController.text.trim().toLowerCase(),
      snoozeDuration: _snoozeDuration,
      isActive: true,
    );

    if (widget.alarm == null) {
      await _storageService.addAlarm(newAlarm);
    } else {
      await _storageService.updateAlarm(newAlarm);
    }

    await AlarmService.scheduleAlarm(newAlarm);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Alarma configurada para dentro de ${TimeUtils.getTimeUntil(alarmTime)}'),
        ),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.alarm == null ? 'Nueva Alarma' : 'Editar Alarma'),
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: _saveAlarm,
          )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GestureDetector(
              onTap: () => _selectTime(context),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 24),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Center(
                  child: Text(
                    _selectedTime.format(context),
                    style: const TextStyle(fontSize: 64, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),
            const Text('Comando de voz para Cancelar:', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextField(
              controller: _cancelCommandController,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'Ej. apagar, ya me desperté',
              ),
            ),
            const SizedBox(height: 24),
            const Text('Comando de voz para Posponer:', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextField(
              controller: _snoozeCommandController,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'Ej. posponer, 5 minutos más',
              ),
            ),
            const SizedBox(height: 24),
            const Text('Tiempo de Posponer (minutos):', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            DropdownButtonFormField<int>(
              value: _snoozeDuration,
              items: [1, 5, 10, 15, 20, 30].map((int value) {
                return DropdownMenuItem<int>(
                  value: value,
                  child: Text('$value minutos'),
                );
              }).toList(),
              onChanged: (newValue) {
                if (newValue != null) {
                  setState(() {
                    _snoozeDuration = newValue;
                  });
                }
              },
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
