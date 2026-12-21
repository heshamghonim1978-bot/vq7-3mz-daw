import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// مؤشر اتصال بسيط: فحص خفيف كل 45 ثانية، وبيتوقف لما التطبيق في الخلفية.
class ConnectivityService extends ChangeNotifier {
  ConnectivityService._();
  static final ConnectivityService instance = ConnectivityService._();

  static const _probeUrl = 'https://www.gstatic.com/generate_204';

  bool _online = true;
  bool _checking = false;
  Timer? _timer;

  bool get online => _online;
  bool get checking => _checking;

  void start() {
    _timer ??= Timer.periodic(const Duration(seconds: 45), (_) => check());
    check();
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  Future<bool> check() async {
    if (_checking) return _online;
    _checking = true;
    notifyListeners();
    var result = false;
    try {
      final response = await http
          .get(Uri.parse(_probeUrl))
          .timeout(const Duration(seconds: 5));
      result = response.statusCode < 400;
    } catch (_) {
      result = false;
    }
    _checking = false;
    if (result != _online) {
      _online = result;
      notifyListeners();
    } else {
      notifyListeners();
    }
    return result;
  }
}
