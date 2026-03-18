import 'package:hive/hive.dart';

part 'transaction.g.dart';

@HiveType(typeId: 0)
class Transaction extends HiveObject {
  @HiveField(0)
  late String transactionId;

  @HiveField(1)
  late double amount;

  @HiveField(2)
  late String paymentMethod; // 'bkash' | 'nagad'

  @HiveField(3)
  late String senderNumber;

  @HiveField(4)
  late DateTime time;

  @HiveField(5)
  late String apiKey;

  @HiveField(6)
  bool synced = false;

  Transaction({
    required this.transactionId,
    required this.amount,
    required this.paymentMethod,
    required this.senderNumber,
    required this.time,
    required this.apiKey,
    this.synced = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'transaction_id': transactionId,
      'amount': amount,
      'payment_method': paymentMethod,
      'sender_number': senderNumber,
      'time': time.toIso8601String(),
      'api_key': apiKey,
      'used': false,
    };
  }
}
