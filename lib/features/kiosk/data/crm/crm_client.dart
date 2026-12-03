import '../../../../core/async/cancellation.dart';
import '../../domain/visitor.dart';

enum CrmErrorKind {
  missingCredentials,
  timeout,
  connection,
  http,
  invalidResponse,
  cancelled,
  visitorRejected,
  visitorNotFound,
  notAuthenticated,
  restrictedAreaActive,
}

class CrmException implements Exception {
  CrmException({
    required this.kind,
    required this.message,
    this.statusCode,
    this.visitor,
    this.serverStatus,
  });

  final CrmErrorKind kind;
  final String message;
  final int? statusCode;
  final VisitorDetail? visitor;
  final String? serverStatus;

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
