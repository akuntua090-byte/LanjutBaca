import 'package:shared_preferences/shared_preferences.dart';

abstract class PreferencesStorage {
  Future<List<String>> getSearchHistory();
  Future<void> addSearchQuery(String query);
  Future<void> clearSearchHistory();

  Future<bool> getIsGridView();
  Future<void> setIsGridView(bool value);

  Future<String> getDefaultStatusFilter();
  Future<void> setDefaultStatusFilter(String statusValue);

  Future<String> getThemePreference();
  Future<void> setThemePreference(String value);

  Future<String> getTextSizePreference();
  Future<void> setTextSizePreference(String value);

  Future<bool> getSaveSearchHistory();
  Future<void> setSaveSearchHistory(bool value);

  Future<bool> getReadingReminderEnabled();
  Future<void> setReadingReminderEnabled(bool value);

  Future<bool> getNotificationOnboardingSeen();
  Future<void> setNotificationOnboardingSeen(bool value);

  Future<List<String>> getSavedEmails();
  Future<void> addSavedEmail(String email);
  Future<void> removeSavedEmail(String email);
}

class SharedPreferencesStorage implements PreferencesStorage {
  static const _searchHistoryKey = 'riwayat_pencarian';
  static const _isGridViewKey = 'tata_letak_katalog';
  static const _defaultStatusFilterKey = 'rak_terakhir';
  static const _themeKey = 'tema';
  static const _textSizeKey = 'ukuran_teks';
  static const _saveHistoryKey = 'simpan_riwayat';
  static const _readingReminderKey = 'pengingat_baca';
  static const _notifOnboardingSeenKey = 'notif_onboarding_seen';
  static const _savedEmailsKey = 'saved_login_emails';
  static const _maxHistoryItems = 18;
  static const _maxSavedEmails = 5;

  @override
  Future<List<String>> getSearchHistory() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_searchHistoryKey) ??
        prefs.getStringList('bk_search_history') ??
        <String>[];
  }

  @override
  Future<void> addSearchQuery(String query) async {
    final cleaned = query.trim();
    if (cleaned.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final existing = await getSearchHistory();
    final updated = <String>[
      cleaned,
      ...existing.where((q) => q.toLowerCase() != cleaned.toLowerCase()),
    ].take(_maxHistoryItems).toList();

    await prefs.setStringList(_searchHistoryKey, updated);
  }

  @override
  Future<void> clearSearchHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_searchHistoryKey);
    await prefs.remove('bk_search_history');
  }

  @override
  Future<bool> getIsGridView() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_isGridViewKey);
    if (raw != null) return raw == 'petak';
    return prefs.getBool('bk_is_grid_view') ?? false;
  }

  @override
  Future<void> setIsGridView(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_isGridViewKey, value ? 'petak' : 'daftar');
  }

  @override
  Future<String> getDefaultStatusFilter() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_defaultStatusFilterKey) ??
        prefs.getString('bk_default_status_filter') ??
        'reading';
  }

  @override
  Future<void> setDefaultStatusFilter(String statusValue) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_defaultStatusFilterKey, statusValue);
  }

  @override
  Future<String> getThemePreference() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_themeKey) ?? 'terang';
  }

  @override
  Future<void> setThemePreference(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, value);
  }

  @override
  Future<String> getTextSizePreference() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_textSizeKey) ?? 'sedang';
  }

  @override
  Future<void> setTextSizePreference(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_textSizeKey, value);
  }

  @override
  Future<bool> getSaveSearchHistory() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_saveHistoryKey) ?? true;
  }

  @override
  Future<void> setSaveSearchHistory(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_saveHistoryKey, value);
  }

  @override
  Future<bool> getReadingReminderEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_readingReminderKey) ?? true;
  }

  @override
  Future<void> setReadingReminderEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_readingReminderKey, value);
  }

  @override
  Future<bool> getNotificationOnboardingSeen() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_notifOnboardingSeenKey) ?? false;
  }

  @override
  Future<void> setNotificationOnboardingSeen(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_notifOnboardingSeenKey, value);
  }

  @override
  Future<List<String>> getSavedEmails() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_savedEmailsKey) ?? <String>[];
  }

  @override
  Future<void> addSavedEmail(String email) async {
    final cleaned = email.trim();
    if (cleaned.isEmpty || !cleaned.contains('@')) return;
    final prefs = await SharedPreferences.getInstance();
    final existing = await getSavedEmails();
    final updated = <String>[
      cleaned,
      ...existing.where((e) => e.toLowerCase() != cleaned.toLowerCase()),
    ].take(_maxSavedEmails).toList();
    await prefs.setStringList(_savedEmailsKey, updated);
  }

  @override
  Future<void> removeSavedEmail(String email) async {
    final prefs = await SharedPreferences.getInstance();
    final existing = await getSavedEmails();
    final updated = existing
        .where((e) => e.toLowerCase() != email.trim().toLowerCase())
        .toList();
    await prefs.setStringList(_savedEmailsKey, updated);
  }
}
