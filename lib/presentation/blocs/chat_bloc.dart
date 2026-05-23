import 'dart:io';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:file_picker/file_picker.dart';
import '../../domain/entities/message.dart';
import '../../domain/entities/subject.dart';
import '../../domain/repositories/ai_repository.dart';
import '../../data/repositories/chat_history_repository.dart';

abstract class ChatEvent extends Equatable {
  @override
  List<Object> get props => [];
}

class InitAppEvent extends ChatEvent {}

class AddSubjectEvent extends ChatEvent {
  final String name;
  AddSubjectEvent(this.name);
}

class SelectSubjectEvent extends ChatEvent {
  final Subject subject;
  SelectSubjectEvent(this.subject);
}

class DeleteSubjectEvent extends ChatEvent {
  final String id;
  DeleteSubjectEvent(this.id);
}

class LoadPdfEvent extends ChatEvent {}

class SendMessageEvent extends ChatEvent {
  final String text;
  SendMessageEvent(this.text);
}

class _StreamChunkReceived extends ChatEvent {
  final String chunk;
  _StreamChunkReceived(this.chunk);
}

class ToggleQuizModeEvent extends ChatEvent {
  final bool isQuiz;
  ToggleQuizModeEvent(this.isQuiz);
}

class ChatState extends Equatable {
  final List<Subject> subjects;
  final Subject? activeSubject;
  final List<Message> messages;
  final bool isPdfLoaded;
  final bool isLoading;
  final bool isQuizMode;

  const ChatState({
    this.subjects = const [],
    this.activeSubject,
    this.messages = const [],
    this.isPdfLoaded = false,
    this.isLoading = false,
    this.isQuizMode = false,
  });

  ChatState copyWith({
    List<Subject>? subjects,
    Subject? activeSubject,
    List<Message>? messages,
    bool? isPdfLoaded,
    bool? isLoading,
    bool? isQuizMode,
  }) {
    return ChatState(
      subjects: subjects ?? this.subjects,
      activeSubject: activeSubject ?? this.activeSubject,
      messages: messages ?? this.messages,
      isPdfLoaded: isPdfLoaded ?? this.isPdfLoaded,
      isLoading: isLoading ?? this.isLoading,
      isQuizMode: isQuizMode ?? this.isQuizMode,
    );
  }

  @override
  List<Object?> get props => [
    subjects,
    activeSubject,
    messages,
    isPdfLoaded,
    isLoading,
    isQuizMode,
  ];
}

class ChatBloc extends Bloc<ChatEvent, ChatState> {
  final AiRepository aiRepository;
  final ChatHistoryRepository historyRepository;
  String _pdfContext = "";

  ChatBloc({required this.aiRepository, required this.historyRepository})
    : super(const ChatState()) {
    on<InitAppEvent>(_onInitApp);
    on<AddSubjectEvent>(_onAddSubject);
    on<SelectSubjectEvent>(_onSelectSubject);
    on<DeleteSubjectEvent>(_onDeleteSubject);
    on<LoadPdfEvent>(_onLoadPdf);
    on<SendMessageEvent>(_onSendMessage);
    on<_StreamChunkReceived>(_onChunkReceived);
    on<ToggleQuizModeEvent>(_onToggleQuizMode);
  }

  Future<void> _onInitApp(InitAppEvent event, Emitter<ChatState> emit) async {
    final subjects = await historyRepository.loadSubjects();
    if (subjects.isNotEmpty) {
      final firstSubject = subjects.first;
      final history = await historyRepository.loadHistory(firstSubject.id);
      final hasPdf = history.isNotEmpty && history.first.role == 'system';
      emit(
        state.copyWith(
          subjects: subjects,
          activeSubject: firstSubject,
          messages: history,
          isPdfLoaded: hasPdf,
        ),
      );
    } else {
      emit(state.copyWith(subjects: subjects));
    }
  }

  Future<void> _onAddSubject(
    AddSubjectEvent event,
    Emitter<ChatState> emit,
  ) async {
    final newSubject = Subject(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: event.name,
    );
    final updatedSubjects = List<Subject>.from(state.subjects)..add(newSubject);

    await historyRepository.saveSubjects(updatedSubjects);

    emit(
      state.copyWith(
        subjects: updatedSubjects,
        activeSubject: newSubject,
        messages: [],
        isPdfLoaded: false,
      ),
    );
  }

  Future<void> _onSelectSubject(
    SelectSubjectEvent event,
    Emitter<ChatState> emit,
  ) async {
    final history = await historyRepository.loadHistory(event.subject.id);
    final hasPdf = history.isNotEmpty && history.first.role == 'system';

    emit(
      state.copyWith(
        activeSubject: event.subject,
        messages: history,
        isPdfLoaded: hasPdf,
        isQuizMode: false,
      ),
    );
  }

  Future<void> _onDeleteSubject(
    DeleteSubjectEvent event,
    Emitter<ChatState> emit,
  ) async {
    final updatedSubjects = List<Subject>.from(state.subjects)
      ..removeWhere((s) => s.id == event.id);
    await historyRepository.saveSubjects(updatedSubjects);
    await historyRepository.deleteSubject(event.id);

    if (state.activeSubject?.id == event.id) {
      if (updatedSubjects.isNotEmpty) {
        add(SelectSubjectEvent(updatedSubjects.first));
      } else {
        emit(const ChatState());
      }
    } else {
      emit(state.copyWith(subjects: updatedSubjects));
    }
  }

  Message _generateSystemMessage(bool isQuiz) {
    if (isQuiz) {
      return Message(
        role: 'system',
        content:
            'Jesteś bezlitosnym egzaminatorem. Na podstawie dostarczonego tekstu zadaj mi JEDNO konkretne pytanie sprawdzające wiedzę. Poczekaj na moją odpowiedź. Gdy odpowiem, oceń moją odpowiedź, a następnie zadaj KOLEJNE pytanie. Tekst: $_pdfContext',
      );
    } else {
      return Message(
        role: 'system',
        content:
            'Jesteś tutorem. Odpowiadaj wyłącznie na podstawie dostarczonego tekstu. Tekst: $_pdfContext',
      );
    }
  }

  void _onToggleQuizMode(ToggleQuizModeEvent event, Emitter<ChatState> emit) {
    if (!state.isPdfLoaded || state.activeSubject == null) return;
    final systemMessage = _generateSystemMessage(event.isQuiz);
    final modeName = event.isQuiz ? "ODPYTYWANIA" : "CZATU";
    final resetMessages = [
      systemMessage,
      Message(
        role: 'assistant',
        content:
            '🔄 Przełączono na tryb $modeName. Oczekuj na pytanie od AI lub zadaj własne.',
      ),
    ];

    emit(state.copyWith(messages: resetMessages, isQuizMode: event.isQuiz));
    historyRepository.saveHistory(state.activeSubject!.id, resetMessages);
  }

  Future<void> _onLoadPdf(LoadPdfEvent event, Emitter<ChatState> emit) async {
    if (state.activeSubject == null) return;
    emit(state.copyWith(isLoading: true));
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        withData: true,
      );
      if (result != null && result.files.single.bytes != null) {
        _pdfContext = await aiRepository.extractTextFromPdf(
          result.files.single.bytes!,
        );
        final systemMessage = _generateSystemMessage(state.isQuizMode);
        final updatedMessages = List<Message>.from(state.messages);

        if (updatedMessages.isNotEmpty &&
            updatedMessages.first.role == 'system') {
          updatedMessages[0] = systemMessage;
        } else {
          updatedMessages.insert(0, systemMessage);
        }

        updatedMessages.add(
          Message(
            role: 'assistant',
            content: '📄 Plik PDF załadowany do tego przedmiotu.',
          ),
        );

        emit(
          state.copyWith(
            messages: updatedMessages,
            isPdfLoaded: true,
            isLoading: false,
          ),
        );
        historyRepository.saveHistory(state.activeSubject!.id, updatedMessages);
      } else {
        emit(state.copyWith(isLoading: false));
      }
    } catch (e) {
      emit(state.copyWith(isLoading: false));
    }
  }

  Future<void> _onSendMessage(
    SendMessageEvent event,
    Emitter<ChatState> emit,
  ) async {
    if (event.text.isEmpty || state.activeSubject == null) return;

    final userMessage = Message(role: 'user', content: event.text);
    final apiMessages = List<Message>.from(state.messages)..add(userMessage);
    final uiMessages = List<Message>.from(apiMessages)
      ..add(Message(role: 'assistant', content: ''));

    emit(state.copyWith(messages: uiMessages, isLoading: true));

    try {
      final stream = aiRepository.sendMessageStream(apiMessages);
      await for (final chunk in stream) {
        add(_StreamChunkReceived(chunk));
      }
      historyRepository.saveHistory(state.activeSubject!.id, state.messages);
      emit(state.copyWith(isLoading: false));
    } catch (e) {
      emit(state.copyWith(isLoading: false));
    }
  }

  void _onChunkReceived(_StreamChunkReceived event, Emitter<ChatState> emit) {
    final currentMessages = List<Message>.from(state.messages);
    final lastMessage = currentMessages.last;
    currentMessages[currentMessages.length - 1] = Message(
      role: lastMessage.role,
      content: lastMessage.content + event.chunk,
    );
    emit(state.copyWith(messages: currentMessages));
  }
}
