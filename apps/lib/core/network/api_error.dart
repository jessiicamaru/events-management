import 'package:dio/dio.dart';

/// What the server said when it refused a request, if it said something a person can read: the
/// text of a 4xx answer, or a problem response's detail or title. Null for anything else — a
/// timeout, a server error, or no answer — which callers describe in their own words. Toasts used
/// to show `DioException.toString()`.
String? serverMessage(Object error) {
  if (error is! DioException) return null;
  final response = error.response;
  final status = response?.statusCode;
  if (status == null || status < 400 || status >= 500) return null;

  final data = response!.data;
  final text = switch (data) {
    String s => s,
    Map m => (m['detail'] ?? m['title'] ?? m['message']),
    _ => null,
  };
  return text is String && text.trim().isNotEmpty ? text.trim() : null;
}
