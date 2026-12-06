import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Keeps the last burnout result on the phone so the dashboard can show a cached
/// risk level when the API is down (NFR Reliability, TC-07).
class LocalCache {
  static const _riskKey = 'last_risk';

  static Future<void> saveRisk(Map<String, dynamic>? risk) async {
    if (risk == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_riskKey, jsonEncode(risk));
    } catch (_) {}
  }

  static Future<Map<String, dynamic>?> loadRisk() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_riskKey);
      return raw == null ? null : jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}
