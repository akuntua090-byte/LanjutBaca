// ignore_for_file: prefer_initializing_formals
import 'package:flutter/material.dart';

import '../storage/preferences_storage.dart';

enum AppThemeChoice {
  light('terang', 'Terang'),
  dark('gelap', 'Gelap'),
  system('sistem', 'Ikut sistem');

  const AppThemeChoice(this.value, this.label);
  final String value;
  final String label;

  ThemeMode get themeMode {
    switch (this) {
      case AppThemeChoice.light:
        return ThemeMode.light;
      case AppThemeChoice.dark:
        return ThemeMode.dark;
      case AppThemeChoice.system:
        return ThemeMode.system;
    }
  }

  static AppThemeChoice fromValue(String raw) {
    for (final item in AppThemeChoice.values) {
      if (item.value == raw) return item;
    }
    return AppThemeChoice.light;
  }
}

enum AppTextSizeChoice {
  small('kecil', 'Kecil', 0.90),
  medium('sedang', 'Sedang', 1.00),
  large('besar', 'Besar', 1.14);

  const AppTextSizeChoice(this.value, this.label, this.scaleFactor);
  final String value;
  final String label;
  final double scaleFactor;

  static AppTextSizeChoice fromValue(String raw) {
    for (final item in AppTextSizeChoice.values) {
      if (item.value == raw) return item;
    }
    return AppTextSizeChoice.medium;
  }
}

class PreferencesState extends ChangeNotifier {
  PreferencesState({required PreferencesStorage storage}) : _storage = storage;

  final PreferencesStorage _storage;

  AppThemeChoice _themeChoice = AppThemeChoice.light;
  AppTextSizeChoice _textSizeChoice = AppTextSizeChoice.medium;
  bool _isGridView = false;
  bool _saveSearchHistory = true;
  bool _readingReminderEnabled = true;
  bool _notificationPermissionGranted = false;
  bool _notificationOnboardingSeen = false;
  List<String> _savedEmails = <String>[];
  bool _initialized = false;

  AppThemeChoice get themeChoice => _themeChoice;
  ThemeMode get themeMode => _themeChoice.themeMode;
  AppTextSizeChoice get textSizeChoice => _textSizeChoice;
  double get textScaleFactor => _textSizeChoice.scaleFactor;
  bool get isGridView => _isGridView;
  bool get saveSearchHistory => _saveSearchHistory;
  bool get readingReminderEnabled => _readingReminderEnabled;
  bool get notificationPermissionGranted => _notificationPermissionGranted;
  bool get notificationOnboardingSeen => _notificationOnboardingSeen;
  List<String> get savedEmails => List.unmodifiable(_savedEmails);
  bool get initialized => _initialized;

  Future<void> initialize() async {
    if (_initialized) return;
    _themeChoice = AppThemeChoice.fromValue(
      await _storage.getThemePreference(),
    );
    _textSizeChoice = AppTextSizeChoice.fromValue(
      await _storage.getTextSizePreference(),
    );
    _isGridView = await _storage.getIsGridView();
    _saveSearchHistory = await _storage.getSaveSearchHistory();
    _readingReminderEnabled = await _storage.getReadingReminderEnabled();
    _notificationOnboardingSeen = await _storage.getNotificationOnboardingSeen();
    _savedEmails = await _storage.getSavedEmails();
    _initialized = true;
    notifyListeners();
  }

  Future<void> setThemeChoice(AppThemeChoice choice) async {
    if (_themeChoice == choice) return;
    _themeChoice = choice;
    await _storage.setThemePreference(choice.value);
    notifyListeners();
  }

  Future<void> setTextSizeChoice(AppTextSizeChoice choice) async {
    if (_textSizeChoice == choice) return;
    _textSizeChoice = choice;
    await _storage.setTextSizePreference(choice.value);
    notifyListeners();
  }

  Future<void> setGridView(bool value) async {
    if (_isGridView == value) return;
    _isGridView = value;
    await _storage.setIsGridView(value);
    notifyListeners();
  }

  Future<void> setSaveSearchHistory(bool value) async {
    if (_saveSearchHistory == value) return;
    _saveSearchHistory = value;
    await _storage.setSaveSearchHistory(value);
    notifyListeners();
  }

  Future<void> setReadingReminderEnabled(bool value) async {
    if (_readingReminderEnabled == value) return;
    _readingReminderEnabled = value;
    await _storage.setReadingReminderEnabled(value);
    notifyListeners();
  }

  void setNotificationPermissionGranted(bool granted) {
    if (_notificationPermissionGranted == granted) return;
    _notificationPermissionGranted = granted;
    notifyListeners();
  }

  Future<void> markNotificationOnboardingSeen() async {
    if (_notificationOnboardingSeen) return;
    _notificationOnboardingSeen = true;
    await _storage.setNotificationOnboardingSeen(true);
    notifyListeners();
  }

  Future<void> addSavedEmail(String email) async {
    final cleaned = email.trim();
    if (cleaned.isEmpty || !cleaned.contains('@')) return;
    await _storage.addSavedEmail(cleaned);
    _savedEmails = await _storage.getSavedEmails();
    notifyListeners();
  }

  Future<void> removeSavedEmail(String email) async {
    await _storage.removeSavedEmail(email);
    _savedEmails = await _storage.getSavedEmails();
    notifyListeners();
  }
}
