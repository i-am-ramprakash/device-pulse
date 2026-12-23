class UserModel {
  final String id;
  final String email;
  final String name;
  final String role;
  final String tenantId;

  const UserModel({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    required this.tenantId,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      email: json['email'] as String,
      name: json['name'] as String,
      role: json['role'] as String,
      tenantId: json['tenantId'] as String,
    );
  }

  bool get canControlHardware => role == 'ADMIN' || role == 'TECHNICIAN';
}

class TelemetryPointModel {
  final double temperatureC;
  final int uptimeSec;
  final int rssi;
  final String ledState;
  final bool alertActive;
  final String timestamp;

  const TelemetryPointModel({
    required this.temperatureC,
    required this.uptimeSec,
    required this.rssi,
    required this.ledState,
    required this.alertActive,
    required this.timestamp,
  });

  factory TelemetryPointModel.fromJson(Map<String, dynamic> json) {
    return TelemetryPointModel(
      temperatureC: (json['temperatureC'] as num).toDouble(),
      uptimeSec: (json['uptimeSec'] as num).toInt(),
      rssi: (json['rssi'] as num).toInt(),
      ledState: json['ledState'] as String,
      alertActive: json['alertActive'] as bool,
      timestamp: json['timestamp'] as String,
    );
  }
}

class DeviceEventModel {
  final String event;
  final int uptimeSec;
  final String timestamp;

  const DeviceEventModel({
    required this.event,
    required this.uptimeSec,
    required this.timestamp,
  });

  factory DeviceEventModel.fromJson(Map<String, dynamic> json) {
    return DeviceEventModel(
      event: json['event'] as String,
      uptimeSec: (json['uptimeSec'] as num).toInt(),
      timestamp: json['timestamp'] as String,
    );
  }
}

class DeviceModel {
  final String id;
  final String name;
  final String tenantId;
  final String status;
  final String ledState;
  final bool alertActive;
  final TelemetryPointModel? latestTelemetry;
  final List<TelemetryPointModel> telemetryHistory;
  final List<DeviceEventModel> recentEvents;
  final String? lastSeen;

  const DeviceModel({
    required this.id,
    required this.name,
    required this.tenantId,
    required this.status,
    required this.ledState,
    required this.alertActive,
    required this.latestTelemetry,
    required this.telemetryHistory,
    required this.recentEvents,
    required this.lastSeen,
  });

  factory DeviceModel.fromJson(Map<String, dynamic> json) {
    final latest = json['latestTelemetry'] as Map<String, dynamic>?;
    final history = (json['telemetryHistory'] as List<dynamic>? ?? [])
        .map((e) => TelemetryPointModel.fromJson(e as Map<String, dynamic>))
        .toList();
    final events = (json['recentEvents'] as List<dynamic>? ?? [])
        .map((e) => DeviceEventModel.fromJson(e as Map<String, dynamic>))
        .toList();

    return DeviceModel(
      id: json['id'] as String,
      name: json['name'] as String,
      tenantId: json['tenantId'] as String,
      status: json['status'] as String,
      ledState: json['ledState'] as String,
      alertActive: json['alertActive'] as bool,
      latestTelemetry: latest != null ? TelemetryPointModel.fromJson(latest) : null,
      telemetryHistory: history,
      recentEvents: events,
      lastSeen: json['lastSeen'] as String?,
    );
  }
}
