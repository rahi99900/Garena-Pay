import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../models/transaction.dart';
import '../services/sms_service.dart';
import '../services/storage_service.dart';
import '../services/sync_service.dart';
import '../services/api_key_service.dart';
import 'api_key_screen.dart';
import 'dart:async';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Transaction> _transactions = [];
  int _pendingCount = 0;
  bool _isOnline = false;
  bool _isSmsActive = false;
  bool _syncing = false;
  String? _statusMessage;
  bool _statusSuccess = true;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await _startSmsListening();
    await _refreshData();
    _listenConnectivity();

    SyncService.startListening(
      onResult: (message, isSuccess) {
        if (mounted) {
          setState(() {
            _statusMessage = message;
            _statusSuccess = isSuccess;
          });
          _refreshData();
          Future.delayed(const Duration(seconds: 4), () {
            if (mounted) setState(() => _statusMessage = null);
          });
        }
      },
    );
  }

  void _listenConnectivity() {
    _connectivitySub = Connectivity().onConnectivityChanged.listen(
      (List<ConnectivityResult> results) async {
        final online = results.any((r) => r != ConnectivityResult.none);
        if (mounted) setState(() => _isOnline = online);
      },
    );
    // Check current
    Connectivity().checkConnectivity().then((results) {
      if (mounted) {
        setState(
          () => _isOnline = results.any((r) => r != ConnectivityResult.none),
        );
      }
    });
  }

  Future<void> _startSmsListening() async {
    final hasPerms = await SmsService.hasPermissions();
    await SmsService.startListening(
      onTransactionReceived: (tx, synced) {
        if (mounted) {
          setState(() {
            _statusMessage = synced
                ? 'Transaction synced: ${tx.transactionId}'
                : 'Transaction saved offline: ${tx.transactionId}';
            _statusSuccess = synced;
          });
          _refreshData();
          Future.delayed(const Duration(seconds: 4), () {
            if (mounted) setState(() => _statusMessage = null);
          });
        }
      },
    );
    if (mounted) setState(() => _isSmsActive = hasPerms || SmsService.isListening);
  }

  Future<void> _refreshData() async {
    final txns = await StorageService.getAllTransactions();
    final pending = await StorageService.pendingCount();
    if (mounted) {
      setState(() {
        _transactions = txns;
        _pendingCount = pending;
      });
    }
  }

  Future<void> _manualSync() async {
    setState(() {
      _syncing = true;
      _statusMessage = null;
    });
    final result = await SyncService.manualSync();
    await _refreshData();
    if (mounted) {
      setState(() {
        _syncing = false;
        _statusMessage = result.message;
        _statusSuccess = result.success;
      });
      Future.delayed(const Duration(seconds: 4), () {
        if (mounted) setState(() => _statusMessage = null);
      });
    }
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF151929),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Change API Key?',
          style: GoogleFonts.outfit(color: Colors.white),
        ),
        content: Text(
          'This will log you out. Unsynced transactions will remain locally.',
          style: GoogleFonts.outfit(color: Colors.white60),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: GoogleFonts.outfit(color: Colors.white54)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Logout', style: GoogleFonts.outfit(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      SmsService.stopListening();
      SyncService.stopListening();
      await ApiKeyService.clearApiKey();
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const ApiKeyScreen()),
        );
      }
    }
  }

  @override
  void dispose() {
    _connectivitySub?.cancel();
    SyncService.stopListening();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildStatusRow(),
            if (_statusMessage != null) _buildStatusBanner(),
            Expanded(child: _buildTransactionList()),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF6C63FF), Color(0xFF3ECFCF)],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(
                'assets/logo.png',
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Garena Pay',
                  style: GoogleFonts.outfit(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                Text(
                  'SMS Payment Reader',
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    color: Colors.white38,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _logout,
            icon: const Icon(Icons.logout_rounded, color: Colors.white38),
            tooltip: 'Change API Key',
          ),
        ],
      ),
    );
  }

  Widget _buildStatusRow() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      child: Row(
        children: [
          // Online/Offline indicator
          _StatusChip(
            icon: _isOnline ? Icons.wifi_rounded : Icons.wifi_off_rounded,
            label: _isOnline ? 'Online' : 'Offline',
            color: _isOnline ? const Color(0xFF3ECFCF) : Colors.orange,
          ),
          const SizedBox(width: 8),
          // SMS Status
          _StatusChip(
            icon: _isSmsActive
                ? Icons.sms_rounded
                : Icons.sms_failed_rounded,
            label: _isSmsActive ? 'SMS Active' : 'SMS Inactive',
            color: _isSmsActive
                ? const Color(0xFF3ECFCF)
                : Colors.redAccent,
          ),
          const Spacer(),
          // Pending count
          if (_pendingCount > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.orange.withOpacity(0.3)),
              ),
              child: Text(
                '$_pendingCount pending',
                style: GoogleFonts.outfit(
                  color: Colors.orange,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          const SizedBox(width: 8),
          // Sync button
          GestureDetector(
            onTap: _syncing ? null : _manualSync,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                gradient: _syncing
                    ? null
                    : const LinearGradient(
                        colors: [Color(0xFF6C63FF), Color(0xFF3ECFCF)],
                      ),
                color: _syncing ? const Color(0xFF1E2235) : null,
                borderRadius: BorderRadius.circular(10),
              ),
              child: _syncing
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white54,
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.sync_rounded,
                          color: Colors.white,
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Sync',
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBanner() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: _statusSuccess
            ? const Color(0xFF1A3A2A)
            : const Color(0xFF3A1A1A),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: _statusSuccess
              ? const Color(0xFF3ECFCF).withOpacity(0.4)
              : Colors.redAccent.withOpacity(0.4),
        ),
      ),
      child: Row(
        children: [
          Icon(
            _statusSuccess
                ? Icons.check_circle_rounded
                : Icons.error_rounded,
            color: _statusSuccess
                ? const Color(0xFF3ECFCF)
                : Colors.redAccent,
            size: 16,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _statusMessage!,
              style: GoogleFonts.outfit(
                color: Colors.white70,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionList() {
    if (_transactions.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.inbox_rounded,
              size: 64,
              color: Colors.white12,
            ),
            const SizedBox(height: 16),
            Text(
              'No transactions yet',
              style: GoogleFonts.outfit(
                color: Colors.white24,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Waiting for bKash or Nagad SMS...',
              style: GoogleFonts.outfit(
                color: Colors.white12,
                fontSize: 13,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
          child: Row(
            children: [
              Text(
                'Transactions',
                style: GoogleFonts.outfit(
                  color: Colors.white70,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF6C63FF).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${_transactions.length}',
                  style: GoogleFonts.outfit(
                    color: const Color(0xFF6C63FF),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: _refreshData,
                child: const Icon(
                  Icons.refresh_rounded,
                  color: Colors.white24,
                  size: 18,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            itemCount: _transactions.length,
            itemBuilder: (_, i) => _TransactionCard(tx: _transactions[i]),
          ),
        ),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _StatusChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 12),
          const SizedBox(width: 5),
          Text(
            label,
            style: GoogleFonts.outfit(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _TransactionCard extends StatelessWidget {
  final Transaction tx;
  const _TransactionCard({required this.tx});

  @override
  Widget build(BuildContext context) {
    final isBkash = tx.paymentMethod == 'bkash';
    final methodColor = isBkash ? const Color(0xFFE2136E) : const Color(0xFF00C181);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF151929),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: tx.synced
              ? Colors.white.withOpacity(0.06)
              : Colors.orange.withOpacity(0.25),
        ),
      ),
      child: Row(
        children: [
          // Payment method badge
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: methodColor.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                isBkash ? 'B' : 'N',
                style: GoogleFonts.outfit(
                  color: methodColor,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      isBkash ? 'bKash' : 'Nagad',
                      style: GoogleFonts.outfit(
                        color: methodColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: tx.synced
                            ? const Color(0xFF3ECFCF).withOpacity(0.1)
                            : Colors.orange.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        tx.synced ? 'Synced' : 'Pending',
                        style: GoogleFonts.outfit(
                          color: tx.synced
                              ? const Color(0xFF3ECFCF)
                              : Colors.orange,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  tx.senderNumber,
                  style: GoogleFonts.jetBrainsMono(
                    color: Colors.white38,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'TrxID: ${tx.transactionId}',
                  style: GoogleFonts.jetBrainsMono(
                    color: Colors.white24,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '৳ ${tx.amount.toStringAsFixed(0)}',
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _formatTime(tx.time),
                style: GoogleFonts.outfit(
                  color: Colors.white24,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final local = dt.toLocal();
    final h = local.hour.toString().padLeft(2, '0');
    final m = local.minute.toString().padLeft(2, '0');
    return '${local.day}/${local.month} $h:$m';
  }
}
