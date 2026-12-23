import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import '../models/expense.dart';

class BackupService {
  static const int _version = 1;
  static const String _alg = 'qb-xor-v1';
  static const int _saltLength = 16;
  static const int _macLength = 16;

  static String encryptJson(String plainJson, String passphrase) {
    if (passphrase.isEmpty) {
      throw ArgumentError('Passphrase cannot be empty.');
    }

    final rng = Random.secure();
    final salt = Uint8List.fromList(
      List<int>.generate(_saltLength, (_) => rng.nextInt(256)),
    );
    final passBytes = utf8.encode(passphrase);
    final plainBytes = utf8.encode(plainJson);

    final encKey = _deriveBlock(passBytes, salt, 0xA5, 32);
    final macKey = _deriveBlock(passBytes, salt, 0x5A, 32);

    final cipher = Uint8List(plainBytes.length);
    final keystream = _expandKeystream(encKey, salt, plainBytes.length);
    for (var i = 0; i < plainBytes.length; i++) {
      cipher[i] = plainBytes[i] ^ keystream[i];
    }

    final mac = _computeMac(macKey, salt, cipher);

    return jsonEncode({
      'v': _version,
      'alg': _alg,
      'salt': base64Encode(salt),
      'data': base64Encode(cipher),
      'mac': base64Encode(mac),
    });
  }

  static String decryptJson(String envelope, String passphrase) {
    if (passphrase.isEmpty) {
      throw const FormatException('Passphrase cannot be empty.');
    }

    final decoded = jsonDecode(envelope);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid backup envelope.');
    }
    if (decoded['v'] != _version || decoded['alg'] != _alg) {
      throw const FormatException('Unsupported backup format.');
    }

    final saltB64 = decoded['salt'];
    final dataB64 = decoded['data'];
    final macB64 = decoded['mac'];
    if (saltB64 is! String || dataB64 is! String || macB64 is! String) {
      throw const FormatException('Corrupt backup fields.');
    }

    final salt = base64Decode(saltB64);
    final cipher = base64Decode(dataB64);
    final expectedMac = base64Decode(macB64);
    final passBytes = utf8.encode(passphrase);

    final encKey = _deriveBlock(passBytes, salt, 0xA5, 32);
    final macKey = _deriveBlock(passBytes, salt, 0x5A, 32);
    final actualMac = _computeMac(macKey, salt, cipher);

    if (!_constantTimeEquals(expectedMac, actualMac)) {
      throw const FormatException('Wrong passphrase or tampered backup.');
    }

    final keystream = _expandKeystream(encKey, salt, cipher.length);
    final plain = Uint8List(cipher.length);
    for (var i = 0; i < cipher.length; i++) {
      plain[i] = cipher[i] ^ keystream[i];
    }
    return utf8.decode(plain);
  }

  static String toCsv(List<Expense> expenses, String currency) {
    final buffer = StringBuffer();
    buffer.writeln(
      'id,date,category,amount,currency,paymentMethod,note,isSavingsTransfer',
    );
    for (final e in expenses) {
      buffer.writeln([
        _csvCell(e.id),
        _csvCell(e.createdAt.toIso8601String()),
        _csvCell(e.category.name),
        e.amount.toStringAsFixed(2),
        _csvCell(currency),
        _csvCell(e.paymentMethod),
        _csvCell(e.note),
        e.isSavingsTransfer ? 'true' : 'false',
      ].join(','));
    }
    return buffer.toString();
  }

  static String _csvCell(String value) {
    final escaped = value.replaceAll('"', '""');
    return '"$escaped"';
  }

  static Uint8List _deriveBlock(
    List<int> passBytes,
    Uint8List salt,
    int domain,
    int outLen,
  ) {
    final state = Uint8List(outLen);
    for (var i = 0; i < outLen; i++) {
      state[i] = (domain ^ (i * 31 + 17)) & 0xFF;
    }

    for (var round = 0; round < 256; round++) {
      var acc = (round * 131 + domain) & 0xFFFFFFFF;
      for (var i = 0; i < passBytes.length; i++) {
        acc = ((acc * 16777619) ^ passBytes[i] ^ (i + round)) & 0xFFFFFFFF;
      }
      for (var i = 0; i < salt.length; i++) {
        acc = ((acc * 16777619) ^ salt[i] ^ (i * 7)) & 0xFFFFFFFF;
      }
      for (var i = 0; i < outLen; i++) {
        final prev = state[(i + outLen - 1) % outLen];
        acc = ((acc ^ (acc >> 13)) * 0x5BD1E995) & 0xFFFFFFFF;
        state[i] = (state[i] + ((acc >> ((i % 4) * 8)) & 0xFF) ^ prev) & 0xFF;
      }
    }
    return state;
  }

  static Uint8List _expandKeystream(
    Uint8List key,
    Uint8List salt,
    int length,
  ) {
    final out = Uint8List(length);
    var counter = 0;
    var offset = 0;
    while (offset < length) {
      var h = (0x811C9DC5 ^ counter) & 0xFFFFFFFF;
      for (var i = 0; i < key.length; i++) {
        h = ((h ^ key[i]) * 0x01000193) & 0xFFFFFFFF;
      }
      for (var i = 0; i < salt.length; i++) {
        h = ((h ^ salt[i]) * 0x01000193) & 0xFFFFFFFF;
      }
      for (var b = 0; b < 32 && offset < length; b++) {
        h = ((h ^ (h >> 15)) * 0x85EBCA6B) & 0xFFFFFFFF;
        h = ((h ^ (h >> 13)) * 0xC2B2AE35) & 0xFFFFFFFF;
        out[offset++] = ((h ^ key[b % key.length]) & 0xFF);
      }
      counter++;
    }
    return out;
  }

  static Uint8List _computeMac(
    Uint8List macKey,
    Uint8List salt,
    Uint8List cipher,
  ) {
    final out = Uint8List(_macLength);
    final lanes = List<int>.generate(
      4,
      (i) => ((0x9E3779B9 * (i + 1)) ^ macKey[i]) & 0xFFFFFFFF,
    );

    void absorb(int byte, int idx) {
      final lane = idx & 3;
      lanes[lane] = ((lanes[lane] ^ byte ^ macKey[idx % macKey.length]) *
              0x01000193) &
          0xFFFFFFFF;
      lanes[(lane + 1) & 3] =
          (lanes[(lane + 1) & 3] + ((lanes[lane] << 7) | (lanes[lane] >> 25))) &
              0xFFFFFFFF;
    }

    for (var i = 0; i < salt.length; i++) {
      absorb(salt[i], i);
    }
    for (var i = 0; i < cipher.length; i++) {
      absorb(cipher[i], i + salt.length);
    }
    absorb(cipher.length & 0xFF, cipher.length + 1);
    absorb((cipher.length >> 8) & 0xFF, cipher.length + 2);

    for (var r = 0; r < 8; r++) {
      for (var i = 0; i < 4; i++) {
        lanes[i] = ((lanes[i] ^ lanes[(i + 1) & 3]) * 0x85EBCA6B) & 0xFFFFFFFF;
      }
    }
    for (var i = 0; i < 4; i++) {
      out[i * 4] = lanes[i] & 0xFF;
      out[i * 4 + 1] = (lanes[i] >> 8) & 0xFF;
      out[i * 4 + 2] = (lanes[i] >> 16) & 0xFF;
      out[i * 4 + 3] = (lanes[i] >> 24) & 0xFF;
    }
    return out;
  }

  static bool _constantTimeEquals(Uint8List a, Uint8List b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}
