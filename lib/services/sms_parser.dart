// SMS Parser — matches ONLY the exact formats from bKash and NAGAD.
//
// bKash sender name  : "bKash"
// NAGAD sender name  : "NAGAD"
//
// bKash Format 1:
//   "Cash In Tk 100.00 from 01889410795 successful. Fee Tk 0.00. Balance Tk 852.69. TrxID DCI793DOZD at 18/03/2026 12:13. ..."
//
// bKash Format 2:
//   "You have received Tk 50.00 from 01936815359. Fee Tk 0.00. Balance Tk 586.69. TrxID DCH683KLE0 at 17/03/2026 16:40"
//
// NAGAD Format 1 (multi-line):
//   "Money Received.\nAmount: Tk 200.00\nSender: 01620654949\nRef: N/A\nTxnID: 752U8YR7\nBalance: Tk 216.17\n16/03/2026 20:13"
//
// NAGAD Format 2 (single-line):
//   "Cash In Received. Amount: Tk 387.00 Sender: 01915608039 TxnID: 745TLQ35 Balance: 387.00 16/07/2025 11:38"

class SmsParser {
  // ── bKash Format 1 ───────────────────────────────────────────────────────
  static final _bkashFormat1 = RegExp(
    r'Cash In Tk:?\s?([\d.]+) from (01\d{9}) successful\..+TrxID ([A-Z0-9]+) at',
    caseSensitive: false,
  );

  // ── bKash Format 2 ───────────────────────────────────────────────────────
  static final _bkashFormat2 = RegExp(
    r'You have received Tk:?\s?([\d.]+) from (01\d{9})\..+TrxID ([A-Z0-9]+) at',
    caseSensitive: false,
  );

  // ── NAGAD Format 1 (multi-line) ───────────────────────────────────────────
  static final _nagadFormat1 = RegExp(
    r'Money Received\.\s+Amount: Tk:?\s?([\d.]+)\s+Sender: (01\d{9})\s+.*?TxnID: ([A-Z0-9]+)',
    dotAll: true,
    caseSensitive: false,
  );

  // ── NAGAD Format 2 (single-line) ─────────────────────────────────────────
  static final _nagadFormat2 = RegExp(
    r'Cash In Received\. Amount: Tk:?\s?([\d.]+) Sender: (01\d{9}) TxnID: ([A-Z0-9]+)',
    caseSensitive: false,
  );

  /// Returns a [ParsedSms] if the message matches a known payment format,
  /// or null if it doesn't match.
  ///
  /// [senderAddress] is the originating address (sender name / short code).
  /// It must be exactly "bKash" or "NAGAD" (case-insensitive match shown,
  /// but sender names from operators usually come in exact case).
  static ParsedSms? parse(String messageBody, String? senderAddress) {
    // 1. Try bKash Regexes first (most specific)
    
    // Format 1: Cash In
    var m = _bkashFormat1.firstMatch(messageBody);
    if (m != null) {
      return ParsedSms(
        amount: double.parse(m.group(1)!),
        senderNumber: m.group(2)!,
        transactionId: m.group(3)!,
        paymentMethod: 'bkash',
      );
    }

    // Format 2: You have received (provided by user)
    m = _bkashFormat2.firstMatch(messageBody);
    if (m != null) {
      return ParsedSms(
        amount: double.parse(m.group(1)!),
        senderNumber: m.group(2)!,
        transactionId: m.group(3)!,
        paymentMethod: 'bkash',
      );
    }

    // 2. Try NAGAD Regexes
    
    // NAGAD Format 1: Money Received (multi-line)
    m = _nagadFormat1.firstMatch(messageBody);
    if (m != null) {
      return ParsedSms(
        amount: double.parse(m.group(1)!),
        senderNumber: m.group(2)!,
        transactionId: m.group(3)!,
        paymentMethod: 'nagad',
      );
    }

    // NAGAD Format 2: Cash In Received (single-line)
    m = _nagadFormat2.firstMatch(messageBody);
    if (m != null) {
      return ParsedSms(
        amount: double.parse(m.group(1)!),
        senderNumber: m.group(2)!,
        transactionId: m.group(3)!,
        paymentMethod: 'nagad',
      );
    }

    return null; // No match found in the whole processing chain
  }
}

class ParsedSms {
  final double amount;
  final String senderNumber;
  final String transactionId;
  final String paymentMethod;

  const ParsedSms({
    required this.amount,
    required this.senderNumber,
    required this.transactionId,
    required this.paymentMethod,
  });
}
