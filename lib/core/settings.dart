import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_theme.dart';

/// Pengaturan yang disimpan di perangkat. Milik bersama semua fitur.
class Settings extends ChangeNotifier {
  Settings._(this._prefs);

  final SharedPreferences _prefs;

  static const _styleKey = 'app.style';
  static const _photoFolderKey = 'photo.folder';
  static const _musicFolderKey = 'music.folder';

  static Future<Settings> load() async =>
      Settings._(await SharedPreferences.getInstance());

  AppStyle get style => _prefs.getString(_styleKey) == AppStyle.glass.name
      ? AppStyle.glass
      : AppStyle.classic;

  Future<void> setStyle(AppStyle value) async {
    await _prefs.setString(_styleKey, value.name);
    notifyListeners();
  }

  String? get photoFolder => _prefs.getString(_photoFolderKey);

  Future<void> setPhotoFolder(String path) async {
    await _prefs.setString(_photoFolderKey, path);
    notifyListeners();
  }

  String? get musicFolder => _prefs.getString(_musicFolderKey);

  Future<void> setMusicFolder(String path) async {
    await _prefs.setString(_musicFolderKey, path);
    notifyListeners();
  }
}
