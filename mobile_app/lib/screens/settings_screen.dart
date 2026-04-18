import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/app_blocking_service.dart';
import '../services/ble_service.dart';
import '../services/database_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const String _repositoryUrl =
      String.fromEnvironment('FOCUS_CUBE_REPO_URL');

  bool _blockingEnabled = false;
  bool _serviceEnabled = false;
  bool _loadingBlockingState = true;

  @override
  void initState() {
    super.initState();
    _loadBlockingState();
  }

  Future<void> _loadBlockingState() async {
    final blockingEnabled = await AppBlockingService.instance.isBlockingEnabled();
    final serviceEnabled =
        await AppBlockingService.instance.isAccessibilityServiceEnabled();
    if (!mounted) return;
    setState(() {
      _blockingEnabled = blockingEnabled;
      _serviceEnabled = serviceEnabled;
      _loadingBlockingState = false;
    });
  }

  Future<void> _openRepository() async {
    final messenger = ScaffoldMessenger.maybeOf(context);

    if (_repositoryUrl.isEmpty) {
      messenger?.showSnackBar(
        const SnackBar(
          content: Text(
            'Repository URL is not configured. Set FOCUS_CUBE_REPO_URL using --dart-define.',
          ),
        ),
      );
      return;
    }

    final uri = Uri.tryParse(_repositoryUrl);
    if (uri == null) {
      messenger?.showSnackBar(
        const SnackBar(content: Text('Invalid repository URL configuration')),
      );
      return;
    }

    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      messenger?.showSnackBar(
        const SnackBar(content: Text('Could not open repository link')),
      );
    }
  }

  Future<void> _resetAllData(BleService bleService) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset all data?'),
        content: const Text(
          'This will clear blocked apps, session history, and disable active app blocking.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    final messenger = ScaffoldMessenger.maybeOf(context);

    await bleService.stopSession();
    await bleService.disconnect();
    await DatabaseService.instance.clearAllData();
    await AppBlockingService.instance.setBlockingEnabled(false);
    await AppBlockingService.instance.setSessionActive(false);
    await AppBlockingService.instance.syncBlockedPackages();

    await _loadBlockingState();
    if (!mounted) return;

    messenger?.showSnackBar(
      const SnackBar(content: Text('All app data has been reset')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bleService = context.watch<BleService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        children: [
          // Bluetooth section
          _buildSectionHeader(context, 'Bluetooth Connection'),
          ListTile(
            leading: Icon(
              bleService.isConnected
                  ? Icons.bluetooth_connected
                  : Icons.bluetooth_disabled,
              color: bleService.isConnected ? Colors.green : Colors.grey,
            ),
            title: Text(
              bleService.isConnected
                  ? 'Connected to ${bleService.connectedDevice?.platformName ?? "Focus Cube"}'
                  : 'Not connected',
            ),
            subtitle: Text(
              bleService.isScanning
                  ? 'Scanning...'
                  : 'Tap to connect',
            ),
            trailing: bleService.isConnected
                ? IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      bleService.disconnect();
                    },
                  )
                : null,
            onTap: bleService.isConnected || bleService.isScanning
                ? null
                : () {
                    bleService.startScanning();
                  },
          ),
          
          const Divider(),
          
          // App blocking section
          _buildSectionHeader(context, 'App Blocking'),
          SwitchListTile(
            secondary: const Icon(Icons.shield),
            title: const Text('Enable App Blocking'),
            subtitle: Text(
              _serviceEnabled
                  ? 'Blocks selected apps during active focus sessions'
                  : 'Enable Accessibility Service to start blocking apps',
            ),
            value: _blockingEnabled,
            onChanged: _loadingBlockingState
                ? null
                : (value) async {
                    final messenger = ScaffoldMessenger.maybeOf(context);

                    if (value) {
                      await AppBlockingService.instance.syncBlockedPackages();
                      final serviceEnabled = await AppBlockingService
                          .instance
                          .isAccessibilityServiceEnabled();
                      if (!serviceEnabled) {
                        if (!mounted) return;
                        messenger?.showSnackBar(
                          SnackBar(
                            content: const Text(
                              'Please enable Accessibility Service in Android settings',
                            ),
                            action: SnackBarAction(
                              label: 'Open Settings',
                              onPressed: () async {
                                await AppBlockingService.instance
                                    .openAccessibilitySettings();
                              },
                            ),
                          ),
                        );
                        return;
                      }
                    }

                    await AppBlockingService.instance.setBlockingEnabled(value);
                    final serviceEnabled = await AppBlockingService.instance
                        .isAccessibilityServiceEnabled();
                    if (!mounted) return;
                    setState(() {
                      _blockingEnabled = value;
                      _serviceEnabled = serviceEnabled;
                    });
                  },
          ),
          ListTile(
            leading: const Icon(Icons.accessibility_new),
            title: const Text('Accessibility Service'),
            subtitle:
                Text(_serviceEnabled ? 'Enabled' : 'Disabled'),
            trailing: TextButton(
              onPressed: () async {
                await AppBlockingService.instance.openAccessibilitySettings();
                await _loadBlockingState();
              },
              child: const Text('Open Settings'),
            ),
          ),
          
          const Divider(),
          
          // Data section
          _buildSectionHeader(context, 'Data'),
          ListTile(
            leading: const Icon(Icons.delete_outline),
            title: const Text('Clear All Blocked Apps'),
            onTap: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Clear Blocklist?'),
                  content: const Text(
                    'This will remove all apps from your blocklist. This cannot be undone.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Clear'),
                    ),
                  ],
                ),
              );
              
               if (confirm == true && context.mounted) {
                 await DatabaseService.instance.clearAllBlockedApps();
                 await AppBlockingService.instance.syncBlockedPackages();
                 if (context.mounted) {
                   ScaffoldMessenger.of(context).showSnackBar(
                     const SnackBar(content: Text('Blocklist cleared')),
                  );
                }
              }
            },
          ),
          
          const Divider(),
          
          // About section
          _buildSectionHeader(context, 'About'),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('Version'),
            subtitle: Text('1.0.0'),
          ),
          const ListTile(
            leading: Icon(Icons.school),
            title: Text('Developed by'),
            subtitle: Text('Deepak S, Asbourn Joel I, Jebarson, Gokul\nKings Engineering College - CSE 3rd Year'),
            isThreeLine: true,
          ),
          ListTile(
            leading: const Icon(Icons.code),
            title: const Text('GitHub Repository'),
            subtitle: const Text('View source code'),
            onTap: _openRepository,
          ),
          
          const SizedBox(height: 24),
          
          // Danger zone
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: OutlinedButton.icon(
              onPressed: () => _resetAllData(bleService),
              icon: const Icon(Icons.warning_amber),
              label: const Text('Reset All Data'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red,
              ),
            ),
          ),
          
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
      ),
    );
  }
}
