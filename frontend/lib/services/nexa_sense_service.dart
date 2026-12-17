import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:sensors_plus/sensors_plus.dart';

/// Learns coarse phone-motion patterns locally. This is NOT biometric identity.
class NexaSenseService {
  NexaSenseService._();
  static final NexaSenseService instance = NexaSenseService._();

  static const _storageKey = 'nexa_sense_training_v1';
  final _storage = const FlutterSecureStorage();
  final List<List<double>> _accel = [];
  final List<List<double>> _gyro = [];
  StreamSubscription<AccelerometerEvent>? _accelSub;
  StreamSubscription<GyroscopeEvent>? _gyroSub;
  bool _capturing = false;

  bool get isCapturing => _capturing;

  Future<void> startCapture() async {
    if (_capturing) return;
    _accel.clear();
    _gyro.clear();
    _capturing = true;
    _accelSub = accelerometerEvents.listen((e) {
      _accel.add([e.x, e.y, e.z]);
    }, onError: (_) {});
    _gyroSub = gyroscopeEvents.listen((e) {
      _gyro.add([e.x, e.y, e.z]);
    }, onError: (_) {});
  }

  Future<List<double>?> stopCapture() async {
    if (!_capturing) return null;
    _capturing = false;
    await _accelSub?.cancel();
    await _gyroSub?.cancel();
    _accelSub = null;
    _gyroSub = null;
    if (_accel.length < 10 || _gyro.length < 5) return null;
    return [..._features(_accel), ..._features(_gyro)];
  }

  List<double> _features(List<List<double>> rows) {
    final result = <double>[];
    for (var axis = 0; axis < 3; axis++) {
      final values = rows.map((r) => r[axis]).toList();
      final mean = values.reduce((a, b) => a + b) / values.length;
      final variance = values.map((v) => math.pow(v - mean, 2).toDouble())
          .reduce((a, b) => a + b) / values.length;
      result..add(mean)..add(math.sqrt(variance));
    }
    return result;
  }

  Future<int> saveTrainingSample(List<double> sample) async {
    final samples = await _readSamples();
    samples.add(sample);
    await _storage.write(key: _storageKey, value: jsonEncode(samples));
    return samples.length;
  }

  Future<List<List<double>>> _readSamples() async {
    final raw = await _storage.read(key: _storageKey);
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List)
          .map((row) => (row as List).map((v) => (v as num).toDouble()).toList())
          .where((row) => row.length == 12).toList();
    } catch (_) {
      return [];
    }
  }

  Future<int> sampleCount() async => (await _readSamples()).length;

  Future<double?> compare(List<double> current) async {
    final samples = await _readSamples();
    if (samples.isEmpty || current.length != 12) return null;
    var best = double.infinity;
    for (final sample in samples) {
      var distance = 0.0;
      for (var i = 0; i < current.length; i++) {
        final scale = i.isEven ? 4.0 : 3.0;
        distance += math.pow((current[i] - sample[i]) / scale, 2).toDouble();
      }
      best = math.min(best, math.sqrt(distance / current.length));
    }
    // A similarity score for feedback only, not an identity decision.
    return (100 / (1 + best)).clamp(0.0, 100.0).toDouble();
  }

  Future<void> clearTraining() => _storage.delete(key: _storageKey);

  Future<void> dispose() async {
    _capturing = false;
    await _accelSub?.cancel();
    await _gyroSub?.cancel();
  }
}
