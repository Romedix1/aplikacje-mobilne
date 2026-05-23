import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'data/datasources/ai_remote_data_source.dart';
import 'data/datasources/pdf_local_data_source.dart';
import 'data/repositories/ai_repository_impl.dart';
import 'data/repositories/chat_history_repository.dart';
import 'presentation/blocs/chat_bloc.dart';
import 'presentation/screens/chat_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");

  final remoteDataSource = AiRemoteDataSource();
  final localDataSource = PdfLocalDataSource();

  final aiRepository = AiRepositoryImpl(
    remoteDataSource: remoteDataSource,
    localDataSource: localDataSource,
  );

  final historyRepository = ChatHistoryRepository();

  runApp(
    MyApp(aiRepository: aiRepository, historyRepository: historyRepository),
  );
}

class MyApp extends StatelessWidget {
  final AiRepositoryImpl aiRepository;
  final ChatHistoryRepository historyRepository;

  const MyApp({
    super.key,
    required this.aiRepository,
    required this.historyRepository,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AI Tutor',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: BlocProvider(
        create: (context) => ChatBloc(
          aiRepository: aiRepository,
          historyRepository: historyRepository,
        )..add(InitAppEvent()),
        child: const ChatScreen(),
      ),
    );
  }
}
