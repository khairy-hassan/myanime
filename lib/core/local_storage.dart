import 'package:shared_preferences/shared_preferences.dart';

/// Opens SharedPreferences once, before runApp, so the router can read
/// "who is logged in" synchronously in its redirect.
class LocalStorage {
  LocalStorage._();

  static late final SharedPreferences prefs;

  static Future<void> init() async {
    prefs = await SharedPreferences.getInstance();
  }
}
