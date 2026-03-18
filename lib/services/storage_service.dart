import '../models/transaction.dart';
import 'package:hive_flutter/hive_flutter.dart';

class StorageService {
  static const _boxName = 'transactions';

  static Future<Box<Transaction>> _getBox() async {
    if (!Hive.isBoxOpen(_boxName)) {
      return await Hive.openBox<Transaction>(_boxName);
    }
    return Hive.box<Transaction>(_boxName);
  }

  /// Save a transaction locally (offline)
  static Future<void> saveTransaction(Transaction tx) async {
    final box = await _getBox();
    await box.put(tx.transactionId, tx);
  }

  /// Get all unsynced transactions
  static Future<List<Transaction>> getPendingTransactions() async {
    final box = await _getBox();
    return box.values.where((tx) => !tx.synced).toList();
  }

  /// Get all transactions (for display)
  static Future<List<Transaction>> getAllTransactions() async {
    final box = await _getBox();
    return box.values.toList().reversed.toList();
  }

  /// Mark a specific transaction as synced
  static Future<void> markSynced(String transactionId) async {
    final box = await _getBox();
    final tx = box.get(transactionId);
    if (tx != null) {
      tx.synced = true;
      await tx.save();
    }
  }

  /// Delete synced transactions from local storage
  static Future<void> clearSynced() async {
    final box = await _getBox();
    final syncedKeys = box.values
        .where((tx) => tx.synced)
        .map((tx) => tx.transactionId)
        .toList();
    await box.deleteAll(syncedKeys);
  }

  /// Count of pending (unsynced) transactions
  static Future<int> pendingCount() async {
    final pending = await getPendingTransactions();
    return pending.length;
  }
}
