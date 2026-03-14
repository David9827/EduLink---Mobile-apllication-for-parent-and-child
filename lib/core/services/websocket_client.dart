import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

import '../constants/app_constants.dart';

class WebSocketClient {
  WebSocketClient({String? url}) : _url = url ?? AppConstants.wsRobotUrl;

  final String _url;
  WebSocketChannel? _channel;

  bool get isConnected => _channel != null;

  Stream<dynamic> get stream {
    return _channel?.stream ?? const Stream.empty();
  }

  void connect() {
    if (_channel != null) {
      return;
    }
    _channel = WebSocketChannel.connect(Uri.parse(_url));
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
