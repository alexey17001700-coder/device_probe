import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

void main() => runApp(const ProbeApp());

const _bg = Color(0xFF0B0F14);
const _card = Color(0xFF141B24);
const _green = Color(0xFF00FF88);
const _cyan = Color(0xFF39D0FF);
const _gold = Color(0xFFFFC857);
const _orange = Color(0xFFFF8A3D);

class ProbeApp extends StatelessWidget {
  const ProbeApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Device Probe',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: _bg,
        appBarTheme: const AppBarTheme(backgroundColor: _bg, elevation: 0),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const _ch = MethodChannel('device_probe');
  final List<String> _log = [];
  final List<Map<String, dynamic>> _cards = [];
  bool _busy = false;

  void _add(String s) => setState(() => _log.insert(0, s));

  Future<void> _askPermissions() async {
    setState(() => _busy = true);
    final list = <Permission>[
      Permission.camera,
      Permission.microphone,
      Permission.locationWhenInUse,
      Permission.photos,
      Permission.storage,
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.nearbyWifiDevices,
      Permission.phone,
      Permission.sensors,
      Permission.activityRecognition,
      Permission.notification,
    ];
    for (final p in list) {
      try {
        final st = await p.request();
        _add('${st.isGranted ? "✅" : "❌"} ${p.toString().split(".").last} → $st');
      } catch (e) {
        _add('⚠️ ${p.toString().split(".").last} → ошибка: $e');
      }
    }
    setState(() => _busy = false);
  }

  Future<void> _openThermal() async {
    try {
      final r = await _ch.invokeMethod('launchApp', {'package': 'com.infisense.infiray'});
      _add(r.toString());
    } catch (e) {
      _add('⚠️ запуск Thermal Cam: $e');
    }
  }

  Future<void> _diagnose() async {
    setState(() {
      _busy = true;
      _cards.clear();
    });
    Future<void> call(String m, String title, {Map<String, dynamic>? args}) async {
      try {
        final r = await _ch.invokeMethod(m, args);
        setState(() => _cards.add({'title': title, 'data': r}));
      } catch (e) {
        setState(() => _cards.add({'title': title, 'data': 'ОШИБКА: $e'}));
      }
    }

    await call('getDeviceInfo', '📱 Устройство');
    await call('getCameras', '📷 Камеры');
    await call('getSensors', '🎛 Датчики');
    await call('getFeatures', '🧩 Фичи устройства');
    await call('checkPackage', '🥽 ARCore',
        args: {'package': 'com.google.ar.core'});
    await call('checkPackage', '🌡 Тепловизор (Thermal)',
        args: {'package': 'com.flir.thermoview'});
    await call('checkPackage', '🌡 Тепловизор (InfiRay)',
        args: {'package': 'com.infisense.infiray'});
    await call('checkPackage', '🌡 Тепловизор (InfiRay DLP)',
        args: {'package': 'com.infisense.infiraydlp'});
    await call('getUsbDevices', '🔌 USB-устройства (подключи тепловизор!)');
    await call('listStorageRoots', '📂 Хранилище (корень)');
    await call('scanThermalFiles', '🌡 Файлы тепловизора (снимки)');
    await call('scanThermal', '🔥 Поиск тепловизора (по приложениям)');
    await call('getVideoDevices', '🎥 Устройства /dev');
    await call('listAllApps', '📦 Все приложения');
    setState(() => _busy = false);
    _add('📡 Диагностика завершена — жми «Копировать отчёт»!');
  }

  String _buildReport() {
    final b = StringBuffer();
    b.writeln('===== DEVICE PROBE REPORT =====');
    for (final c in _cards) {
      b.writeln('');
      b.writeln('### ${c['title']}');
      b.writeln(_fmt(c['data']));
    }
    if (_log.isNotEmpty) {
      b.writeln('');
      b.writeln('### ЛОГ');
      for (final l in _log.reversed) {
        b.writeln(l);
      }
    }
    b.writeln('');
    b.writeln('===== END =====');
    return b.toString();
  }

  Future<void> _copyReport() async {
    if (_cards.isEmpty && _log.isEmpty) {
      _add('⚠️ Сначала нажми «Диагностика»');
      return;
    }
    await Clipboard.setData(ClipboardData(text: _buildReport()));
    _add('📋 Отчёт скопирован — вставь его в чат Боссу');
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('📋 Отчёт в буфере обмена — вставь в чат'),
          backgroundColor: _green,
        ),
      );
    }
  }

  Widget _btn(String text, IconData icon, Color color, VoidCallback? onTap) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: SizedBox(
        width: double.infinity,
        height: 58,
        child: ElevatedButton.icon(
          onPressed: _busy ? null : onTap,
          icon: Icon(icon, color: _bg),
          label: Text(text,
              style: const TextStyle(
                  fontSize: 17, fontWeight: FontWeight.bold, color: _bg)),
          style: ElevatedButton.styleFrom(
            backgroundColor: color,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14)),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🔬 Device Probe',
            style: TextStyle(color: _green, fontWeight: FontWeight.bold)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          _btn('🔐 Запросить разрешения', Icons.lock_open, _gold, _askPermissions),
          _btn('📡 Диагностика', Icons.radar, _green, _diagnose),
          _btn('🌡 Открыть Thermal Cam', Icons.thermostat, _orange, _openThermal),
          _btn('📋 Копировать отчёт', Icons.copy_all, _cyan, _copyReport),
          if (_busy)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Center(
                  child: CircularProgressIndicator(color: _green)),
            ),
          const SizedBox(height: 8),
          ..._cards.map((c) => Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _cyan.withOpacity(0.35)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c['title'].toString(),
                        style: const TextStyle(
                            color: _cyan,
                            fontSize: 16,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text(_fmt(c['data']),
                        style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                            fontFamily: 'monospace')),
                  ],
                ),
              )),
          if (_log.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _green.withOpacity(0.4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('📜 ЛОГ',
                      style: TextStyle(
                          color: _green, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  ..._log.map((l) => Text(l,
                      style: const TextStyle(
                          color: _green,
                          fontSize: 11,
                          fontFamily: 'monospace'))),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _fmt(dynamic d) {
    if (d is List) {
      if (d.isEmpty) return '— пусто —';
      return d.map((e) => '• $e').join('\n');
    }
    if (d is Map) {
      return d.entries.map((e) => '${e.key}: ${e.value}').join('\n');
    }
    return d.toString();
  }
}
