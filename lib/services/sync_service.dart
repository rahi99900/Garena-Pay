import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'storage_service.dart';
import 'firestore_service.dart';

class SyncService {
  static StreamSubscription<List<ConnectivityResult>>? _subscription;
  static Function(String message, bool isSuccess)? onSyncResult;

  /// Start listening to connectivity changes.
  /// [onResult] is called with a user-facing message and success flag.
  static void startListening({
    Function(String message, bool isSuccess)? onResult,
  }) {
    onSyncResult = onResult;
    _subscription?.cancel();
    _subscription = Connectivity().onConnectivityChanged.listen(
      (List<ConnectivityResult> results) async {
        final isOnline = results.any(
          (r) => r != ConnectivityResult.none,
        );
        if (isOnline) {
          await _syncPendingData();
        }
      },
    );
  }

  static void stopListening() {
    _subscription?.cancel();
    _subscription = null;
  }

  /// Check current connectivity and sync if online
  static Future<bool> isOnline() async {
    final results = await Connectivity().checkConnectivity();
    return results.any((r) => r != ConnectivityResult.none);
  }

  /// Attempt to sync all pending transactions now
  static Future<SyncResult> manualSync() async {
    final online = await isOnline();
    if (!online) {
      return SyncResult(success: false, message: 'No internet connection');
    }
    return await _syncPendingData();
  }

  static Future<SyncResult> _syncPendingData() async {
    try {
      final pending = await StorageService.getPendingTransactions();
      if (pending.isEmpty) {
        return SyncResult(success: true, message: 'No pending transactions');
      }

      final synced = await FirestoreService.syncAll(pending);

      // Mark synced ones
      for (final tx in pending) {
        await StorageService.markSynced(tx.transactionId);
      }

      // Clear synced from local
      await StorageService.clearSynced();

      final msg = 'Synced $synced/${pending.length} transactions';
      onSyncResult?.call(msg, synced == pending.length);
      return SyncResult(
        success: synced == pending.length,
        message: msg,
        syncedCount: synced,
        totalCount: pending.length,
      );
    } catch (e) {
      final msg = 'Sync failed: $e';
      onSyncResult?.call(msg, false);
      return SyncResult(success: false, message: msg);
    }
  }
}

class SyncResult {
  final bool success;
  final String message;
  final int syncedCount;
  final int totalCount;

  const SyncResult({
    required this.success,
    required this.message,
    this.syncedCount = 0,
    this.totalCount = 0,
  });
}
