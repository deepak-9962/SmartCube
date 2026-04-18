class BlockedApp {
  final String packageName;
  final String appName;
  final DateTime addedAt;

  BlockedApp({
    required this.packageName,
    required this.appName,
    required this.addedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'package_name': packageName,
      'app_name': appName,
      'added_at': addedAt.toIso8601String(),
    };
  }

  factory BlockedApp.fromMap(Map<String, dynamic> map) {
    return BlockedApp(
      packageName: map['package_name'] as String,
      appName: map['app_name'] as String,
      addedAt: DateTime.parse(map['added_at'] as String),
    );
  }
}
