import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class ApiKeyService {
  static const _prefKey = 'api_key';

  /// Validate API key against Firestore:
  /// Collection: apikeys, document ID = the key, field: active == true
  static Future<bool> validateApiKey(String key) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('api_keys')
          .doc(key.trim())
          .get();

      if (!doc.exists) {
        debugPrint('API Key does not exist: ${key.trim()}');
        return false;
      }
      final data = doc.data();
      final isActive = data != null && data['active'] == true;
      if (!isActive) {
        debugPrint('API Key is inactive or data is null');
      }
      return isActive;
    } catch (e) {
      debugPrint('Firestore validation error: $e');
      return false;
    }
  }

  static Future<void> saveApiKey(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, key.trim());
  }

  static Future<String?> getSavedApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_prefKey);
  }

  static Future<void> clearApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefKey);
  }
}
