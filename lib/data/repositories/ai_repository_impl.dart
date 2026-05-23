import '../../domain/entities/message.dart';
import '../../domain/repositories/ai_repository.dart';
import '../datasources/ai_remote_data_source.dart';
import '../datasources/pdf_local_data_source.dart';

class AiRepositoryImpl implements AiRepository {
  final AiRemoteDataSource remoteDataSource;
  final PdfLocalDataSource localDataSource;

  AiRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  @override
  Stream<String> sendMessageStream(List<Message> messages) {
    return remoteDataSource.sendMessageStream(messages);
  }

  @override
  Future<String> extractTextFromPdf(List<int> bytes) {
    return localDataSource.extractText(bytes);
  }

  @override
  Future<List<Map<String, dynamic>>> generateFlashcards(String contextText) {
    return remoteDataSource.generateFlashcards(contextText);
  }
}
