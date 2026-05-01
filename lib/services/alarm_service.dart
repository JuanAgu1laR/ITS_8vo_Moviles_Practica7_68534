import 'package:alarm/alarm.dart';
import '../models/alarm_model.dart';
import 'package:permission_handler/permission_handler.dart';

class AlarmService {
  static Future<void> init() async {
    await Alarm.init();
    await _checkPermissions();
  }

  static Future<void> _checkPermissions() async {
    if (await Permission.scheduleExactAlarm.isDenied) {
      await Permission.scheduleExactAlarm.request();
    }
    if (await Permission.notification.isDenied) {
      await Permission.notification.request();
    }
    if (await Permission.microphone.isDenied) {
      await Permission.microphone.request();
    }
    if (await Permission.systemAlertWindow.isDenied) {
      await Permission.systemAlertWindow.request();
    }
  }

  static Future<void> scheduleAlarm(AlarmModel alarmModel) async {
    final alarmSettings = AlarmSettings(
      id: alarmModel.id,
      dateTime: alarmModel.time,
      assetAudioPath: 'assets/audio/alarm.mp3',
      loopAudio: true,
      vibrate: true,
      volumeSettings: VolumeSettings.fade(
        volume: 0.8,
        fadeDuration: const Duration(seconds: 3),
      ),
      notificationSettings: NotificationSettings(
        title: 'Alarma',
        body: '¡Despierta!',
        stopButton: 'Apagar',
      ),
      androidFullScreenIntent: true,
      warningNotificationOnKill: true,
    );

    await Alarm.set(alarmSettings: alarmSettings);
  }

  static Future<void> cancelAlarm(int id) async {
    await Alarm.stop(id);
  }

  static Future<void> snoozeAlarm(AlarmModel alarmModel, {int? minutes}) async {
    // Parar la alarma que está sonando actualmente antes de posponer
    await Alarm.stop(alarmModel.id);
    
    final now = DateTime.now();
    final duration = minutes ?? alarmModel.snoozeDuration;
    final newTime = now.add(Duration(minutes: duration));
    
    final snoozedModel = alarmModel.copyWith(time: newTime);
    await scheduleAlarm(snoozedModel);
  }
}
