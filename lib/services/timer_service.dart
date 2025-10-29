import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';

class TimerService {
  static const int timerAlarmId = 0;
  static const String timerKey = 'timer_remaining_seconds';
  static const String timerTaskKey = 'timer_task_index';
  static const String timerTypeKey = 'timer_type'; // 'work' or 'break'

  // Фоновая задача для обновления таймера
  static Future<void> timerCallback() async {
    final prefs = await SharedPreferences.getInstance();

    // Получаем текущее состояние таймера
    int remainingSeconds = prefs.getInt(timerKey) ?? 0;
    int taskIndex = prefs.getInt(timerTaskKey) ?? 0;
    String timerType = prefs.getString(timerTypeKey) ?? 'work';

    if (remainingSeconds > 0) {
      // Уменьшаем время на 1 секунду
      remainingSeconds--;
      await prefs.setInt(timerKey, remainingSeconds);

      // Если таймер достиг нуля, нужно обработать завершение
      if (remainingSeconds == 0) {
        // Здесь можно добавить логику для уведомления пользователя о завершении таймера
        // и подготовки следующего таймера
        await _handleTimerCompletion(prefs, taskIndex, timerType);
      }
    }
  }

  static Future<void> _handleTimerCompletion(
    SharedPreferences prefs,
    int taskIndex,
    String timerType,
  ) async {
    // Отмечаем, что таймер завершился в фоне
    await prefs.setBool('timer_completed', true);
    await prefs.setString('completed_timer_type', timerType);
    await prefs.setInt('completed_task_index', taskIndex);
  }

  // Запуск фонового таймера
  static Future<void> startBackgroundTimer(
    int seconds,
    int taskIndex,
    String timerType,
  ) async {
    final prefs = await SharedPreferences.getInstance();

    // Сохраняем начальные параметры таймера
    await prefs.setInt(timerKey, seconds);
    await prefs.setInt(timerTaskKey, taskIndex);
    await prefs.setString(timerTypeKey, timerType);

    // Запускаем повторяющийся alarm каждую секунду
    await AndroidAlarmManager.periodic(
      const Duration(seconds: 1),
      timerAlarmId,
      timerCallback,
      wakeup: true, // Пробуждение устройства при срабатывании
      rescheduleOnReboot: true, // Перепланирование после перезагрузки
    );
  }

  // Остановка фонового таймера
  static Future<void> stopBackgroundTimer() async {
    await AndroidAlarmManager.cancel(timerAlarmId);

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(timerKey);
    await prefs.remove(timerTaskKey);
    await prefs.remove(timerTypeKey);
  }

  // Получение оставшегося времени
  static Future<int> getRemainingTime() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(timerKey) ?? 0;
  }

  // Проверка, запущен ли фоновый таймер
  static Future<bool> isTimerRunning() async {
    return await AndroidAlarmManager.oneShotAt(
      DateTime.now(),
      -1, // используем специальный ID для проверки
      () async {},
      wakeup: false,
    ).then((_) => false).catchError((_) => true);
  }

  // Проверка, завершился ли таймер в фоне
  static Future<bool> hasTimerCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    bool completed = prefs.getBool('timer_completed') ?? false;
    return completed;
  }

  // Получение информации о завершенном таймере
  static Future<Map<String, dynamic>?> getCompletedTimerInfo() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('timer_completed') == true) {
      String timerType = prefs.getString('completed_timer_type') ?? '';
      int taskIndex = prefs.getInt('completed_task_index') ?? 0;
      // Удаляем информацию после получения, чтобы не использовать повторно
      await prefs.remove('timer_completed');
      await prefs.remove('completed_timer_type');
      await prefs.remove('completed_task_index');
      return {'timerType': timerType, 'taskIndex': taskIndex};
    }
    return null;
  }
}
