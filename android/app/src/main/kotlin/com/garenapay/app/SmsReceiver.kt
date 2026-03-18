package com.garenapay.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.provider.Telephony
import android.content.SharedPreferences
import android.util.Log

class SmsReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Telephony.Sms.Intents.SMS_RECEIVED_ACTION) {
            val messages = Telephony.Sms.Intents.getMessagesFromIntent(intent)
            var fullBody = ""
            var sender = ""
            var timestamp = 0L

            for (sms in messages) {
                fullBody += sms.messageBody ?: ""
                if (sender.isEmpty()) {
                    sender = sms.originatingAddress ?: ""
                }
                if (timestamp == 0L) {
                    timestamp = sms.timestampMillis
                }
            }

            Log.d("SmsReceiver", "Received SMS from $sender")

            val lowerBody = fullBody.lowercase()
            val lowerSender = sender.lowercase()

            val isBkash = lowerSender.contains("bkash") || lowerBody.contains("bkash")
            val isNagad = lowerSender.contains("nagad") || lowerBody.contains("nagad")
            val isPayment = lowerBody.contains("trxid") || lowerBody.contains("txnid")

            if (isBkash || isNagad || (isPayment && (lowerBody.contains("received") || lowerBody.contains("cash in")))) {
                saveToPreferences(context, sender, fullBody, timestamp)
            }
        }
    }

    private fun saveToPreferences(context: Context, sender: String, body: String, timestamp: Long) {
        // Use the exact file name that flutter's shared_preferences expects: FlutterSharedPreferences
        val prefs: SharedPreferences = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        
        // Grab existing pending SMS list from Flutter's shared preferences using flutter. prefix
        val pendingStr = prefs.getString("flutter.pending_native_sms", "[]") ?: "[]"
        
        // Sanitize body to avoid JSON breaking
        val safeBody = body.replace("\\", "\\\\").replace("\"", "\\\"").replace("\n", " ")
        val newSmsJson = "{\"sender\": \"$sender\", \"body\": \"$safeBody\", \"timestamp\": $timestamp}"
        
        val updatedStr = if (pendingStr == "[]" || pendingStr.isBlank()) {
            "[$newSmsJson]"
        } else {
            pendingStr.dropLast(1) + ",$newSmsJson]"
        }
        
        prefs.edit().putString("flutter.pending_native_sms", updatedStr).apply()
        Log.d("SmsReceiver", "Saved SMS to SharedPreferences.")
        
        // Broadcast to Flutter if it is open
        val broadcast = Intent("com.garenapay.app.NEW_SMS")
        context.sendBroadcast(broadcast)
    }
}
