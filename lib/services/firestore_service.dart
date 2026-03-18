import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/transaction.dart' as model;

class FirestoreService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Upload a single transaction to Firestore payments collection
  static Future<bool> syncTransaction(model.Transaction tx) async {
    try {
      await _db
          .collection('payments')
          .doc(tx.transactionId)
          .set(tx.toMap(), SetOptions(merge: true));
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Upload multiple transactions; returns count of successful syncs
  static Future<int> syncAll(List<model.Transaction> transactions) async {
    int successCount = 0;
    for (final tx in transactions) {
      final ok = await syncTransaction(tx);
      if (ok) successCount++;
    }
    return successCount;
  }
}
