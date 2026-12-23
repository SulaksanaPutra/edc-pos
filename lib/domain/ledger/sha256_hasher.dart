import 'dart:convert';
import 'dart:typed_data';

/// Pure-Dart FIPS 180-4 SHA-256 hasher with zero external dependencies.
abstract final class Sha256Hasher {
  static const List<int> _k = <int>[
    0x428a2f98,
    0x71374491,
    0xb5c0fbcf,
    0xe9b5dba5,
    0x3956c25b,
    0x59f111f1,
    0x923f82a4,
    0xab1c5ed5,
    0xd807aa98,
    0x12835b01,
    0x243185be,
    0x550c7dc3,
    0x72be5d74,
    0x80deb1fe,
    0x9bdc06a7,
    0xc19bf174,
    0xe49b69c1,
    0xefbe4786,
    0x0fc19dc6,
    0x240ca1cc,
    0x2de92c6f,
    0x4a7484aa,
    0x5cb0a9dc,
    0x76f988da,
    0x983e5152,
    0xa831c66d,
    0xb00327c8,
    0xbf597fc7,
    0xc6e00bf3,
    0xd5a79147,
    0x06ca6351,
    0x14292967,
    0x27b70a85,
    0x2e1b2138,
    0x4d2c6dfc,
    0x53380d13,
    0x650a7354,
    0x766a0abb,
    0x81c2c92e,
    0x92722c85,
    0xa2bfe8a1,
    0xa81a664b,
    0xc24b8b70,
    0xc76c51a3,
    0xd192e819,
    0xd6990624,
    0xf40e3585,
    0x106aa070,
    0x19a4c116,
    0x1e376c08,
    0x2748774c,
    0x34b0bcb5,
    0x391c0cb3,
    0x4ed8aa4a,
    0x5b9cca4f,
    0x682e6ff3,
    0x748f82ee,
    0x78a5636f,
    0x84c87814,
    0x8cc70208,
    0x90befffa,
    0xa4506ceb,
    0xbef9a3f7,
    0xc67178f2,
  ];

  static const List<int> _initialHash = <int>[
    0x6a09e667,
    0xbb67ae85,
    0x3c6ef372,
    0xa54ff53a,
    0x510e527f,
    0x9b05688c,
    0x1f83d9ab,
    0x5be0cd19,
  ];

  static const int _mask32 = 0xffffffff;

  /// Returns the lowercase 64-character hexadecimal SHA-256 digest of [input].
  static String digestHex(String input) => digestBytesHex(utf8.encode(input));

  /// Returns the lowercase 64-character hexadecimal SHA-256 digest of [bytes].
  static String digestBytesHex(List<int> bytes) {
    final digest = digestBytes(bytes);
    final buffer = StringBuffer();
    for (final byte in digest) {
      buffer.write(byte.toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }

  /// Computes the raw 32-byte SHA-256 digest of [bytes].
  static Uint8List digestBytes(List<int> bytes) {
    final bitLength = bytes.length * 8;
    final paddingLength = (56 - ((bytes.length + 1) % 64) + 64) % 64;
    final paddedLength = bytes.length + 1 + paddingLength + 8;

    final padded = Uint8List(paddedLength)
      ..setRange(0, bytes.length, bytes)
      ..[bytes.length] = 0x80;

    final highBits = (bitLength >> 32) & _mask32;
    final lowBits = bitLength & _mask32;
    final dataView = ByteData.sublistView(padded)
      ..setUint32(paddedLength - 8, highBits)
      ..setUint32(paddedLength - 4, lowBits);

    var h0 = _initialHash[0];
    var h1 = _initialHash[1];
    var h2 = _initialHash[2];
    var h3 = _initialHash[3];
    var h4 = _initialHash[4];
    var h5 = _initialHash[5];
    var h6 = _initialHash[6];
    var h7 = _initialHash[7];

    final w = Uint32List(64);
    for (var offset = 0; offset < paddedLength; offset += 64) {
      for (var i = 0; i < 16; i++) {
        w[i] = dataView.getUint32(offset + i * 4);
      }
      for (var i = 16; i < 64; i++) {
        final w15 = w[i - 15];
        final w2 = w[i - 2];
        final s0 = _rotr(w15, 7) ^ _rotr(w15, 18) ^ (w15 >> 3);
        final s1 = _rotr(w2, 17) ^ _rotr(w2, 19) ^ (w2 >> 10);
        w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & _mask32;
      }

      var a = h0;
      var b = h1;
      var c = h2;
      var d = h3;
      var e = h4;
      var f = h5;
      var g = h6;
      var h = h7;

      for (var i = 0; i < 64; i++) {
        final s1 = _rotr(e, 6) ^ _rotr(e, 11) ^ _rotr(e, 25);
        final ch = (e & f) ^ ((~e & _mask32) & g);
        final temp1 = (h + s1 + ch + _k[i] + w[i]) & _mask32;
        final s0 = _rotr(a, 2) ^ _rotr(a, 13) ^ _rotr(a, 22);
        final maj = (a & b) ^ (a & c) ^ (b & c);
        final temp2 = (s0 + maj) & _mask32;

        h = g;
        g = f;
        f = e;
        e = (d + temp1) & _mask32;
        d = c;
        c = b;
        b = a;
        a = (temp1 + temp2) & _mask32;
      }

      h0 = (h0 + a) & _mask32;
      h1 = (h1 + b) & _mask32;
      h2 = (h2 + c) & _mask32;
      h3 = (h3 + d) & _mask32;
      h4 = (h4 + e) & _mask32;
      h5 = (h5 + f) & _mask32;
      h6 = (h6 + g) & _mask32;
      h7 = (h7 + h) & _mask32;
    }

    final result = Uint8List(32);
    ByteData.sublistView(result)
      ..setUint32(0, h0)
      ..setUint32(4, h1)
      ..setUint32(8, h2)
      ..setUint32(12, h3)
      ..setUint32(16, h4)
      ..setUint32(20, h5)
      ..setUint32(24, h6)
      ..setUint32(28, h7);
    return result;
  }

  static int _rotr(int value, int shift) {
    final masked = value & _mask32;
    return ((masked >> shift) | (masked << (32 - shift))) & _mask32;
  }
}
