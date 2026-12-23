import 'dart:async';
import 'package:flutter/material.dart';
import 'models/device_models.dart';
import 'services/graphql_service.dart';

void main() {
  runApp(const DevicePulseApp());
}

class DevicePulseApp extends StatelessWidget {
  const DevicePulseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DevicePulse — IoT Monitor',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF14345E),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      home: const RootShell(),
    );
  }
}

class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  final GraphQLService _api = GraphQLService();
  UserModel? _currentUser;

  void _handleLoggedIn(UserModel user) {
    setState(() => _currentUser = user);
  }

  void _handleLogout() {
    _api.logout();
    setState(() => _currentUser = null);
  }

  @override
  Widget build(BuildContext context) {
    if (_currentUser == null) {
      return LoginScreen(api: _api, onLoggedIn: _handleLoggedIn);
    }
    return DashboardScreen(
      api: _api,
      user: _currentUser!,
      onLogout: _handleLogout,
    );
  }
}

// ============================================================
// LOGIN SCREEN (With Quick Demo Role & Multi-Tenant Selector)
// ============================================================
class LoginScreen extends StatefulWidget {
  final GraphQLService api;
  final void Function(UserModel) onLoggedIn;

  const LoginScreen({
    super.key,
    required this.api,
    required this.onLoggedIn,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController(text: 'tech@clinic-innsbruck.at');
  final _passCtrl = TextEditingController(text: 'password123');
  bool _loading = false;
  String? _error;

  static const _demoAccounts = [
    ('Technician (Innsbruck)', 'tech@clinic-innsbruck.at'),
    ('Admin (Innsbruck)', 'admin@clinic-innsbruck.at'),
    ('Viewer — Read Only (Innsbruck)', 'viewer@clinic-innsbruck.at'),
    ('Admin — Other Tenant (Vienna)', 'admin@clinic-vienna.at'),
  ];

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final user = await widget.api.login(
        _emailCtrl.text.trim(),
        _passCtrl.text,
      );
      widget.onLoggedIn(user);
    } catch (e) {
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F6FA),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(
                      Icons.sensors,
                      size: 48,
                      color: Color(0xFF14345E),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'DevicePulse IoT',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF14345E),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'ESP32-C6 • MQTT • GraphQL • Flutter',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.black54, fontSize: 13),
                    ),
                    const SizedBox(height: 24),
                    TextField(
                      controller: _emailCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _passCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Password',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.lock_outline),
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        style: const TextStyle(color: Colors.red, fontSize: 13),
                      ),
                    ],
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: _loading ? null : _submit,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: _loading
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Sign In'),
                    ),
                    const SizedBox(height: 20),
                    const Divider(),
                    const SizedBox(height: 8),
                    const Text(
                      'Quick-fill demo role (RBAC & Multi-Tenancy):',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _demoAccounts.map((acc) {
                        return ActionChip(
                          label: Text(acc.$1, style: const TextStyle(fontSize: 12)),
                          onPressed: () {
                            setState(() {
                              _emailCtrl.text = acc.$2;
                              _passCtrl.text = 'password123';
                              _error = null;
                            });
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// LIVE DASHBOARD SCREEN
// ============================================================
class DashboardScreen extends StatefulWidget {
  final GraphQLService api;
  final UserModel user;
  final VoidCallback onLogout;

  const DashboardScreen({
    super.key,
    required this.api,
    required this.user,
    required this.onLogout,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<DeviceModel> _devices = [];
  bool _initialLoading = true;
  bool _sendingCommand = false;
  String? _error;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _refresh();
    // Poll GraphQL API every 2 seconds for fresh ESP32-C6 telemetry
    _pollTimer = Timer.periodic(const Duration(seconds: 2), (_) => _refresh());
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      final list = await widget.api.fetchDevices();
      if (!mounted) return;
      setState(() {
        _devices = list;
        _initialLoading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _initialLoading = false;
      });
    }
  }

  Future<void> _sendLed(String deviceId, String color) async {
    setState(() => _sendingCommand = true);
    try {
      await widget.api.setDeviceLed(deviceId, color);
      await _refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Sent MQTT command via GraphQL: LED -> $color'),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) setState(() => _sendingCommand = false);
    }
  }

  Future<void> _acknowledgeAlert(String deviceId) async {
    setState(() => _sendingCommand = true);
    try {
      await widget.api.acknowledgeAlert(deviceId);
      await _refresh();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) setState(() => _sendingCommand = false);
    }
  }

  Color _ledUiColor(String state) {
    switch (state) {
      case 'GREEN':
        return Colors.green;
      case 'BLUE':
        return Colors.blue;
      case 'RED':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F6FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF14345E),
        foregroundColor: Colors.white,
        title: const Text('DevicePulse Dashboard'),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Center(
              child: Chip(
                label: Text(
                  '${widget.user.role} • ${widget.user.tenantId}',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                backgroundColor: Colors.white,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout),
            onPressed: widget.onLogout,
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: _buildBody(),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_initialLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _devices.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('Error: $_error', style: const TextStyle(color: Colors.red)),
        ),
      );
    }
    if (_devices.isEmpty) {
      return Center(
        child: Card(
          margin: const EdgeInsets.all(24),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.business_outlined, size: 48, color: Colors.grey),
                const SizedBox(height: 12),
                Text(
                  'No devices registered to tenant "${widget.user.tenantId}"',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Multi-tenant isolation is active: this clinic cannot access Innsbruck hardware.',
                  style: TextStyle(color: Colors.black54),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: _devices.length,
      itemBuilder: (context, index) => _buildDeviceCard(_devices[index]),
    );
  }

  Widget _buildDeviceCard(DeviceModel device) {
    final tel = device.latestTelemetry;
    final isOnline = device.status == 'ONLINE';
    final canControl = widget.user.canControlHardware;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Row
            Row(
              children: [
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isOnline ? Colors.green : Colors.red,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        device.name,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'ID: ${device.id} • Status: ${device.status} • Live 2s polling',
                        style: const TextStyle(color: Colors.black54, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEDF2F7),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.lightbulb, size: 16, color: _ledUiColor(device.ledState)),
                      const SizedBox(width: 6),
                      Text(
                        'LED: ${device.ledState}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // Maintenance Alert Banner (triggered by physical BOOT button on ESP32-C6!)
            if (device.alertActive) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFDE8E8),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.shade300),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded, color: Colors.red),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'MAINTENANCE ALERT triggered on physical ESP32-C6 device!',
                        style: TextStyle(
                          color: Color(0xFF9B1C1C),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (canControl)
                      FilledButton(
                        onPressed: _sendingCommand
                            ? null
                            : () => _acknowledgeAlert(device.id),
                        style: FilledButton.styleFrom(backgroundColor: Colors.red),
                        child: const Text('Acknowledge'),
                      ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 20),

            // Live Telemetry Metrics
            Wrap(
              spacing: 14,
              runSpacing: 14,
              children: [
                _metricTile(
                  'Chip Temp',
                  tel != null ? '${tel.temperatureC.toStringAsFixed(1)} °C' : '--',
                  Icons.thermostat,
                ),
                _metricTile(
                  'Wi-Fi Signal',
                  tel != null ? '${tel.rssi} dBm' : '--',
                  Icons.wifi,
                ),
                _metricTile(
                  'Uptime',
                  tel != null ? '${tel.uptimeSec} s' : '--',
                  Icons.timer_outlined,
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Live Temperature History Sparkline
            if (device.telemetryHistory.length >= 2) ...[
              const Text(
                'Live Temperature Trend (Last 15 Readings)',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              ),
              const SizedBox(height: 8),
              Container(
                height: 90,
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: CustomPaint(
                  painter: TemperatureSparklinePainter(
                    device.telemetryHistory.reversed
                        .map((p) => p.temperatureC)
                        .toList(),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Hardware Control Section (Demonstrating RBAC)
            Row(
              children: [
                const Text(
                  'Remote Hardware Control (GraphQL Mutation → MQTT)',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                const SizedBox(width: 8),
                if (!canControl)
                  const Chip(
                    label: Text('Read-Only Role', style: TextStyle(fontSize: 11)),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final colorName in ['GREEN', 'BLUE', 'RED', 'OFF'])
                  ElevatedButton.icon(
                    onPressed: (_sendingCommand || !canControl)
                        ? null
                        : () => _sendLed(device.id, colorName),
                    icon: Icon(Icons.circle, size: 14, color: _ledUiColor(colorName)),
                    label: Text(colorName),
                  ),
                if (!canControl)
                  OutlinedButton.icon(
                    onPressed: _sendingCommand
                        ? null
                        : () => _sendLed(device.id, 'RED'),
                    icon: const Icon(Icons.security, size: 16),
                    label: const Text('Test Server RBAC Block'),
                  ),
              ],
            ),

            // Recent Hardware Events Log
            if (device.recentEvents.isNotEmpty) ...[
              const SizedBox(height: 22),
              const Text(
                'Recent Physical Device Events (BOOT Button)',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              ),
              const SizedBox(height: 8),
              ...device.recentEvents.take(4).map(
                (ev) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    ev.event == 'MAINTENANCE_ALERT'
                        ? Icons.notification_important
                        : Icons.check_circle_outline,
                    color: ev.event == 'MAINTENANCE_ALERT'
                        ? Colors.red
                        : Colors.green,
                  ),
                  title: Text(ev.event, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text('Device uptime: ${ev.uptimeSec}s • ${ev.timestamp}'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _metricTile(String label, String value, IconData icon) {
    return Container(
      width: 170,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF14345E)),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 12, color: Colors.black54)),
              Text(
                value,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class TemperatureSparklinePainter extends CustomPainter {
  final List<double> values;

  TemperatureSparklinePainter(this.values);

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;

    final minVal = values.reduce((a, b) => a < b ? a : b) - 0.5;
    final maxVal = values.reduce((a, b) => a > b ? a : b) + 0.5;
    final range = (maxVal - minVal).abs() < 0.01 ? 1.0 : (maxVal - minVal);

    final paint = Paint()
      ..color = const Color(0xFF14345E)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    final path = Path();
    for (int i = 0; i < values.length; i++) {
      final x = (i / (values.length - 1)) * size.width;
      final normalized = (values[i] - minVal) / range;
      final y = size.height - (normalized * size.height);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant TemperatureSparklinePainter oldDelegate) => true;
}
