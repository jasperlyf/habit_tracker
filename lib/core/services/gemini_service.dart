import 'dart:async';
import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';

class GeminiService {
  GeminiService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<GeminiResponse> generate({
    required String prompt,
    List<GeminiMessage> history = const [],
  }) async {
    if (prompt.trim().isEmpty) {
      throw ArgumentError.value(prompt, 'prompt', 'Prompt cannot be empty');
    }

    final payload = {
      'prompt': prompt.trim(),
      if (history.isNotEmpty)
        'history': history.map((message) => message.toJson()).toList(),
    };

    FunctionResponse response;
    try {
      response = await _client.functions.invoke(
        'gemini',
        body: payload,
      );
    } on FunctionException catch (e) {
      final detail = e.reasonPhrase ??
          (e.details is String ? e.details as String : e.details?.toString());
      throw GeminiException(detail ?? 'Supabase function error (${e.status})');
    }

    final data = response.data;
    if (data == null) {
      throw const GeminiException('Empty response from Gemini function');
    }
    final json = _normalizeResponse(data);

    final error = json['error'];
    if (error != null) {
      throw GeminiException(error.toString());
    }

    return GeminiResponse.fromJson(json);
  }
}

class GeminiMessage {
  const GeminiMessage({
    required this.role,
    required this.text,
  });

  final String role;
  final String text;

  Map<String, dynamic> toJson() => {
        'role': role,
        'parts': [
          {'text': text},
        ],
      };
}

class GeminiResponse {
  GeminiResponse({
    required this.text,
    required this.raw,
  });

  final String text;
  final Map<String, dynamic> raw;

  factory GeminiResponse.fromJson(Map<String, dynamic> json) {
    return GeminiResponse(
      text: (json['text'] ?? '') as String,
      raw: Map<String, dynamic>.from(json['raw'] ?? const {}),
    );
  }
}

class GeminiException implements Exception {
  const GeminiException(this.message);
  final String message;

  @override
  String toString() => 'GeminiException: $message';
}

Map<String, dynamic> _normalizeResponse(dynamic data) {
  if (data is Map<String, dynamic>) return data;
  if (data is Map) return Map<String, dynamic>.from(data);
  if (data is String && data.trim().isNotEmpty) {
    return jsonDecode(data) as Map<String, dynamic>;
  }
  throw const GeminiException('Unexpected response from Gemini function');
}
