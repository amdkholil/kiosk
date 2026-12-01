import '../../core/async/cancellation.dart';
import '../../domain/checkin/visitor.dart';

enum CrmErrorKind {
  missingCredentials,
  timeout,
  connection,
  http,
  invalidResponse,
  cancelled,
}

class CrmException implements Exception {
  CrmException({
    required this.kind,
    required this.message,
    this.statusCode,
  });

  final CrmErrorKind kind;
  final String message;
  final int? statusCode;

  @override
  String toString() => 'CrmException(${kind.name}): $message';
}

abstract class CrmClient {
  Future<VisitorDetail> getVisitorDetail(
    String code, {
    CancellationToken? cancelToken,
  });

  Future<void> updateStatus(
    StatusUpdate update, {
    CancellationToken? cancelToken,
  });
}
