import 'package:flutter/material.dart';
import 'package:flip_card/flip_card.dart';
import '../../domain/repositories/ai_repository.dart';

class FlashcardsScreen extends StatefulWidget {
  final AiRepository aiRepository;
  final String pdfContext;

  const FlashcardsScreen({
    super.key,
    required this.aiRepository,
    required this.pdfContext,
  });

  @override
  State<FlashcardsScreen> createState() => _FlashcardsScreenState();
}

class _FlashcardsScreenState extends State<FlashcardsScreen> {
  late Future<List<Map<String, dynamic>>> _flashcardsFuture;

  @override
  void initState() {
    super.initState();
    _flashcardsFuture = widget.aiRepository.generateFlashcards(
      widget.pdfContext,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Fiszki z materiału')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _flashcardsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('AI analizuje tekst i układa pytania...'),
                ],
              ),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Wystąpił błąd:\n${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            );
          }

          final cards = snapshot.data ?? [];

          if (cards.isEmpty) {
            return const Center(
              child: Text('Nie udało się wygenerować fiszek.'),
            );
          }

          return PageView.builder(
            itemCount: cards.length,
            itemBuilder: (context, index) {
              final card = cards[index];
              return Padding(
                padding: const EdgeInsets.all(32.0),
                child: FlipCard(
                  direction: FlipDirection.HORIZONTAL,
                  front: _buildCard(
                    card['pytanie'] ?? 'Brak pytania',
                    Colors.blue[100]!,
                    'PYTANIE (Kliknij, aby obrócić)',
                  ),
                  back: _buildCard(
                    card['odpowiedz'] ?? 'Brak odpowiedzi',
                    Colors.green[100]!,
                    'ODPOWIEDŹ',
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildCard(String text, Color color, String label) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 4)),
        ],
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.black54,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                text,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 20),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
