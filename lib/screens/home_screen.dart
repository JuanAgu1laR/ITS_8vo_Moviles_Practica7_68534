import 'dart:async';
import 'package:flutter/material.dart';
import 'package:alarm/alarm.dart';
import 'package:intl/intl.dart';
import '../models/alarm_model.dart';
import '../services/storage_service.dart';
import '../services/alarm_service.dart';
import '../utils/time_utils.dart';
import 'edit_alarm_screen.dart';
import 'ring_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final StorageService _storageService = StorageService();
  List<AlarmModel> _alarms = [];
  StreamSubscription<AlarmSettings>? _ringSubscription;

  @override
  void initState() {
    super.initState();
    _loadAlarms();
    _ringSubscription = Alarm.ringStream.stream.listen((alarmSettings) {
      _navigateToRingScreen(alarmSettings);
    });
    _checkRingingAlarms();
  }

  Future<void> _checkRingingAlarms() async {
    final alarms = await Alarm.getAlarms();
    for (var alarm in alarms) {
      if (await Alarm.isRinging(alarm.id)) {
        _navigateToRingScreen(alarm);
        return; // Only navigate for the first ringing one to avoid multiple pushes
      }
    }
  }

  @override
  void dispose() {
    _ringSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadAlarms() async {
    final alarms = await _storageService.getAlarms();
    setState(() {
      _alarms = alarms;
      _alarms.sort((a, b) => a.time.compareTo(b.time));
    });
  }

  void _navigateToRingScreen(AlarmSettings alarmSettings) async {
    final alarmModel = _alarms.firstWhere(
      (a) => a.id == alarmSettings.id,
      orElse: () => AlarmModel(id: alarmSettings.id, time: alarmSettings.dateTime),
    );

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RingScreen(alarmModel: alarmModel),
      ),
    );
    _loadAlarms(); // Reload in case alarm was cancelled/snoozed
  }

  Future<void> _toggleAlarm(AlarmModel alarm, bool isActive) async {
    final updatedAlarm = alarm.copyWith(isActive: isActive);
    await _storageService.updateAlarm(updatedAlarm);
    
    if (isActive) {
      // Re-schedule based on its time (simplified for now, ideally handle days)
      final now = DateTime.now();
      DateTime nextTime = DateTime(
        now.year,
        now.month,
        now.day,
        updatedAlarm.time.hour,
        updatedAlarm.time.minute,
      );
      if (nextTime.isBefore(now)) {
         nextTime = nextTime.add(const Duration(days: 1));
      }
      await AlarmService.scheduleAlarm(updatedAlarm.copyWith(time: nextTime));
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Alarma configurada para dentro de ${TimeUtils.getTimeUntil(nextTime)}'),
          ),
        );
      }
    } else {
      await AlarmService.cancelAlarm(updatedAlarm.id);
    }
    
    _loadAlarms();
  }

  Future<void> _deleteAlarm(int id) async {
    await AlarmService.cancelAlarm(id);
    await _storageService.deleteAlarm(id);
    _loadAlarms();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Alarmas con Voz'),
        centerTitle: true,
      ),
      body: _alarms.isEmpty
          ? const Center(child: Text('No hay alarmas configuradas.'))
          : ListView.builder(
              itemCount: _alarms.length,
              itemBuilder: (context, index) {
                final alarm = _alarms[index];
                return Dismissible(
                  key: Key(alarm.id.toString()),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    color: Colors.red,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20.0),
                    child: const Icon(Icons.delete, color: Colors.white),
                  ),
                  onDismissed: (_) => _deleteAlarm(alarm.id),
                  child: Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: ListTile(
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => EditAlarmScreen(alarm: alarm),
                          ),
                        );
                        _loadAlarms();
                      },
                      title: Text(
                        DateFormat('HH:mm').format(alarm.time),
                        style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Cancelar: "${alarm.cancelCommand}"'),
                          Text('Posponer: "${alarm.snoozeCommand}"'),
                        ],
                      ),
                      trailing: Switch(
                        value: alarm.isActive,
                        onChanged: (value) => _toggleAlarm(alarm, value),
                      ),
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const EditAlarmScreen(),
            ),
          );
          _loadAlarms();
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
