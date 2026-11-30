// The app's own certificate (its "ID card" for Android TVs) and the math
// used to check the pairing code.

import 'dart:convert';
import 'dart:typed_data';

import 'package:basic_utils/basic_utils.dart';
import 'package:flutter/foundation.dart';
import 'package:pointycastle/asymmetric/api.dart' as rsa;
import 'package:pointycastle/digests/sha256.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ClientIdentity {
  ClientIdentity({
    required this.certPem,
    required this.keyPem,
    required this.modulus,
    required this.exponent,
  });

  final String certPem;
  final String keyPem;
  final Uint8List modulus;
  final Uint8List exponent;

  static const _prefsKey = 'atv_identity';

  /// Loads the certificate, creating it the first time (takes a few seconds).
  static Future<ClientIdentity> loadOrCreate() async {
    final prefs = await SharedPreferences.getInstance();
    var map = <String, String>{};
    final raw = prefs.getString(_prefsKey);
    if (raw != null) {
      map = Map<String, String>.from(jsonDecode(raw) as Map);
    } else {
      // Runs in the background so the app doesn't freeze.
      map = await compute(_generateIdentity, 2048);
      await prefs.setString(_prefsKey, jsonEncode(map));
    }
    return ClientIdentity(
      certPem: map['cert']!,
      keyPem: map['key']!,
      modulus: hexToBytes(map['mod']!),
      exponent: hexToBytes(map['exp']!),
    );
  }
}

/// Creates an RSA key and a self-signed certificate (top-level so it can
/// run in a background isolate).
Map<String, String> _generateIdentity(int bits) {
  final pair = CryptoUtils.generateRSAKeyPair(keySize: bits);
  final publicKey = pair.publicKey as rsa.RSAPublicKey;
  final privateKey = pair.privateKey as rsa.RSAPrivateKey;

  final csr = X509Utils.generateRsaCsrPem(
    {'CN': 'atvremote', 'O': 'Ad-free Remote', 'C': 'IT'},
    privateKey,
    publicKey,
  );
  final cert = X509Utils.generateSelfSignedCertificate(privateKey, csr, 3650);

  return {
    'cert': cert,
    'key': CryptoUtils.encodeRSAPrivateKeyToPemPkcs1(privateKey),
    'mod': publicKey.modulus!.toRadixString(16),
    'exp': publicKey.exponent!.toRadixString(16),
  };
}

Uint8List hexToBytes(String hex) {
  final h = hex.length.isOdd ? '0$hex' : hex;
  return Uint8List.fromList([
    for (var i = 0; i < h.length; i += 2) int.parse(h.substring(i, i + 2), radix: 16),
  ]);
}

/// Reads the RSA public key (modulus + exponent) out of the TV's
/// certificate, by walking its DER structure.
({Uint8List modulus, Uint8List exponent}) rsaKeyFromCertificate(Uint8List der) {
  // Returns (tag, contentStart, end) of the element at [pos].
  (int, int, int) tlv(int pos) {
    final tag = der[pos];
    var length = der[pos + 1];
    var p = pos + 2;
    if ((length & 0x80) != 0) {
      final count = length & 0x7F;
      length = 0;
      for (var k = 0; k < count; k++) {
        length = (length << 8) | der[p++];
      }
    }
    return (tag, p, p + length);
  }

  final certificate = tlv(0);
  final tbs = tlv(certificate.$2);
  var p = tbs.$2;
  if (tlv(p).$1 == 0xA0) p = tlv(p).$3; // skip the optional version
  // Skip serial number, signature algorithm, issuer, validity, subject.
  for (var k = 0; k < 5; k++) {
    p = tlv(p).$3;
  }
  final spki = tlv(p);
  final algorithm = tlv(spki.$2);
  final bitString = tlv(algorithm.$3);
  final rsaKey = tlv(bitString.$2 + 1); // +1: skip the "unused bits" byte
  final modulus = tlv(rsaKey.$2);
  final exponent = tlv(modulus.$3);

  Uint8List unsigned(int start, int end) {
    var s = start;
    while (s < end - 1 && der[s] == 0) {
      s++;
    }
    return Uint8List.sublistView(der, s, end);
  }

  return (
    modulus: unsigned(modulus.$2, modulus.$3),
    exponent: unsigned(exponent.$2, exponent.$3),
  );
}

/// The pairing secret: SHA-256 of both public keys and the last 4 characters
/// of the code. The first 2 characters of the code must match the first
/// byte of the hash, so a typo is caught here. Returns null if it's wrong.
Uint8List? pairingSecret({
  required ClientIdentity client,
  required Uint8List serverModulus,
  required Uint8List serverExponent,
  required String code,
}) {
  final input = BytesBuilder()
    ..add(client.modulus)
    ..add(client.exponent)
    ..add(serverModulus)
    ..add(serverExponent)
    ..add(hexToBytes(code.substring(2)));
  final hash = SHA256Digest().process(input.toBytes());
  if (hash[0] != int.parse(code.substring(0, 2), radix: 16)) return null;
  return hash;
}
