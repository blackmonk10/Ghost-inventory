import 'dart:convert';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'integration_exception.dart';

class PhotoIdentificationResult {
  const PhotoIdentificationResult({
    required this.configured,
    this.name,
    this.category,
    this.condition,
  });

  final bool configured;
  final String? name;
  final String? category;
  final String? condition;

  bool get hasSuggestion {
    return [
      name,
      category,
      condition,
    ].any((value) => value != null && value.trim().isNotEmpty);
  }

  factory PhotoIdentificationResult.fromJson(Map<String, dynamic> json) {
    return PhotoIdentificationResult(
      configured: json['configured'] == true,
      name: _nullableString(json['name']),
      category: _nullableString(json['category']),
      condition: _nullableString(json['condition']),
    );
  }
}

abstract class PhotoIdentificationService {
  Future<PhotoIdentificationResult> identifyItemPhoto({
    required Uint8List imageBytes,
    required String fileName,
  });
}

class SupabasePhotoIdentificationService implements PhotoIdentificationService {
  const SupabasePhotoIdentificationService(this._client);

  final SupabaseClient _client;

  @override
  Future<PhotoIdentificationResult> identifyItemPhoto({
    required Uint8List imageBytes,
    required String fileName,
  }) async {
    try {
      final response = await _client.functions.invoke(
        'identify-item-photo',
        body: {'imageBase64': base64Encode(imageBytes), 'fileName': fileName},
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const IntegrationException(
          'Photo identification returned an invalid result.',
        );
      }

      return PhotoIdentificationResult.fromJson(data);
    } on FunctionException catch (error) {
      throw IntegrationException(_functionMessage(error));
    }
  }
}

class NoopPhotoIdentificationService implements PhotoIdentificationService {
  const NoopPhotoIdentificationService();

  @override
  Future<PhotoIdentificationResult> identifyItemPhoto({
    required Uint8List imageBytes,
    required String fileName,
  }) async {
    return const PhotoIdentificationResult(configured: false);
  }
}

String? _nullableString(Object? value) {
  return value is String && value.trim().isNotEmpty ? value.trim() : null;
}

String _functionMessage(FunctionException error) {
  final details = error.details;
  if (details is Map && details['error'] is String) {
    return details['error'] as String;
  }

  if (details is String && details.isNotEmpty) {
    return details;
  }

  return 'Photo identification failed (${error.status}).';
}
