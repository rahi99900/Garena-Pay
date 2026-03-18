
void main() {
  final messageBody = "You have received Tk 3.00 from 01753998971. Ref h. Fee Tk 0.00. Balance Tk 773.69. TrxID DCI49JE7Y6 at 18/03/2026 18:02";
  
  final _bkashFormat2 = RegExp(
    r'You have received Tk ([\d.]+) from (01\d{9})\..+TrxID ([A-Z0-9]+) at',
    caseSensitive: false,
  );

  final match = _bkashFormat2.firstMatch(messageBody);
  if (match != null) {
    print("MATCH SUCCESS");
    print("Amount: ${match.group(1)}");
    print("Sender: ${match.group(2)}");
    print("TrxID: ${match.group(3)}");
  } else {
    print("MATCH FAILED");
  }

  // Case sensitivity check
  final senderAddress = "bkash";
  if (senderAddress.toLowerCase() == 'bkash') {
    print("Sender Check Passed (Case-Insensitive)");
  }
}
