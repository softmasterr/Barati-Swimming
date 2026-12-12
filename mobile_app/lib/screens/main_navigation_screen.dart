import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/academy_provider.dart';
import '../services/nfc_service.dart';
import '../services/update_service.dart';
import '../widgets/checkin_result_sheet.dart';
import '../widgets/new_card_detected_dialog.dart';
import '../widgets/duplicate_scan_dialog.dart';
import '../widgets/changelog_dialog.dart';
import '../widgets/sync_queue_dialog.dart';
import '../widgets/pool_selection_dialog.dart';
import '../widgets/update_dialog.dart';
import 'scanner_screen.dart';
import 'athletes_screen.dart';
import 'coaches_screen.dart';
import 'accounting_screen.dart';
import 'sms_screen.dart';
import 'definitions_screen.dart';
import 'settings_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;
  static bool _hasPromptedPoolOnLaunch = false;
  static bool _hasCheckedForUpdate = false;

  @override
  void initState() {
    super.initState();
    _initGlobalNfcListener();

    // Check version changelog and prompt pool selection on startup
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final provider = context.read<AcademyProvider>();
      final prefs = await SharedPreferences.getInstance();
      final lastSeen = prefs.getString('last_seen_version') ?? '';
      final hideForever = prefs.getBool('hide_changelog_permanently') ?? false;

      if (!hideForever && lastSeen != provider.settings.appVersion && mounted) {
        await provider.markVersionSeen(provider.settings.appVersion);
        if (mounted) {
          ChangelogDialog.show(context, version: provider.settings.appVersion);
        }
      }
      if (!_hasPromptedPoolOnLaunch && mounted) {
        _hasPromptedPoolOnLaunch = true;
        PoolSelectionDialog.show(context);
      }

      if (!_hasCheckedForUpdate && mounted) {
        _hasCheckedForUpdate = true;
        final updateInfo = await UpdateService.checkForUpdate(provider.settings.appVersion);
        if (updateInfo != null && mounted) {
          UpdateDialog.show(context, updateInfo);
        }
      }
    });
  }

  void _triggerGlobalScan(String uid, {bool bypassCooldown = false}) async {
    final provider = context.read<AcademyProvider>();
    final result = await provider.processCardScan(uid, bypassCooldown: bypassCooldown);
    if (mounted) {
      if (result['status'] == 'unassigned') {
        NewCardDetectedDialog.show(context, result['cardUid'] ?? uid);
      } else if (result['status'] == 'cooldown_warning') {
        DuplicateScanDialog.show(
          context,
          athlete: result['athlete'],
          minutesAgo: result['minutesAgo'],
          lastTime: result['lastTime'],
          onConfirm: () => _triggerGlobalScan(uid, bypassCooldown: true),
        );
      } else {
        CheckinResultSheet.show(context, result);
      }
    }
  }

  void _initGlobalNfcListener() {
    // Global Foreground NFC Dispatch: Listens for card taps across all screens!
    NfcService.instance.startListening((uid) async {
      _triggerGlobalScan(uid);
    });
  }

  @override
  void dispose() {
    NfcService.instance.stopListening();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AcademyProvider>();
    final isOffline = provider.isOfflineMode;
    final queueCount = provider.syncQueue.length;
    final isHeadCoach = provider.isHeadCoach;
    final user = provider.currentUser;

    // Define tabs dynamically based on user role
    final List<Widget> screens = isHeadCoach
        ? const [
            ScannerScreen(),
            AthletesScreen(),
            CoachesScreen(),
            AccountingScreen(),
            SmsScreen(),
          ]
        : const [
            ScannerScreen(),
            AthletesScreen(),
            SmsScreen(),
          ];

    final List<BottomNavigationBarItem> navItems = isHeadCoach
        ? const [
            BottomNavigationBarItem(icon: Icon(Icons.nfc_rounded), label: 'گیت تردد'),
            BottomNavigationBarItem(icon: Icon(Icons.people_alt_rounded), label: 'ورزشکاران'),
            BottomNavigationBarItem(icon: Icon(Icons.sports_rounded), label: 'مربیان'),
            BottomNavigationBarItem(icon: Icon(Icons.account_balance_wallet_rounded), label: 'حسابداری'),
            BottomNavigationBarItem(icon: Icon(Icons.sms_rounded), label: 'پیامک‌ها'),
          ]
        : const [
            BottomNavigationBarItem(icon: Icon(Icons.nfc_rounded), label: 'گیت تردد'),
            BottomNavigationBarItem(icon: Icon(Icons.people_alt_rounded), label: 'ورزشکاران من'),
            BottomNavigationBarItem(icon: Icon(Icons.sms_rounded), label: 'پیامک‌ها'),
          ];

    // Safety index check if role switched
    if (_currentIndex >= screens.length) {
      _currentIndex = 0;
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: const Color(0xFF0F172A),
          elevation: 2,
          titleSpacing: 8,
          title: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF0284C7), Color(0xFF38BDF8)]),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.pool_rounded, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            provider.settings.academyName,
                            style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (provider.settings.isDemoMode) ...[
                          const SizedBox(width: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(
                              color: Colors.amber.withOpacity(0.25),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: Colors.amber, width: 0.8),
                            ),
                            child: const Text('آزمایشی', style: TextStyle(color: Colors.amber, fontSize: 8.5, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ],
                    ),
                    Text(
                      user != null ? '${user.displayName} (${user.roleLabel})' : 'سامانه هوشمند تردد و حسابداری',
                      style: const TextStyle(color: Color(0xFF7DD3FC), fontSize: 10),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            // Definitions Button (Only visible to Head Coach)
            if (isHeadCoach)
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
                icon: const Icon(Icons.category_rounded, color: Color(0xFF7DD3FC), size: 21),
                tooltip: 'تعاریف پایه',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const DefinitionsScreen()),
                  );
                },
              ),

            // Settings Button
            IconButton(
              icon: const Icon(Icons.settings_rounded, color: Colors.white, size: 21),
              tooltip: 'تنظیمات سامانه',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                );
              },
            ),

            // Offline/Online Toggle Button
            ActionChip(
              visualDensity: VisualDensity.compact,
              avatar: Icon(
                isOffline ? Icons.wifi_off_rounded : Icons.wifi_rounded,
                color: isOffline ? Colors.red : Colors.green,
                size: 13,
              ),
              label: Text(
                isOffline ? 'آفلاین' : 'آنلاین',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: isOffline ? Colors.red : Colors.green,
                ),
              ),
              backgroundColor: isOffline ? const Color(0xFFFEE2E2) : const Color(0xFFDCFCE7),
              onPressed: () => provider.toggleOfflineMode(),
            ),
            const SizedBox(width: 4),

            // Sync Queue Badge Button
            Stack(
              alignment: Alignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.sync_rounded, color: Colors.white, size: 22),
                  tooltip: 'صف آفلاین',
                  onPressed: () => SyncQueueDialog.show(context),
                ),
                if (queueCount > 0)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.amber,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$queueCount',
                        style: const TextStyle(color: Colors.black, fontSize: 9, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 4),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(38),
            child: InkWell(
              onTap: () => PoolSelectionDialog.show(context),
              child: Container(
                height: 38,
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: const BoxDecoration(
                  color: Color(0xFF1E293B),
                  border: Border(
                    top: BorderSide(color: Color(0xFF334155), width: 0.8),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.pool_rounded, color: Color(0xFF38BDF8), size: 15),
                    const SizedBox(width: 6),
                    const Text(
                      'استخر فعال:',
                      style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        provider.activePoolName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0284C7).withOpacity(0.25),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFF38BDF8), width: 0.7),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'تغییر استخر',
                            style: TextStyle(color: Color(0xFF7DD3FC), fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                          SizedBox(width: 2),
                          Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF7DD3FC), size: 14),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),

        // Body
        body: IndexedStack(
          index: _currentIndex,
          children: screens,
        ),

        // Bottom Navigation Bar
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) {
            setState(() => _currentIndex = index);
            context.read<AcademyProvider>().refreshFromDb();
          },
          type: BottomNavigationBarType.fixed,
          selectedItemColor: const Color(0xFF0284C7),
          unselectedItemColor: Colors.grey[500],
          selectedFontSize: 10.5,
          unselectedFontSize: 9.5,
          iconSize: 21,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold),
          items: navItems,
        ),
      ),
    );
  }
}
