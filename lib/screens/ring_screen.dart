import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import '../models/alarm_model.dart';
import '../services/alarm_service.dart';

class RingScreen extends StatefulWidget {
  final AlarmModel alarmModel;

  const RingScreen({super.key, required this.alarmModel});

  @override
  State<RingScreen> createState() => _RingScreenState();
}

class _RingScreenState extends State<RingScreen> with SingleTickerProviderStateMixin {
  final SpeechToText _speechToText = SpeechToText();
  bool _speechEnabled = false;
  String _lastWords = '';
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
    _initSpeech();
  }

  void _initSpeech() async {
    _speechEnabled = await _speechToText.initialize(
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          // Restart listening if we haven't matched yet to keep the mic active
          if (mounted) {
             _startListening();
          }
        }
      },
      onError: (errorNotification) {
        if (mounted) {
          _startListening();
        }
      },
    );
    if (_speechEnabled) {
      _startListening();
    }
    setState(() {});
  }

  void _startListening() async {
    // Attempt to use offline recognition if available
    await _speechToText.listen(
      onResult: _onSpeechResult,
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 5),
      partialResults: true,
      cancelOnError: true,
      listenMode: ListenMode.confirmation,
    );
    setState(() {});
  }

  void _stopListening() async {
    await _speechToText.stop();
    setState(() {});
  }

  bool _isActionTriggered = false;

  void _onSpeechResult(SpeechRecognitionResult result) {
    setState(() {
      _lastWords = result.recognizedWords.toLowerCase();
    });

    _checkCommands();
  }

  void _checkCommands() {
    if (_isActionTriggered) return;
    
    if (_lastWords.contains(widget.alarmModel.cancelCommand.toLowerCase())) {
      _isActionTriggered = true;
      _cancelAlarm();
    } else if (_lastWords.contains(widget.alarmModel.snoozeCommand.toLowerCase())) {
      _isActionTriggered = true;
      _snoozeAlarm();
    }
  }

  void _cancelAlarm() async {
    _stopListening();
    await AlarmService.cancelAlarm(widget.alarmModel.id);
    if (mounted) {
      Navigator.pop(context);
    }
  }

  void _snoozeAlarm() async {
    _stopListening();
    final snoozeMinutes = widget.alarmModel.snoozeDuration;
    await AlarmService.snoozeAlarm(widget.alarmModel);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Alarma pospuesta para dentro de $snoozeMinutes minutos'),
        ),
      );
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _speechToText.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            const Icon(Icons.alarm, size: 100, color: Colors.white),
            const Text(
              '¡Alarma!',
              style: TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32.0),
              child: Text(
                'Di "${widget.alarmModel.cancelCommand}" para apagar o "${widget.alarmModel.snoozeCommand}" para posponer.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 20, color: Colors.white70),
              ),
            ),
            FadeTransition(
              opacity: _animationController,
              child: Icon(
                _speechToText.isListening ? Icons.mic : Icons.mic_off,
                size: 80,
                color: _speechToText.isListening ? Colors.red : Colors.grey,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                _lastWords.isEmpty ? 'Escuchando...' : 'Escuché: $_lastWords',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18, color: Colors.white),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton.icon(
                  onPressed: _snoozeAlarm,
                  icon: const Icon(Icons.snooze),
                  label: const Text('Posponer'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _cancelAlarm,
                  icon: const Icon(Icons.stop),
                  label: const Text('Apagar'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  ),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }
}
