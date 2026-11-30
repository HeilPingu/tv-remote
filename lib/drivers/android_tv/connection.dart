// A TLS connection that sends and receives length-prefixed messages,
// the way the Android TV remote protocol does.

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

class FramedConnection {
  FramedConnection(this.socket) {
    _sub = socket.listen(
      _onData,
      onDone: _onDone,
      onError: (_) => _onDone(),
      cancelOnError: true,
    );
  }

  final SecureSocket socket;
  late final StreamSubscription<Uint8List> _sub;

  final _buffer = <int>[];
  final _queue = <Uint8List>[];
  Completer<Uint8List>? _waiting;

  bool closed = false;

  /// If set, every message goes here (remote mode).
  /// If not, messages are kept for [next] (pairing mode).
  void Function(Uint8List message)? onMessage;
  void Function()? onClosed;

  void send(Uint8List message) {
    if (closed) return;
    final out = BytesBuilder();
    var v = message.length;
    while (v >= 0x80) {
      out.addByte((v & 0x7F) | 0x80);
      v >>= 7;
    }
    out.addByte(v);
    out.add(message);
    socket.add(out.toBytes());
  }

  /// Waits for the next message (pairing mode).
  Future<Uint8List> next({Duration timeout = const Duration(seconds: 15)}) {
    if (_queue.isNotEmpty) return Future.value(_queue.removeAt(0));
    if (closed) {
      return Future.error(const SocketException('Connection closed by the TV'));
    }
    final c = Completer<Uint8List>();
    _waiting = c;
    return c.future.timeout(timeout);
  }

  void _onData(Uint8List data) {
    _buffer.addAll(data);
    while (true) {
      // Read the length prefix (a varint).
      var length = 0;
      var shift = 0;
      var i = 0;
      var complete = false;
      while (i < _buffer.length) {
        final b = _buffer[i++];
        length |= (b & 0x7F) << shift;
        if ((b & 0x80) == 0) {
          complete = true;
          break;
        }
        shift += 7;
      }
      if (!complete || _buffer.length - i < length) return;

      final message = Uint8List.fromList(_buffer.sublist(i, i + length));
      _buffer.removeRange(0, i + length);
      _deliver(message);
    }
  }

  void _deliver(Uint8List message) {
    final handler = onMessage;
    if (handler != null) {
      handler(message);
      return;
    }
    final waiting = _waiting;
    if (waiting != null && !waiting.isCompleted) {
      _waiting = null;
      waiting.complete(message);
    } else {
      _queue.add(message);
    }
  }

  void _onDone() {
    if (closed) return;
    closed = true;
    final waiting = _waiting;
    _waiting = null;
    if (waiting != null && !waiting.isCompleted) {
      waiting.completeError(const SocketException('Connection closed by the TV'));
    }
    onClosed?.call();
  }

  Future<void> close() async {
    closed = true;
    await _sub.cancel();
    socket.destroy();
  }
}
