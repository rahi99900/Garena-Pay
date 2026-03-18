import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/transaction.dart';
import '../services/api_key_service.dart';
import '../services/storage_service.dart';
import '../services/firestore_service.dart';
import '../services/sms_parser.dart';
import '../services/sync_service.dart';

class SmsService {
  static const EventChannel _smsChannel = EventChannel('com.garenapay.app/sms');
  static bool _isListening = false;
  static Function(Transaction tx, bool isOnline)? _onTransactionReceived;

  static bool get isListening => _isListening;

  /// Request SMS permissions
  static Future<bool> requestPermissions() async {
    final statuses = await [
      Permission.sms,
      Permission.phone,
    ].request();
    return statuses.values.every(
      (s) => s == PermissionStatus.granted,
    );
  }

  /// Check if SMS permissions are already granted
  static Future<bool> hasPermissions() async {
    return await Permission.sms.isGranted;
  }

  /// Start listening to incoming SMS messages
  static Future<void> startListening({
    Function(Transaction tx, bool isOnline)? onTransactionReceived,
  }) async {
    if (_isListening) return;

    final granted = await requestPermissions();
    if (!granted) return;

    _onTransactionReceived = onTransactionReceived;

    // Immediately process any offline cached SMS
    await processNativeOfflineSms();

    // Listen to real-time broadcasts
    _smsChannel.receiveBroadcastStream().listen((dynamic event) async {
      if (event == 'new_sms') {
        await processNativeOfflineSms();
      }
    });

    _isListening = true;
  }

  static void stopListening() {
    _isListening = false;
  }

  /// Processes SMS messages caught natively by Android while the app was closed or open.
  static Future<void> processNativeOfflineSms() async {
    final prefs = await SharedPreferences.getInstance();
    // Re-check permissions just to be absolutely certain before processing payload
    final granted = await hasPermissions();
    if (!granted) return;

    final pendingJson = prefs.getString('flutter.pending_native_sms') ?? '[]';
    
    if (pendingJson == '[]' || pendingJson.isEmpty) return;

    try {
      final List<dynamic> smsList = jsonDecode(pendingJson);
      
      // Clear the native cache before processing to avoid duplicates if more arrive
      await prefs.setString('flutter.pending_native_sms', '[]');

      for (final smsMap in smsList) {
        final Map<String, dynamic> sms = smsMap as Map<String, dynamic>;
        await _handleSms(
          body: sms['body']?.toString() ?? '',
          sender: sms['sender']?.toString(),
          timestamp: sms['timestamp'] is int ? sms['timestamp'] as int : DateTime.now().millisecondsSinceEpoch,
        );
      }
    } catch (e) {
      debugPrint("Error parsing native SMS JSON: $e");
    }
  }

  static Future<void> _handleSms({
    required String body,
    String? sender,
    required int timestamp,
  }) async {
    final parsed = SmsParser.parse(body, sender);
    if (parsed == null) return; // Not a payment SMS

    final apiKey = await ApiKeyService.getSavedApiKey();
    if (apiKey == null) return; // App not activated

    final txTime = DateTime.fromMillisecondsSinceEpoch(timestamp);
    
    // Check if we already have this transaction ID saved to avoid duplicates
    final existingTxs = await StorageService.getAllTransactions();
    if (existingTxs.any((t) => t.transactionId == parsed.transactionId)) {
      return; // Already processed
    }

    final tx = Transaction(
      transactionId: parsed.transactionId,
      amount: parsed.amount,
      paymentMethod: parsed.paymentMethod,
      senderNumber: parsed.senderNumber,
      time: txTime,
      apiKey: apiKey,
      synced: false,
    );

    // Save locally first
    await StorageService.saveTransaction(tx);

    // Try to sync if online
    final online = await SyncService.isOnline();
    if (online) {
      final ok = await FirestoreService.syncTransaction(tx);
      if (ok) {
        await StorageService.markSynced(tx.transactionId);
        await StorageService.clearSynced();
        tx.synced = true;
      }
    }

    _onTransactionReceived?.call(tx, online && tx.synced);
  }
}
