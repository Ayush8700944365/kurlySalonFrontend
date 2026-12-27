import 'package:dio/dio.dart';
import 'package:kurly_saloon/core/errors/api_exception.dart';
import 'package:kurly_saloon/domain/models/paged_response.dart';

Future<T> runApiCall<T>(Future<T> Function() fn) async {
  try {
    return await fn();
  } on DioException catch (e) {
    throw ApiException.fromDioException(e);
  } on ApiException {
    rethrow;
  } catch (e) {
    throw ApiException(message: e.toString());
  }
}

Map<String, dynamic> asJsonMap(dynamic raw) {
  if (raw is Map<String, dynamic>) return raw;
  if (raw is Map) return Map<String, dynamic>.from(raw);
  return const {};
}

List<T> parseJsonList<T>(
  dynamic raw,
  T Function(Map<String, dynamic> item) fromJson,
) {
  if (raw is! List) return const [];
  return raw
      .whereType<Map>()
      .map((item) => fromJson(Map<String, dynamic>.from(item)))
      .toList();
}

List<T> parseFlexList<T>(
  dynamic raw,
  T Function(Map<String, dynamic> item) fromJson,
) {
  if (raw is List) return parseJsonList(raw, fromJson);
  if (raw is Map && raw['content'] is List) {
    return parseJsonList(raw['content'], fromJson);
  }
  return const [];
}

PagedResponse<T> parsePagedJson<T>(
  dynamic raw,
  T Function(Map<String, dynamic> item) fromJson,
) {
  return PagedResponse.fromJson(asJsonMap(raw), fromJson);
}
