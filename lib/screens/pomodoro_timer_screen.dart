import 'package:flutter/material.dart';
import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import '../models/task.dart';
import '../services/timer_service.dart';

class PomodoroTimerScreen extends StatefulWidget {
  final List<Task> tasks;
  final Function() onTimerComplete;

  const PomodoroTimerScreen({
    Key? key,
    required this.tasks,
    required this.onTimerComplete,
  }) : super(key: key);

  @override
  _PomodoroTimerScreenState createState() => _PomodoroTimerScreenState();
}

class _PomodoroTimerScreenState extends State<PomodoroTimerScreen> {
  Timer? _timer;
  int _currentTaskIndex = 0;
  int _pomodoroCount = 0;
  int _breakCount = 0;
  bool _isWorking = true; // true for work, false for break
  late int _timeLeft = WORK_DURATION; // Инициализируем начальным значением
  bool _isPaused = false;
  final AudioPlayer _audioPlayer = AudioPlayer();

  static const int WORK_DURATION = 25 * 60; // 25 minutes in seconds
  static const int SHORT_BREAK = 5 * 60; // 5 minutes in seconds
  static const int LONG_BREAK = 15 * 60; // 15 minutes in seconds

  @override
  void initState() {
    super.initState();
    _initializeTimer();
  }

  void _initializeTimer() async {
    // Проверяем, завершился ли таймер в фоне
    bool timerCompleted = await TimerService.hasTimerCompleted();
    if (timerCompleted) {
      // Получаем информацию о завершенном таймере
      var completedInfo = await TimerService.getCompletedTimerInfo();
      if (completedInfo != null) {
        String timerType = completedInfo['timerType'];
        int taskIndex = completedInfo['taskIndex'];
        // Показываем соответствующий диалог в зависимости от типа таймера
        if (timerType == 'work') {
          // Работа завершена, нужно начать перерыв
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _showBreakDialog();
          });
        } else if (timerType == 'break') {
          // Перерыв завершен, нужно начать работу
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _showWorkDialog();
          });
        }
      }
    } else {
      // Проверяем, есть ли активный фоновый таймер
      int remainingTime = await TimerService.getRemainingTime();
      if (remainingTime > 0) {
        // Восстанавливаем состояние таймера из фоновой службы
        setState(() {
          _timeLeft = remainingTime;
        });
        // Загружаем другие параметры таймера из SharedPreferences при необходимости
      } else {
        setState(() {
          _timeLeft = WORK_DURATION;
        });
      }
      _startTimer();
    }
  }

  void _startTimer() {
    // Запускаем фоновый таймер
    TimerService.startBackgroundTimer(
      _timeLeft,
      _currentTaskIndex,
      _isWorking ? 'work' : 'break',
    );

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!_isPaused) {
        setState(() {
          if (_timeLeft > 0) {
            _timeLeft--;
          } else {
            _timerComplete();
          }
        });
      }
    });
  }

  void _timerComplete() {
    // Stop the current timer
    _timer?.cancel();
    TimerService.stopBackgroundTimer();

    // Mark current task as completed if all pomodoros are done
    if (_isWorking) {
      setState(() {
        _pomodoroCount++;
        final currentTask = widget.tasks[_currentTaskIndex];
        if (_pomodoroCount >= currentTask.estimatedPomodoros) {
          // Move to next task or finish if no more tasks
          if (_currentTaskIndex < widget.tasks.length - 1) {
            _currentTaskIndex++;
            _pomodoroCount = 0;
            _isWorking = true;
            setState(() {
              _timeLeft = WORK_DURATION;
            });
          } else {
            // All tasks completed
            widget.onTimerComplete();
            return;
          }
        } else {
          // Take a break - show dialog first
          _showBreakDialog();
          return;
        }
      });
    } else {
      // Break is over, back to work - show dialog first
      _showWorkDialog();
      return;
    }

    // Start the next timer if we're not showing a dialog
    _startTimer();

    // Show notification about the transition
    String message = _isWorking
        ? "Время поработать! (${widget.tasks[_currentTaskIndex].title})"
        : (_timeLeft == LONG_BREAK ? "Долгий перерыв!" : "Короткий перерыв!");

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 3)),
    );
  }

  void _showBreakDialog() {
    _playSoundLoop();
    showDialog(
      context: context,
      barrierDismissible: false, // Prevent closing dialog by tapping outside
      builder: (context) => AlertDialog(
        title: const Text('Время перерыва!'),
        content: const Text('Ваш Pomodoro завершен. Готовы начать перерыв?'),
        actions: [
          TextButton(
            onPressed: () {
              _stopSound();
              Navigator.of(context).pop(); // Close dialog
              setState(() {
                _isWorking = false;
                _timeLeft = _pomodoroCount % 4 == 0 ? LONG_BREAK : SHORT_BREAK;
              });
              _startTimer(); // Start the break timer
            },
            child: const Text('Начать перерыв'),
          ),
        ],
      ),
    );
  }

  void _showWorkDialog() {
    _playSoundLoop();
    showDialog(
      context: context,
      barrierDismissible: false, // Prevent closing dialog by tapping outside
      builder: (context) => AlertDialog(
        title: const Text('Время поработать!'),
        content: const Text('Ваш перерыв завершен. Готовы начать Pomodoro?'),
        actions: [
          TextButton(
            onPressed: () {
              _stopSound();
              Navigator.of(context).pop(); // Close dialog
              setState(() {
                _isWorking = true;
                _timeLeft = WORK_DURATION;
              });
              _startTimer(); // Start the work timer
            },
            child: const Text('Начать работу'),
          ),
        ],
      ),
    );
  }

  void _playSoundLoop() async {
    await _audioPlayer.setSource(
      AssetSource('assets/sounds/timer-bell_m1tycbno.mp3'),
    );
    _audioPlayer.setReleaseMode(ReleaseMode.loop); // Set loop mode
    await _audioPlayer.resume(); // Start playing
  }

  void _stopSound() async {
    if (_audioPlayer.state == PlayerState.playing) {
      await _audioPlayer.stop();
    }
  }

  void _togglePause() {
    setState(() {
      _isPaused = !_isPaused;
    });
  }

  void _skipCurrent() {
    // Skip to next task or break
    if (_isWorking) {
      setState(() {
        if (_currentTaskIndex < widget.tasks.length - 1) {
          _currentTaskIndex++;
          _pomodoroCount = 0;
          _isWorking = true;
          _timeLeft = WORK_DURATION;
        } else {
          widget.onTimerComplete();
        }
      });
    } else {
      setState(() {
        _isWorking = true;
        _timeLeft = WORK_DURATION;
      });
    }
  }

  String _formatTime(int seconds) {
    int minutes = seconds ~/ 60;
    int remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _timer?.cancel();
    TimerService.stopBackgroundTimer();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentTask = widget.tasks[_currentTaskIndex];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pomodoro Таймер'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              _isWorking ? 'Работа' : 'Перерыв',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 20),
            Text(
              _isWorking ? currentTask.title : 'Время на перерыв',
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 40),
            Text(
              _formatTime(_timeLeft),
              style: Theme.of(
                context,
              ).textTheme.displayLarge?.copyWith(fontSize: 60),
            ),
            const SizedBox(height: 40),
            Text(
              'Задача: ${_currentTaskIndex + 1}/${widget.tasks.length}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (_isWorking) ...[
              Text(
                'Pomodoro: ${_pomodoroCount + 1}/${currentTask.estimatedPomodoros}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ],
        ),
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            heroTag: 'pause_fab',
            onPressed: _togglePause,
            tooltip: _isPaused ? 'Продолжить' : 'Пауза',
            child: Icon(_isPaused ? Icons.play_arrow : Icons.pause),
          ),
          const SizedBox(height: 16),
          FloatingActionButton(
            heroTag: 'skip_fab',
            onPressed: _skipCurrent,
            tooltip: 'Пропустить',
            child: const Icon(Icons.skip_next),
          ),
        ],
      ),
    );
  }
}
