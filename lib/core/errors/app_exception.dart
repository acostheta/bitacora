class AppException implements Exception {
  const AppException(this.message, {this.code, this.cause});

  final String message;
  final String? code;
  final Object? cause;

  factory AppException.from(Object error, {String? fallback}) {
    if (error is AppException) return error;
    return AppException(
      fallback ?? 'Ocurrió un error inesperado. Intenta de nuevo.',
      cause: error,
    );
  }

  @override
  String toString() => message;
}
