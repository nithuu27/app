enum AuthErrorCode {
  emailAlreadyExists,
  invalidCredentials,
  userNotFound,
  emailNotVerified,
  weakPassword,
  invalidEmail,
  invalidCode,
  codeExpired,
  tooManyRequests,
  sessionExpired,
  networkError,
  notAuthenticated,
  backendError,
}

class AuthException implements Exception {
  const AuthException(this.code, this.message);

  final AuthErrorCode code;
  final String message;

  @override
  String toString() => 'AuthException($code): $message';
}
