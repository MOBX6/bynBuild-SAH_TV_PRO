import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _envUrl = String.fromEnvironment('SUPABASE_URL');
const _envKey = String.fromEnvironment('SUPABASE_ANON_KEY');

class Cfg {
  static late SharedPreferences prefs;
  static bool _connected = false;

  static Future<void> load() async {
    prefs = await SharedPreferences.getInstance();
  }

  static String get url =>
      _envUrl.isNotEmpty ? _envUrl : (prefs.getString('sb_url') ?? '');
  static String get key =>
      _envKey.isNotEmpty ? _envKey : (prefs.getString('sb_key') ?? '');
  static bool get ready => url.isNotEmpty && key.isNotEmpty;

  static Future<void> save(String u, String k) async {
    await prefs.setString('sb_url', u.trim());
    await prefs.setString('sb_key', k.trim());
  }

  static Future<void> clear() async {
    await prefs.remove('sb_url');
    await prefs.remove('sb_key');
  }

  static Future<bool> connect() async {
    if (_connected) return true;
    if (!ready) return false;
    try {
      await Supabase.initialize(url: url, anonKey: key);
      _connected = true;
      return true;
    } catch (_) {
      return false;
    }
  }
}
