import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../blocs/chat_bloc.dart';
import 'flashcards_screen.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final TextEditingController _subjectController = TextEditingController();

  void _showAddSubjectDialog(ChatBloc bloc) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Nowy przedmiot / czat'),
        content: TextField(
          controller: _subjectController,
          decoration: const InputDecoration(
            hintText: 'np. Matematyka Dyskretna',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Anuluj'),
          ),
          TextButton(
            onPressed: () {
              if (_subjectController.text.isNotEmpty) {
                bloc.add(AddSubjectEvent(_subjectController.text));
                _subjectController.clear();
              }
              Navigator.pop(dialogContext);
            },
            child: const Text('Utwórz'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: BlocBuilder<ChatBloc, ChatState>(
          builder: (context, state) {
            return Text(
              state.activeSubject?.name ?? 'Wybierz przedmiot',
              style: const TextStyle(fontSize: 18),
            );
          },
        ),
        actions: [
          BlocBuilder<ChatBloc, ChatState>(
            builder: (context, state) {
              if (!state.isPdfLoaded) return const SizedBox.shrink();
              return Row(
                children: [
                  Text(
                    state.isQuizMode ? 'Tryb: Quiz' : 'Tryb: Czat',
                    style: const TextStyle(fontSize: 12),
                  ),
                  Switch(
                    value: state.isQuizMode,
                    activeColor: Colors.deepPurple,
                    onChanged: (value) => context.read<ChatBloc>().add(
                      ToggleQuizModeEvent(value),
                    ),
                  ),
                ],
              );
            },
          ),
          BlocBuilder<ChatBloc, ChatState>(
            builder: (context, state) {
              if (state.activeSubject == null) return const SizedBox.shrink();
              return IconButton(
                icon: Icon(
                  state.isPdfLoaded ? Icons.picture_as_pdf : Icons.upload_file,
                ),
                color: state.isPdfLoaded ? Colors.green : Colors.black,
                onPressed: () => context.read<ChatBloc>().add(LoadPdfEvent()),
                tooltip: 'Wgraj plik PDF',
              );
            },
          ),
        ],
      ),
      drawer: Drawer(
        child: BlocBuilder<ChatBloc, ChatState>(
          builder: (context, state) {
            return Column(
              children: [
                const DrawerHeader(
                  decoration: BoxDecoration(color: Colors.blue),
                  child: Center(
                    child: Text(
                      'Twoje Przedmioty',
                      style: TextStyle(color: Colors.white, fontSize: 20),
                    ),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.add, color: Colors.blue),
                  title: const Text(
                    'Nowy przedmiot',
                    style: TextStyle(
                      color: Colors.blue,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onTap: () {
                    final bloc = context.read<ChatBloc>();
                    Navigator.pop(context);
                    _showAddSubjectDialog(bloc);
                  },
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.style, color: Colors.purple),
                  title: const Text(
                    'Wygeneruj Fiszki',
                    style: TextStyle(
                      color: Colors.purple,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onTap: () {
                    final bloc = context.read<ChatBloc>();
                    final currentState = bloc.state;

                    if (!currentState.isPdfLoaded ||
                        currentState.messages.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Najpierw załaduj plik PDF dla tego przedmiotu!',
                          ),
                        ),
                      );
                      return;
                    }

                    final systemPrompt = currentState.messages.first.content;
                    Navigator.pop(context);

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => FlashcardsScreen(
                          aiRepository: bloc.aiRepository,
                          pdfContext: systemPrompt,
                        ),
                      ),
                    );
                  },
                ),
                const Divider(),
                Expanded(
                  child: ListView.builder(
                    itemCount: state.subjects.length,
                    itemBuilder: (context, index) {
                      final subject = state.subjects[index];
                      final isSelected = state.activeSubject?.id == subject.id;

                      return ListTile(
                        leading: const Icon(Icons.chat_bubble_outline),
                        title: Text(
                          subject.name,
                          style: TextStyle(
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                        selected: isSelected,
                        selectedTileColor: Colors.blue[100],
                        onTap: () {
                          context.read<ChatBloc>().add(
                            SelectSubjectEvent(subject),
                          );
                          Navigator.pop(context);
                        },
                        trailing: IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.red,
                          ),
                          onPressed: () {
                            context.read<ChatBloc>().add(
                              DeleteSubjectEvent(subject.id),
                            );
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
      body: BlocBuilder<ChatBloc, ChatState>(
        builder: (context, state) {
          if (state.activeSubject == null) {
            return const Center(
              child: Text('⬅️ Otwórz menu boczne i utwórz pierwszy przedmiot.'),
            );
          }

          final displayMessages = state.messages
              .where((m) => m.role != 'system')
              .toList();

          return Column(
            children: [
              Expanded(
                child: displayMessages.isEmpty
                    ? const Center(
                        child: Text(
                          'Załaduj PDF dla tego przedmiotu i zadaj pytanie.',
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: displayMessages.length,
                        itemBuilder: (context, index) {
                          final msg = displayMessages[index];
                          final isUser = msg.role == 'user';
                          return Align(
                            alignment: isUser
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: isUser
                                    ? Colors.blue[100]
                                    : (state.isQuizMode
                                          ? Colors.deepPurple[100]
                                          : Colors.grey[200]),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(msg.content),
                            ),
                          );
                        },
                      ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        decoration: const InputDecoration(
                          hintText: 'Wpisz wiadomość...',
                          border: OutlineInputBorder(),
                        ),
                        onSubmitted: (value) {
                          context.read<ChatBloc>().add(SendMessageEvent(value));
                          _messageController.clear();
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: state.isLoading
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.send),
                      onPressed: state.isLoading
                          ? null
                          : () {
                              context.read<ChatBloc>().add(
                                SendMessageEvent(_messageController.text),
                              );
                              _messageController.clear();
                            },
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
