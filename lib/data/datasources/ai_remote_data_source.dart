import '../../domain/entities/message.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class AiRemoteDataSource {
  final String apiKey = dotenv.env['GROQ_API_KEY'] ?? 'BRAK_KLUCZA';
  final String endpoint = 'https://api.groq.com/openai/v1/chat/completions';

  Stream<String> sendMessageStream(List<Message> messages) async* {
    final apiMessages = messages
        .map((m) => {'role': m.role, 'content': m.content})
        .toList();

    final request = http.Request('POST', Uri.parse(endpoint))
      ..headers.addAll({
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $apiKey',
      })
      ..body = jsonEncode({
        'model': 'llama-3.3-70b-versatile',
        'messages': apiMessages,
        'stream': true,
      });

    final response = await http.Client().send(request);

    if (response.statusCode != 200) {
      final errorBody = await response.stream.bytesToString();
      throw Exception(
        'Błąd API: ${response.statusCode}\nSzczegóły: $errorBody',
      );
    }

    await for (final chunk in response.stream.transform(utf8.decoder)) {
      final lines = chunk.split('\n');
      for (final line in lines) {
        if (line.trim().isEmpty) continue;
        if (line.startsWith('data: ') && !line.contains('[DONE]')) {
          try {
            final data = line.substring(6);
            final json = jsonDecode(data);
            final delta = json['choices'][0]['delta']['content'];
            if (delta != null) yield delta;
          } catch (_) {}
        }
      }
    }
  }

  Future<List<Map<String, dynamic>>> generateFlashcards(
    String contextText,
  ) async {
    final request = http.Request('POST', Uri.parse(endpoint))
      ..headers.addAll({
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $apiKey',
      })
      ..body = jsonEncode({
        'model': 'llama-3.3-70b-versatile',
        'messages': [
          {
            'role': 'system',
            'content':
                '''Wygeneruj 5 fiszek edukacyjnych na podstawie poniższego tekstu. 
                  Zwróć TYLKO poprawny kod JSON w formie tablicy obiektów. Żadnego tekstu przed i po.
                  Format: [{"pytanie": "Pytanie 1?", "odpowiedz": "Odpowiedź 1"}]''',
          },
          {'role': 'user', 'content': contextText},
        ],
        'stream': false,
      });

    final response = await http.Client().send(request);
    if (response.statusCode != 200)
      throw Exception('Błąd API: ${response.statusCode}');

    final responseBody = await response.stream.bytesToString();
    final jsonResponse = jsonDecode(responseBody);
    final rawContent = jsonResponse['choices'][0]['message']['content'];

    final cleanJson = rawContent
        .replaceAll('```json', '')
        .replaceAll('```', '')
        .trim();
    final List<dynamic> parsedList = jsonDecode(cleanJson);
    return parsedList.map((e) => e as Map<String, dynamic>).toList();
  }
}
