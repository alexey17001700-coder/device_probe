import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

void main() => runApp(const ProbeApp());

class ProbeApp extends StatelessWidget {
  const ProbeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Device Probe',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0E1117),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF161B22),
          centerTitle: true,
        ),
        colorScheme: const ColorScheme.dark(primary: Color(0xFF00E5A0)),
      ),
      home: const ProbeHome(),
    );
  }
}

class ProbeHome extends StatefulWidget {
  const ProbeHome({super.key});

  @override
  State<ProbeHome> createState() => _ProbeHomeState();
}

class _ProbeHomeState extends State<ProbeHome> {
  static const _ch = MethodChannel('device_probe');
  final List<String> _log = [];
  Map<String, dynamic> _device = {};
  List<dynamic> _cameras = [];
  List<dynamic> _sensors = [];
  List<String> _features = [];
  bool _arCore = false;
  bool _busy = false;

  void _add(String s) => setState(() => _log.add(s));

  Future<void> _requestPermissions() async {
    setState(() => _busy = true);
    final perms = <Permission>[
      Permission.camera,
      Permission.microphone,
      Permission.location,
      Permission.storage,
      Permission.bluetooth,
      Permission.bluetoothConnect,
      Permission.bluetoothScan,
      Permission.nfc,
    ];
    for (final p in perms) {
      try {
        final st = await p.request();
        _add('${p.toString().split('.').last}: $st');
      } catch (e) {
        _add('${p.toString().split('.').last}: ошибка ($e)');
      }
    }
    setState(() => _busy = false);
  }

  Future<void> _probe() async {
    setState(() => _busy = true);
    try {
      _device = Map<String, dynamic>.from(await _ch.invokeMethod('getDeviceInfo'));
      _cameras = await _ch.invokeMethod('getCameras');
      _sensors = await _ch.invokeMethod('getSensors');
      _features = List<String>.from(await _ch.invokeMethod('getFeatures'));
      _arCore = await _ch.invokeMethod('checkPackage', {'pkg': 'com.google.ar.core'}) ?? false;
      _add('Готово: камер ${_cameras.length}, датчиков ${_sensors.length}, фич ${_features.length}');
    } catch (e) {
      _add('Ошибка диагностики: $e');
    }
    setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('🔎 Device Probe')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Row(
            children: [
              Expanded(child: _btn('🔐 Разрешения', _requestPermissions)),
              const SizedBox(width: 8),
              Expanded(child: _btn('📡 Диагностика', _probe)),
            ],
          ),
          if (_busy)
            const Padding(
              padding: EdgeInsets.all(12),
              child: LinearProgressIndicator(),
            ),
          if (_arCore)
            _card('✅ ARCore', ['Пакет com.google.ar.core НАЙДЕН — ARCore поддерживается']),
          if (_device.isNotEmpty)
            _card('📱 Устройство',
                _device.entries.map((e) => '${e.key}: ${e.value}').toList()),
          if (_cameras.isNotEmpty)
            _card('📷 Камеры', _cameras.map((c) => _camLine(c)).toList()),
          if (_sensors.isNotEmpty)
            _card('🧭 Датчики',
                _sensors.map((s) => '${s['name']}  [${s['stringType']}]').toList()),
          if (_features.isNotEmpty)
            _card('⚙️ Фичи (${_features.length})', _features),
          if (_log.isNotEmpty) _card('📝 Лог', _log),
        ],
      ),
    );
  }

  String _camLine(dynamic c) {
    final m = Map<String, dynamic>.from(c);
    return 'ID ${m['id']} · ${m['facing']} · ${m['level']} · RAW:${m['raw']} · '
        'Manual:${m['manualSensor']} · ${m['maxWidth']}x${m['maxHeight']}';
  }

  Widget _btn(String t, VoidCallback f) => ElevatedButton(
        onPressed: _busy ? null : f,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF00E5A0),
          foregroundColor: Colors.black,
          padding: const EdgeInsets.symmetric(vertical: 14),
        ),
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.bold)),
      );

  Widget _card(String title, List<String> lines) => Container(
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF161B22),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF00E5A0).withOpacity(0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF00E5A0),
                    fontSize: 16)),
            const SizedBox(height: 8),
            ...lines.map((l) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(l,
                      style: const TextStyle(
                          fontSize: 12, fontFamily: 'monospace')),
                )),
          ],
        ),
      );
}
