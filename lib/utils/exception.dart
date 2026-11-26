class AuthException implements Exception {
  final int statusCode;
  final String message;
  final List<String> errors;
  AuthException({
    required this.statusCode,
    required this.message,
    required this.errors,
  });
  factory AuthException.fromJson(Map<String, dynamic> json, [int fallbackStatusCode = 400]) {
    int parsedCode = fallbackStatusCode;
    if (json['status_code'] is int) {
      parsedCode = json['status_code'];
    } else if (json['statusCode'] is int) {
      parsedCode = json['statusCode'];
    } else if (json['status'] is int) {
      parsedCode = json['status'];
    } else if (int.tryParse('${json['status_code'] ?? json['status'] ?? ''}') != null) {
      parsedCode = int.parse('${json['status_code'] ?? json['status']}');
    }

    return AuthException(
      statusCode: parsedCode,
      message: (json['message'] ?? json['error'] ?? 'An error occurred. Please try again.').toString(),
      errors: json['errors'] != null ? List<String>.from(json['errors']) : [],
    );
  }
}
