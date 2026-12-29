// lib/providers/auth_provider.dart
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../data/database.dart';

class AuthProvider extends ChangeNotifier {
  final AppDatabase _db = AppDatabase();

  bool _loggedIn = false;
  String _name = '';
  String _photo = '';

  bool get loggedIn => _loggedIn;
  String get name => _name;
  String get photo => _photo;

  ImageProvider? get photoProvider {
    if (_photo.isEmpty) return null;
    if (kIsWeb) return NetworkImage(_photo);
    return FileImage(File(_photo));
  }

  Future<void> load() async {
    _loggedIn = await _db.getSetting<bool>('auth_logged_in', false);
    _name = await _db.getSetting<String>('auth_name', '');
    _photo = await _db.getSetting<String>('auth_photo', '');
    notifyListeners();
  }

  Future<void> login(String name, {String photo = ''}) async {
    _name = name;
    _photo = photo;
    _loggedIn = true;
    await _db.setSetting('auth_logged_in', true);
    await _db.setSetting('auth_name', name);
    await _db.setSetting('auth_photo', photo);
    await _db.setSetting('name', name);
    notifyListeners();
  }

  Future<void> skip() async {
    _loggedIn = true;
    _name = '';
    await _db.setSetting('auth_logged_in', true);
    notifyListeners();
  }

  Future<void> setName(String name) async {
    _name = name;
    await _db.setSetting('auth_name', name);
    await _db.setSetting('name', name);
    notifyListeners();
  }

  Future<void> setPhoto(String photo) async {
    _photo = photo;
    await _db.setSetting('auth_photo', photo);
    notifyListeners();
  }

  Future<void> logout() async {
    _loggedIn = false;
    _name = '';
    _photo = '';
    await _db.setSetting('auth_logged_in', false);
    await _db.setSetting('auth_name', '');
    await _db.setSetting('auth_photo', '');
    await _db.setSetting('name', '');
    notifyListeners();
  }
}