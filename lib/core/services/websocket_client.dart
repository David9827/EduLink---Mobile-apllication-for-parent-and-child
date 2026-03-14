import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

import '../constants/app_constants.dart';
import 'app_config.dart';

class WebSocketClient {
  WebSocketClient({String? url}) : _urlOverride = url;

  final String? _urlOverride;
  WebSocketChannel? _channel;

  bool get isConnected => _channel != null;

  Stream<dynamic> get stream {
    return _channel?.stream ?? const Stream.empty();
  }

  void connect() {
    if (_channel != null) {
      return;
    }
    final url = _urlOverride ?? AppConfig.wsRobotUrl;
    _channel = WebSocketChannel.connect(Uri.parse(url));
  }

  void send(dynamic data) {
    if (_channel == null) {
      return;
    }
    if (data is String) {
      _channel!.sink.add(data);
      return;
    }
    _channel!.sink.add(jsonEncode(data));
  }

  Future<void> disconnect() async {
    await _channel?.sink.close();
    _channel = null;
  }
}
