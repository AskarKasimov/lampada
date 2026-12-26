import 'package:flutter/material.dart';

/// Объясняет, почему напоминания не включились, когда системного окна нет:
/// без подсказки кнопка выглядит сломанной.
void showRemindersBlockedHint(
  ScaffoldMessengerState? messenger, {
  required VoidCallback onOpenSettings,
}) => messenger?.showSnackBar(
  SnackBar(
    content: const Text('Уведомления выключены в настройках телефона'),
    behavior: SnackBarBehavior.floating,
    action: SnackBarAction(label: 'Открыть', onPressed: onOpenSettings),
  ),
);
