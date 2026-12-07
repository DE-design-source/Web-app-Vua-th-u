/// Lỗi chung khi gọi máy chủ; [message] và [fields] hiện được cho người dùng.
class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.code = 'unknown',
    this.status = 0,
    this.fields = const {},
  });

  const ApiException.network()
    : this(
        'Không kết nối được máy chủ. Kiểm tra mạng rồi thử lại.',
        code: 'network',
      );

  const ApiException.timeout()
    : this('Máy chủ phản hồi quá lâu, thử lại sau.', code: 'timeout');

  const ApiException.badData()
    : this('Dữ liệu máy chủ trả về không đúng.', code: 'bad_data');

  final String message;
  final String code;
  final int status;
  final Map<String, String> fields;

  bool get isUnauthorized => status == 401;

  @override
  String toString() => 'ApiException($status, $code)';
}

/// Câu báo hiện cho người dùng từ một lỗi bất kỳ.
String errorText(Object error) =>
    error is ApiException ? error.message : 'Có lỗi xảy ra, thử lại sau.';
