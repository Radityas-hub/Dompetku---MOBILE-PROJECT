import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:notification_listener_service/notification_event.dart';
import 'package:notification_listener_service/notification_listener_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../logic/notification_parser.dart';
import '../models/detected_notification_model.dart';
import '../models/transaction_model.dart';

class NotificationService {
  static const String _prefEnabledKey = 'dompetku_notif_listener_enabled';

  static const Map<String, String> _knownPaymentApps = {
    'com.bca': 'BCA Mobile',
    'id.co.bri.brimo': 'BRImo',
    'com.gojek.app': 'GoPay',
    'id.dana': 'DANA',
    'com.jago.digitalBanking': 'Bank Jago',
    'id.co.bankmandiri.livin': 'Livin Mandiri',
  };

  static const List<Map<String, String>> _simulationTemplates = [
    {
      'appName': 'GoPay',
      'title': 'Pembayaran QRIS Berhasil',
      'body': 'Pembayaran Rp42.000 di Kopi Kenangan berhasil menggunakan saldo GoPay.',
    },
    {
      'appName': 'BCA Mobile',
      'title': 'Pembayaran Berhasil',
      'body': 'Transaksi berhasil Rp68.500 di Indomaret Point pada hari ini.',
    },
    {
      'appName': 'DANA',
      'title': 'Transfer Masuk',
      'body': 'Dana masuk sebesar Rp250.000 dari Proyek Kampus berhasil diterima.',
    },
    {
      'appName': 'Bank Jago',
      'title': 'Transaksi Debit',
      'body': 'Pembayaran Rp125.000 di Gramedia Bali berhasil dipotong dari Kantong Utama.',
    },
    {
      'appName': 'BRImo',
      'title': 'QRIS BRImo',
      'body': 'Pembayaran Rp29.000 di Mie Gacoan berhasil dibayar.',
    },
  ];

  StreamSubscription<ServiceNotificationEvent>? _subscription;
  int _simulationIndex = 0;

  bool get isSupportedPlatform => !kIsWeb && Platform.isAndroid;

  Future<bool> getSavedEnabledState() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefEnabledKey) ?? false;
  }

  Future<void> saveEnabledState(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefEnabledKey, enabled);
  }

  Future<bool> isPermissionGranted() async {
    if (!isSupportedPlatform) return false;
    try {
      return await NotificationListenerService.isPermissionGranted();
    } catch (_) {
      return false;
    }
  }

  Future<bool> requestPermission() async {
    if (!isSupportedPlatform) return false;
    try {
      return await NotificationListenerService.requestPermission();
    } catch (_) {
      return false;
    }
  }

  Future<void> startListening({
    required void Function(DetectedNotificationModel detected) onDetected,
  }) async {
    if (!isSupportedPlatform) return;
    await stopListening();

    try {
      final granted = await isPermissionGranted();
      if (!granted) return;

      _subscription = NotificationListenerService.notificationsStream.listen(
        (event) {
          if (event.hasRemoved == true) return;
          final title = event.title ?? '';
          final content = event.content ?? '';
          final packageName = event.packageName ?? '';
          final appName = _knownPaymentApps[packageName] ??
              (packageName.isNotEmpty ? packageName : 'Notifikasi');

          final parsed = NotificationParser.parseNotification(
            appName: appName,
            title: title,
            body: content,
          );
          if (parsed != null) {
            onDetected(parsed);
          }
        },
        onError: (_) {},
      );
    } catch (_) {
      // Ignore listener startup failure on devices that deny notification access.
    }
  }

  Future<void> stopListening() async {
    await _subscription?.cancel();
    _subscription = null;
  }

  DetectedNotificationModel createSimulatedNotification() {
    final template =
        _simulationTemplates[_simulationIndex % _simulationTemplates.length];
    _simulationIndex++;

    return NotificationParser.parseNotification(
          appName: template['appName']!,
          title: template['title']!,
          body: template['body']!,
          receivedAt: DateTime.now(),
        ) ??
        DetectedNotificationModel(
          appName: 'GoPay',
          title: 'Pembayaran QRIS Berhasil',
          rawMessage: 'Pembayaran Rp42.000 di Kopi Kenangan berhasil.',
          detectedAmount: 42000,
          currencyCode: 'IDR',
          detectedType: TransactionType.expense,
          suggestedMerchant: 'Kopi Kenangan',
          receivedAt: DateTime.now(),
        );
  }
}
