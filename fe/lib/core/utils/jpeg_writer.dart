import 'dart:typed_data';

/// Bảng mã Huffman dựng từ số mã theo độ dài 1..16 bit ([counts]) và ký hiệu ([values]).
class JpegHuffman {
  JpegHuffman(List<int> counts, List<int> values) {
    var code = 0;
    var k = 0;
    for (var length = 1; length <= 16; length++) {
      for (var i = 0; i < counts[length - 1]; i++) {
        codes[values[k]] = code++;
        sizes[values[k++]] = length;
      }
      code <<= 1;
    }
  }

  final Int32List codes = Int32List(256);
  final Int32List sizes = Int32List(256);
}

/// Bộ ghi byte / bit của tệp JPEG, tự nới bộ đệm.
class JpegWriter {
  Uint8List _out = Uint8List(1 << 16);
  int _length = 0;
  int _acc = 0;
  int _bits = 0;

  /// Ghi [size] bit thấp của [value]; byte 0xFF trong dữ liệu ảnh phải kèm 0x00.
  void bits(int value, int size) {
    _acc = (_acc << size) | (value & ((1 << size) - 1));
    _bits += size;
    while (_bits >= 8) {
      final b = (_acc >> (_bits - 8)) & 0xFF;
      byte(b);
      if (b == 0xFF) byte(0);
      _bits -= 8;
    }
    _acc &= (1 << _bits) - 1;
  }

  /// Mã Huffman của (số 0 đứng trước [zeros], số bit của [value]) rồi các bit của [value].
  void value(JpegHuffman table, int zeros, int value) {
    var size = 0;
    for (var a = value.abs(); a > 0; a >>= 1) {
      size++;
    }
    final symbol = (zeros << 4) + size;
    bits(table.codes[symbol], table.sizes[symbol]);
    if (size > 0) bits(value >= 0 ? value : value + (1 << size) - 1, size);
  }

  /// Lấp byte cuối của dữ liệu ảnh bằng bit 1.
  void flushBits() {
    if (_bits > 0) bits((1 << (8 - _bits)) - 1, 8 - _bits);
  }

  void word(int value) => bytes([value >> 8, value & 0xFF]);

  void bytes(List<int> values) {
    for (final v in values) {
      byte(v);
    }
  }

  void byte(int value) {
    if (_length == _out.length) {
      _out = Uint8List(_out.length * 2)..setRange(0, _length, _out);
    }
    _out[_length++] = value;
  }

  Uint8List takeBytes() => _out.sublist(0, _length);
}
