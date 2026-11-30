// A tiny protobuf encoder/decoder: just enough for the Android TV
// remote protocol, so we don't need generated code.

import 'dart:convert';
import 'dart:typed_data';

class ProtoWriter {
  final _bytes = BytesBuilder();

  void _varint(int value) {
    var v = value;
    while (v >= 0x80 || v < 0) {
      _bytes.addByte((v & 0x7F) | 0x80);
      v = v >>> 7;
    }
    _bytes.addByte(v);
  }

  /// Integer / enum / bool field.
  void int32(int field, int value) {
    _varint(field << 3);
    _varint(value);
  }

  void bytes(int field, List<int> value) {
    _varint((field << 3) | 2);
    _varint(value.length);
    _bytes.add(value);
  }

  void string(int field, String value) => bytes(field, utf8.encode(value));

  void message(int field, ProtoWriter value) => bytes(field, value.toBytes());

  Uint8List toBytes() => _bytes.toBytes();
}

class ProtoMessage {
  ProtoMessage._(this._fields);

  final Map<int, List<Object>> _fields;

  bool has(int field) => _fields.containsKey(field);

  int? intField(int field) {
    final v = _fields[field]?.first;
    return v is int ? v : null;
  }

  Uint8List? bytesField(int field) {
    final v = _fields[field]?.first;
    return v is Uint8List ? v : null;
  }

  String? stringField(int field) {
    final b = bytesField(field);
    return b == null ? null : utf8.decode(b, allowMalformed: true);
  }

  /// Fields that arrived, as readable text (for the connection log).
  String describe([int depth = 0]) {
    final parts = <String>[];
    _fields.forEach((field, values) {
      for (final v in values) {
        if (v is int) {
          parts.add('$field: $v');
        } else if (v is Uint8List) {
          final text = utf8.decode(v, allowMalformed: true);
          if (text.isNotEmpty && RegExp(r'^[\x20-\x7E]+$').hasMatch(text)) {
            parts.add('$field: "$text"');
            continue;
          }
          var inner = '';
          if (depth < 4 && v.isNotEmpty) {
            try {
              inner = ProtoMessage.decode(v).describe(depth + 1);
            } catch (_) {}
          }
          parts.add(inner.isNotEmpty ? '$field: $inner' : '$field: <${v.length} bytes>');
        }
      }
    });
    return '{${parts.join(', ')}}';
  }

  ProtoMessage? messageField(int field) {
    final b = bytesField(field);
    return b == null ? null : ProtoMessage.decode(b);
  }

  static ProtoMessage decode(Uint8List data) {
    final fields = <int, List<Object>>{};
    var i = 0;

    int readVarint() {
      var result = 0;
      var shift = 0;
      while (true) {
        if (i >= data.length) throw const FormatException('Truncated message');
        final b = data[i++];
        result |= (b & 0x7F) << shift;
        if ((b & 0x80) == 0) return result;
        shift += 7;
      }
    }

    Uint8List take(int length) {
      if (i + length > data.length) {
        throw const FormatException('Truncated message');
      }
      final out = Uint8List.sublistView(data, i, i + length);
      i += length;
      return out;
    }

    while (i < data.length) {
      final key = readVarint();
      final field = key >> 3;
      final Object value;
      switch (key & 7) {
        case 0:
          value = readVarint();
        case 1:
          value = take(8);
        case 2:
          value = take(readVarint());
        case 5:
          value = take(4);
        default:
          throw FormatException('Unknown wire type ${key & 7}');
      }
      fields.putIfAbsent(field, () => []).add(value);
    }
    return ProtoMessage._(fields);
  }
}
