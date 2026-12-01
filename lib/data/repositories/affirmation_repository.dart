import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/affirmation.dart';

class AffirmationRepository {
  static const _storageKey = 'manifest.affirmations.v1';

  Future<List<Affirmation>> load() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_storageKey);
    if (raw == null || raw.isEmpty) return _starterAffirmations;
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((item) => Affirmation.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      // Preserve app usability if an older or damaged value is encountered.
      return _starterAffirmations;
    }
  }

  Future<void> save(List<Affirmation> affirmations) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _storageKey,
      jsonEncode(affirmations.map((item) => item.toJson()).toList()),
    );
  }

  static final _starterAffirmations = <Affirmation>[
    Affirmation(
      id: 'starter-1',
      text: 'I am becoming more disciplined every day.',
      createdAt: DateTime(2026, 1, 1),
      category: 'Growth',
    ),
    Affirmation(
      id: 'starter-2',
      text: 'I am capable of learning, growing and achieving my goals.',
      createdAt: DateTime(2026, 1, 1),
      category: 'Confidence',
    ),
    Affirmation(
      id: 'starter-3',
      text: 'I make space for peace, kindness and happiness.',
      createdAt: DateTime(2026, 1, 1),
      category: 'Wellbeing',
    ),
  ];
}
