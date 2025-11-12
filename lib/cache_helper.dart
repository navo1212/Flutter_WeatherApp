import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class CacheHelper {
  Future<void> saveWeather(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setString('cachedWeather', json.encode(data));
    prefs.setString('lastUpdate', DateTime.now().toString());
  }

  Future<Map<String, dynamic>?> getCachedWeather() async {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString('cachedWeather');
    if (cached != null) {
      final data = json.decode(cached);
      data['cached'] = true;
      data['lastUpdate'] = prefs.getString('lastUpdate');
      return data;
    }
    return null;
  }
}
