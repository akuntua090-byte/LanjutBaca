import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/reading_entry.dart';
import '../state/auth_state.dart';
import '../state/reading_list_state.dart';
import '../theme/app_theme.dart';
import '../widgets/floating_bottom_nav.dart';
import 'catalog_page.dart';
import 'profile_page.dart';
import 'reading_list_page.dart';

/// Main 3-tab shell: Katalog | Daftar bacaan | Profil
/// Floating bottom navigation bar for LanjutBaca.
class MainShellPage extends StatefulWidget {
  const MainShellPage({super.key});

  @override
  State<MainShellPage> createState() => _MainShellPageState();
}

class _MainShellPageState extends State<MainShellPage> {
  int _selectedIndex = 0;

  void _selectTab(int index) {
    setState(() => _selectedIndex = index);
  }

  void _openReadingShelf(ReadingStatus shelf) {
    context.read<ReadingListState>().setShelf(shelf);
    setState(() => _selectedIndex = 1);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final lastNotification = context.select<AuthState, dynamic>(
      (s) => s.lastNotification,
    );

    final pages = <Widget>[
      CatalogPage(
        onOpenReadingShelf: _openReadingShelf,
        onOpenProfile: () => _selectTab(2),
      ),
      ReadingListPage(
        onOpenCatalog: () => _selectTab(0),
      ),
      ProfilePage(
        onOpenReadingShelf: _openReadingShelf,
      ),
    ];

    return Scaffold(
      extendBody: false,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            if (lastNotification != null)
              Container(
                margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: p.nilaSoft,
                  borderRadius: BorderRadius.circular(AppRadii.card),
                  border: Border.all(color: p.nilaBorder),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.notifications_active_outlined,
                      size: 18,
                      color: p.nila,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lastNotification.title as String,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: p.ink,
                            ),
                          ),
                          Text(
                            lastNotification.body as String,
                            style: TextStyle(
                              fontSize: 12,
                              color: p.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close_rounded, size: 18, color: p.ink),
                      onPressed: () =>
                          context.read<AuthState>().dismissNotification(),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: IndexedStack(
                index: _selectedIndex,
                children: pages,
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: FloatingBottomNav(
        currentIndex: _selectedIndex,
        onTap: _selectTab,
      ),
    );
  }
}
