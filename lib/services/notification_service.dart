import 'package:flutter/material.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  Future<void> initialiser() async {
    debugPrint('Notifications — mode démo actif');
  }

  Future<void> envoyerNotificationTest({
    required String titre,
    required String corps,
  }) async {
    debugPrint('Notification test : $titre — $corps');
  }
}