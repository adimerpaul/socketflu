import 'package:socket_io_client/socket_io_client.dart' as io;

typedef IncomingMessageHandler = void Function(Map<String, dynamic> payload);

class SocketService {
  final String socketBaseUrl;
  io.Socket? _socket;

  SocketService({required this.socketBaseUrl});

  bool get isConnected => _socket?.connected ?? false;

  void connect({
    required int userId,
    required IncomingMessageHandler onPrivateMessage,
    required void Function(String error) onError,
  }) {
    _socket?.dispose();

    final socket = io.io(
      socketBaseUrl,
      io.OptionBuilder().setTransports(['websocket']).disableAutoConnect().build(),
    );

    socket.onConnect((_) {
      socket.emit('register-socket', {'userId': userId});
    });

    socket.on('private-message', (data) {
      if (data is Map) {
        onPrivateMessage(data.cast<String, dynamic>());
      }
    });

    socket.on('error-message', (data) {
      onError(data?.toString() ?? 'Error de socket.');
    });

    socket.onConnectError((err) {
      onError('No se pudo conectar: $err');
    });

    socket.onError((err) {
      onError('Error de socket: $err');
    });

    socket.connect();
    _socket = socket;
  }

  void disconnect() {
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
  }
}
