class PatientApiException implements Exception {
  const PatientApiException(
    this.message, {
    this.statusCode,
    this.errors = const {},
  });

  final String message;
  final int? statusCode;
  final Map<String, List<String>> errors;

  @override
  String toString() => message;
}

class PatientValidationException extends PatientApiException {
  const PatientValidationException(
    super.message, {
    super.statusCode = 422,
    super.errors,
  });
}

class PatientUnauthorizedException extends PatientApiException {
  const PatientUnauthorizedException(super.message) : super(statusCode: 401);
}

class PatientForbiddenException extends PatientApiException {
  const PatientForbiddenException(super.message) : super(statusCode: 403);
}

class PatientNetworkException extends PatientApiException {
  const PatientNetworkException(super.message);
}

class PatientTimeoutException extends PatientApiException {
  const PatientTimeoutException(super.message);
}
