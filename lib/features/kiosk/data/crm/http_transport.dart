import '../../../../core/async/cancellation.dart';

class HttpResponseData {
  const HttpResponseData({
    required this.statusCode,
    required this.body,
    this.headers = const <String, String>{},
  });

  final int statusCode;
  final String body;
  final Map<String, String> headers;
}

abstract class HttpTransport {
  Future<HttpResponseData> get(
    Uri url, {
    required Duration timeout,
    Map<String, String>? headers,
    String? basicAuth,
    CancellationToken? cancelToken,
  });

  Future<HttpResponseData> put(
    Uri url, {
    required String body,
    required Duration timeout,
    Map<String, String>? headers,
    String? basicAuth,
    CancellationToken? cancelToken,
  });
}

class TransportException implements Exception {
  TransportException(this.message);

  final String message;

  @override
  String toString() => 'TransportException: $message';
}

class TransportTimeoutException extends TransportException {
  TransportTimeoutException(super.message);
}

class TransportConnectionException extends TransportException {
  TransportConnectionException(super.message);
}

class TransportCancelledException extends TransportException {
  TransportCancelledException(super.message);
}
