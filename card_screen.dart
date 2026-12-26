import 'package:flutter/material.dart';

import '../models/chapter_model.dart';
import '../models/exercise_model.dart';
import '../services/app_state.dart';
import '../widgets/chapter_card.dart';
import '../widgets/exercise_card.dart';
import 'exercise_content_screen.dart';
import 'exercise_screen.dart';

/// Firebase ke naye card ka page. "chapters" ho to class ki tarah
/// chapter list, "exercises" ho to seedhi PDF list.
class CardScreen extends StatelessWidget {
  final Map<String, dynamic> card;

  const CardScreen({super.key, required this.card});

  /// Ghalat JSON wala item chhor diya jata hai (app crash nahi hoti).
  List<T> _read<T>(String key, T Function(Map<String, dynamic>) from) {
    final out = <T>[];
    final list = card[key];
    if (list is! List) return out;
    for (final item in list) {
      try {
        out.add(from(item as Map<String, dynamic>));
      } catch (e) {
        debugPrint('home_cards: $e');
      }
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final title = '${card['title'] ?? ''}';
    final chapters = _read('chapters', ChapterModel.fromJson);
    final exercises = _read('exercises', ExerciseModel.fromJson);

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: AnimatedBuilder(
        animation: AppState.instance,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.only(top: 8, bottom: 24),
          children: [
            for (final chapter in chapters)
              ChapterCard(
                chapter: chapter,
                isBookmarked: AppState.instance.isBookmarked(chapter.id),
                onBookmarkTap: () =>
                    AppState.instance.toggleBookmark(chapter.id),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ExerciseScreen(
                      classDisplayName: title,
                      chapter: chapter,
                    ),
                  ),
                ),
              ),
            for (final exercise in exercises)
              ExerciseCard(
                exercise: exercise,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ExerciseContentScreen(
                      chapterTitle: title,
                      exercise: exercise,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
