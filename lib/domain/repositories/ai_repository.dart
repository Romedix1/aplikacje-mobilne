import '../entities/message.dart';

abstract class AiRepository {
  Stream<String> sendMessageStream(List<Message> messages);
  Future<String> extractTextFromPdf(List<int> bytes);
  Future<List<Map<String, dynamic>>> generateFlashcards(String contextText);
}
