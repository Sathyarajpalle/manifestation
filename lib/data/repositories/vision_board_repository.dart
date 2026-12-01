import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/vision_board.dart';

class VisionBoardRepository {
  static const _key = 'manifest.visionBoards.v1';
  Future<List<VisionBoard>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    try {
      return (jsonDecode(raw) as List<dynamic>)
          .map((item) => VisionBoard.fromJson(item as Map<String, dynamic>)).toList();
    } catch (_) { return []; }
  }
  Future<void> save(List<VisionBoard> boards) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(boards.map((board) => board.toJson()).toList()));
  }
}
