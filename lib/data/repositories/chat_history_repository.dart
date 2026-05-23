import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/entities/message.dart';
import '../../domain/entities/subject.dart';

class ChatHistoryRepository {
  static const String _subjectsKey = 'chat_subjects_list';
  static const String _historyPrefix = 'chat_history_';

  Future<void> saveSubjects(List<Subject> subjects) async {
    final prefs = await SharedPreferences.getInstance();
    final String jsonString = jsonEncode(
      subjects.map((s) => s.toJson()).toList(),
    );
    await prefs.setString(_subjectsKey, jsonString);
  }

  Future<List<Subject>> loadSubjects() async {
    final prefs = await SharedPreferences.getInstance();
    final String? jsonString = prefs.getString(_subjectsKey);
    if (jsonString == null) return [];
    final List<dynamic> jsonList = jsonDecode(jsonString);
    return jsonList.map((json) => Subject.fromJson(json)).toList();
  }

  Future<void> saveHistory(String subjectId, List<Message> messages) async {
    final prefs = await SharedPreferences.getInstance();
    final String jsonString = jsonEncode(
      messages.map((m) => m.toJson()).toList(),
    );
    await prefs.setString('$_historyPrefix$subjectId', jsonString);
  }

  Future<List<Message>> loadHistory(String subjectId) async {
    final prefs = await SharedPreferences.getInstance();
    final String? jsonString = prefs.getString('$_historyPrefix$subjectId');
    if (jsonString == null) return [];
    final List<dynamic> jsonList = jsonDecode(jsonString);
    return jsonList.map((json) => Message.fromJson(json)).toList();
  }

  Future<void> deleteSubject(String subjectId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_historyPrefix$subjectId');
  }
}
