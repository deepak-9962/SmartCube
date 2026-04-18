import 'package:flutter/material.dart';
import 'package:device_apps/device_apps.dart';
import '../services/app_blocking_service.dart';
import '../services/database_service.dart';
import '../models/blocked_app.dart';

class BlocklistScreen extends StatefulWidget {
  const BlocklistScreen({super.key});

  @override
  State<BlocklistScreen> createState() => _BlocklistScreenState();
}

class _BlocklistScreenState extends State<BlocklistScreen> {
  List<Application> _allApps = [];
  Set<String> _blockedPackages = {};
  bool _loading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadApps();
  }

  Future<void> _loadApps() async {
    setState(() => _loading = true);

    try {
      // Get all installed apps
      final apps = await DeviceApps.getInstalledApplications(
        includeAppIcons: true,
        includeSystemApps: false,
        onlyAppsWithLaunchIntent: true,
      );

      // Get blocked apps from database
      final blockedApps = await DatabaseService.instance.getBlockedApps();
      final blockedSet = blockedApps.map((app) => app.packageName).toSet();

      setState(() {
        _allApps = apps;
        _blockedPackages = blockedSet;
        _loading = false;
      });
    } catch (e) {
      debugPrint('Error loading apps: $e');
      setState(() => _loading = false);
    }
  }

  Future<void> _toggleApp(Application app) async {
    final packageName = app.packageName;
    final appName = app.appName;

    if (_blockedPackages.contains(packageName)) {
      // Remove from blocklist
      await DatabaseService.instance.removeBlockedApp(packageName);
      await AppBlockingService.instance.syncBlockedPackages();
      setState(() {
        _blockedPackages.remove(packageName);
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$appName removed from blocklist')),
        );
      }
    } else {
      // Add to blocklist
      await DatabaseService.instance.addBlockedApp(
        BlockedApp(
          packageName: packageName,
          appName: appName,
          addedAt: DateTime.now(),
        ),
      );
      await AppBlockingService.instance.syncBlockedPackages();
      setState(() {
        _blockedPackages.add(packageName);
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$appName added to blocklist')),
        );
      }
    }
  }

  List<Application> get _filteredApps {
    if (_searchQuery.isEmpty) return _allApps;
    return _allApps.where((app) {
      return app.appName.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Block Apps'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: SearchBar(
              hintText: 'Search apps...',
              leading: const Icon(Icons.search),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
            ),
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Stats header
                Container(
                  padding: const EdgeInsets.all(16),
                  color: Theme.of(context).colorScheme.primaryContainer,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.block,
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${_blockedPackages.length} apps blocked',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onPrimaryContainer,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

                // Preset categories
                _buildPresetCategories(),

                // App list
                Expanded(
                  child: _filteredApps.isEmpty
                      ? const Center(child: Text('No apps found'))
                      : ListView.builder(
                          itemCount: _filteredApps.length,
                          itemBuilder: (context, index) {
                            final app = _filteredApps[index];
                            final isBlocked = _blockedPackages.contains(app.packageName);

                            return ListTile(
                              leading: app is ApplicationWithIcon
                                  ? Image.memory(app.icon, width: 40, height: 40)
                                  : const Icon(Icons.apps),
                              title: Text(app.appName),
                              subtitle: Text(
                                app.packageName,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              trailing: Switch(
                                value: isBlocked,
                                onChanged: (_) => _toggleApp(app),
                              ),
                              onTap: () => _toggleApp(app),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }

  Widget _buildPresetCategories() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          _buildPresetChip('Social Media', [
            'com.instagram.android',
            'com.facebook.katana',
            'com.twitter.android',
            'com.snapchat.android',
            'com.zhiliaoapp.musically', // TikTok
          ]),
          const SizedBox(width: 8),
          _buildPresetChip('Entertainment', [
            'com.google.android.youtube',
            'com.netflix.mediaclient',
            'in.startv.hotstar',
            'com.amazon.avod.thirdpartyclient',
          ]),
          const SizedBox(width: 8),
          _buildPresetChip('Games', [
            'com.pubg.imobile',
            'com.supercell.clashofclans',
            'com.kiloo.subwaysurf',
            'com.supercell.clashroyale',
          ]),
          const SizedBox(width: 8),
          _buildPresetChip('Shopping', [
            'in.amazon.mShop.android.shopping',
            'com.flipkart.android',
            'com.myntra.android',
          ]),
        ],
      ),
    );
  }

  Widget _buildPresetChip(String label, List<String> packages) {
    return ActionChip(
      avatar: const Icon(Icons.add, size: 18),
      label: Text(label),
      onPressed: () async {
        int addedCount = 0;
        for (final packageName in packages) {
          final matchingApps =
              _allApps.where((a) => a.packageName == packageName);
          if (matchingApps.isEmpty || _blockedPackages.contains(packageName)) {
            continue;
          }

          final app = matchingApps.first;
          await DatabaseService.instance.addBlockedApp(
            BlockedApp(
              packageName: packageName,
              appName: app.appName,
              addedAt: DateTime.now(),
            ),
          );
          _blockedPackages.add(packageName);
          addedCount++;
        }
        await AppBlockingService.instance.syncBlockedPackages();
        setState(() {});
        if (mounted && addedCount > 0) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Added $addedCount $label apps')),
          );
        }
      },
    );
  }
}
