import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'dart:async';
import 'dart:typed_data';
import 'app_blocking_service.dart';
import 'database_service.dart';
import '../models/session.dart';

class BleService extends ChangeNotifier {
  // BLE State
  BluetoothDevice? _connectedDevice;
  BluetoothCharacteristic? _commandCharacteristic;
  
  bool _isScanning = false;
  bool _isConnected = false;
  StreamSubscription? _scanSubscription;
  StreamSubscription? _connectionSubscription;
  
  // Session State
  bool _sessionActive = false;
  int _timerRemaining = 0; // in seconds
  int _sessionDuration = 0; // in minutes
  String _currentMode = 'OFF';
  int? _activeSessionId;
  
  // Focus Cube Service UUID (you'll generate this for ESP32)
  static const String serviceUuid = '4fafc201-1fb5-459e-8fcc-c5c9c331914b';
  static const String lockStateUuid = 'beb5483e-36e1-4688-b7f5-ea07361b26a8';
  static const String timerUuid = 'beb5483e-36e1-4688-b7f5-ea07361b26a9';
  static const String modeUuid = 'beb5483e-36e1-4688-b7f5-ea07361b26aa';
  static const String commandUuid = 'beb5483e-36e1-4688-b7f5-ea07361b26ab';
  
  // Getters
  bool get isScanning => _isScanning;
  bool get isConnected => _isConnected;
  bool get sessionActive => _sessionActive;
  int get timerRemaining => _timerRemaining;
  int get sessionDuration => _sessionDuration;
  String get currentMode => _currentMode;
  bool get supportsRemoteCommands => _commandCharacteristic != null;
  BluetoothDevice? get connectedDevice => _connectedDevice;
  
  // Start scanning for Focus Cube
  Future<void> startScanning() async {
    if (_isScanning) return;
    
    try {
      _isScanning = true;
      notifyListeners();
      
      // Check if Bluetooth is on
      if (await FlutterBluePlus.isSupported == false) {
        throw Exception('Bluetooth not supported on this device');
      }
      
      // Start scanning
      await FlutterBluePlus.startScan(
        timeout: const Duration(seconds: 15),
        androidUsesFineLocation: true,
      );
      
      // Listen for scan results
      _scanSubscription = FlutterBluePlus.scanResults.listen((results) {
        for (var result in results) {
          final hasServiceUuid = result.advertisementData.serviceUuids
              .any((uuid) => uuid.toString().toLowerCase() == serviceUuid);

          // Look for device named "FocusCube" or matching service UUID
          if (result.device.platformName.contains('FocusCube') ||
              hasServiceUuid) {
            _connectToDevice(result.device);
            FlutterBluePlus.stopScan();
            break;
          }
        }
      });
      
      // Auto-stop scanning after timeout
      Future.delayed(const Duration(seconds: 15), () {
        if (_isScanning && !_isConnected) {
          stopScanning();
        }
      });
      
    } catch (e) {
      debugPrint('Error starting scan: $e');
      _isScanning = false;
      notifyListeners();
    }
  }
  
  void stopScanning() {
    FlutterBluePlus.stopScan();
    _scanSubscription?.cancel();
    _isScanning = false;
    notifyListeners();
  }
  
  Future<void> _connectToDevice(BluetoothDevice device) async {
    try {
      stopScanning();
      
      await device.connect(autoConnect: false);
      _connectedDevice = device;
      _isConnected = true;
      notifyListeners();
      
      debugPrint('Connected to ${device.platformName}');
      
      // Discover services
      await _discoverServices();
      
      // Listen for disconnection
      _connectionSubscription = device.connectionState.listen((state) {
        if (state == BluetoothConnectionState.disconnected) {
          _handleDisconnection();
        }
      });
      
    } catch (e) {
      debugPrint('Connection error: $e');
      _isConnected = false;
      notifyListeners();
    }
  }
  
  Future<void> _discoverServices() async {
    if (_connectedDevice == null) return;
    
    try {
      List<BluetoothService> services = await _connectedDevice!.discoverServices();
      _commandCharacteristic = null;
      
      for (var service in services) {
        if (service.uuid.toString().toLowerCase() == serviceUuid) {
          for (var characteristic in service.characteristics) {
            final uuid = characteristic.uuid.toString().toLowerCase();
            
            if (uuid == lockStateUuid) {
              // Subscribe to lock state changes
              await characteristic.setNotifyValue(true);
              characteristic.lastValueStream.listen(_onLockStateChanged);
            } else if (uuid == timerUuid) {
              await characteristic.setNotifyValue(true);
              characteristic.lastValueStream.listen(_onTimerChanged);
            } else if (uuid == modeUuid) {
              await characteristic.setNotifyValue(true);
              characteristic.lastValueStream.listen(_onModeChanged);

              // Fallback: allow mode writes if a dedicated command characteristic is missing.
              if (_isWritable(characteristic)) {
                _commandCharacteristic ??= characteristic;
              }
            } else if (uuid == commandUuid && _isWritable(characteristic)) {
              _commandCharacteristic = characteristic;
            }
          }
          break;
        }
      }
      
      debugPrint('Services discovered and subscribed');
    } catch (e) {
      debugPrint('Error discovering services: $e');
    }
  }
  
  void _onLockStateChanged(List<int> value) {
    if (value.isEmpty) return;
    
    // Value: 0 = unlocked, 1 = locked
    final wasActive = _sessionActive;
    _sessionActive = value[0] == 1;

    if (!wasActive && _sessionActive && _sessionDuration > 0) {
      _timerRemaining = _sessionDuration * 60;
      unawaited(_startSessionRecord());
    } else if (wasActive && !_sessionActive) {
      final completed = _timerRemaining <= 0 && _sessionDuration > 0;
      unawaited(_endSessionRecord(completed: completed));
    }

    _syncBlockingSessionState(_sessionActive);
    notifyListeners();
    
    debugPrint('Lock state changed: ${_sessionActive ? "LOCKED" : "UNLOCKED"}');
  }
  
  void _onTimerChanged(List<int> value) {
    if (value.length < 2) return;
    
    // Parse remaining seconds (2 bytes, little endian)
    _timerRemaining = value[0] + (value[1] << 8);
    notifyListeners();
  }
  
  void _onModeChanged(List<int> value) {
    if (value.isEmpty) return;
    
    // Mode: 5=5min, 10=10min, 25=25min, 50=50min, 0=break, 255=off
    final mode = value[0];
    switch (mode) {
      case 5:
        _currentMode = '5 MIN';
        _sessionDuration = 5;
        break;
      case 10:
        _currentMode = '10 MIN';
        _sessionDuration = 10;
        break;
      case 25:
        _currentMode = '25 MIN';
        _sessionDuration = 25;
        break;
      case 50:
        _currentMode = '50 MIN';
        _sessionDuration = 50;
        break;
      case 0:
        _currentMode = 'BREAK';
        _sessionDuration = 0;
        break;
      default:
        _currentMode = 'OFF';
        _sessionDuration = 0;
    }
    notifyListeners();
    
    debugPrint('Mode changed: $_currentMode');
  }

  Future<bool> startSessionFromApp(int minutes) async {
    final modeCode = switch (minutes) {
      5 => 5,
      10 => 10,
      25 => 25,
      50 => 50,
      _ => null,
    };

    if (modeCode == null) return false;

    final success = await _sendModeCommand(modeCode);
    if (!success) return false;

    _currentMode = '$minutes MIN';
    _sessionDuration = minutes;
    _timerRemaining = minutes * 60;

    if (!_sessionActive) {
      _sessionActive = true;
      _syncBlockingSessionState(true);
      unawaited(_startSessionRecord());
    }

    notifyListeners();
    return true;
  }

  Future<bool> startBreakFromApp() async {
    final success = await _sendModeCommand(0);
    if (!success) return false;

    final wasActive = _sessionActive;
    _currentMode = 'BREAK';
    _sessionDuration = 0;
    _timerRemaining = 0;
    _sessionActive = false;
    _syncBlockingSessionState(false);

    if (wasActive) {
      unawaited(_endSessionRecord(completed: false));
    }

    notifyListeners();
    return true;
  }

  Future<bool> stopSession() async {
    final commandSent = await _sendModeCommand(255);

    final wasActive = _sessionActive;
    _sessionActive = false;
    _timerRemaining = 0;
    _sessionDuration = 0;
    _currentMode = 'OFF';
    _syncBlockingSessionState(false);

    if (wasActive) {
      unawaited(_endSessionRecord(completed: false));
    }

    notifyListeners();
    return commandSent;
  }

  Future<bool> _sendModeCommand(int modeCode) async {
    if (!_isConnected || _connectedDevice == null) {
      return false;
    }

    final characteristic = _commandCharacteristic;
    if (characteristic == null) {
      debugPrint('No writable command characteristic available');
      return false;
    }

    try {
      final bytes = Uint8List.fromList([modeCode & 0xFF]);
      final withoutResponse =
          !characteristic.properties.write &&
          characteristic.properties.writeWithoutResponse;
      await characteristic.write(bytes, withoutResponse: withoutResponse);
      return true;
    } catch (e) {
      debugPrint('Failed to send mode command: $e');
      return false;
    }
  }

  bool _isWritable(BluetoothCharacteristic characteristic) {
    return characteristic.properties.write ||
        characteristic.properties.writeWithoutResponse;
  }

  Future<void> _startSessionRecord() async {
    if (_activeSessionId != null || _sessionDuration <= 0) {
      return;
    }

    try {
      final session = Session(
        startTime: DateTime.now(),
        durationMinutes: _sessionDuration,
        mode: _currentMode,
      );
      _activeSessionId = await DatabaseService.instance.startSession(session);
    } catch (e) {
      debugPrint('Failed to start session record: $e');
    }
  }

  Future<void> _endSessionRecord({required bool completed}) async {
    final sessionId = _activeSessionId;
    if (sessionId == null) {
      return;
    }

    _activeSessionId = null;
    try {
      await DatabaseService.instance.endSession(sessionId, DateTime.now(), completed);
    } catch (e) {
      debugPrint('Failed to end session record: $e');
    }
  }
  
  void _handleDisconnection() {
    debugPrint('Device disconnected');

    if (_sessionActive) {
      unawaited(_endSessionRecord(completed: false));
    }

    _connectedDevice = null;
    _commandCharacteristic = null;
    _isConnected = false;
    _sessionActive = false;
    _syncBlockingSessionState(false);
    _connectionSubscription?.cancel();
    notifyListeners();
    
    // Auto-reconnect after 2 seconds
    Future.delayed(const Duration(seconds: 2), () {
      if (!_isConnected) {
        startScanning();
      }
    });
  }
  
  Future<void> disconnect() async {
    if (_connectedDevice != null) {
      await _connectedDevice!.disconnect();
      _handleDisconnection();
    }
  }
  
  @override
  void dispose() {
    _scanSubscription?.cancel();
    _connectionSubscription?.cancel();
    unawaited(disconnect());
    super.dispose();
  }

  void _syncBlockingSessionState(bool active) {
    unawaited(AppBlockingService.instance.setSessionActive(active));
  }
}
