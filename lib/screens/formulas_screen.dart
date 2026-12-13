import 'package:flutter/material.dart';
import '../models/exercise_model.dart';
import 'exercise_content_screen.dart';

/// The three formula PDFs. Upload each file to assets/pdfs/ in the repo
/// using exactly these names:
///   formulas-trigonometry.pdf
///   formulas-derivative.pdf
///   formulas-integration.pdf
const List<ExerciseModel> formulaExercises = [
  ExerciseModel(id: 'formulas-trigonometry', title: 'Trigonometry'),
  ExerciseModel(id: 'formulas-derivative', title: 'Derivative'),
  ExerciseModel(id: 'formulas-integration', title: 'Integration'),
];

IconData _iconFor(String id) {
  switch (id) {
    case 'formulas-trigonometry':
      return Icons.change_history_rounded;
    case 'formulas-derivative':
      return Icons.show_chart_rounded;
    default:
      return Icons.functions_rounded;
  }
}

/// Card shown on the Home screen, below the class buttons.
class FormulasCard extends StatelessWidget {
  const FormulasCard({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      color: scheme.surfaceContainerHighest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
              child: Row(
                children: [
                  const Icon(Icons.calculate_outlined, size: 26),
                  const SizedBox(width: 10),
                  Text(
                    'Formulas',
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            for (final ex in formulaExercises)
              ListTile(
                leading: Icon(_iconFor(ex.id)),
                title: Text(ex.title),
                trailing: const Icon(Icons.chevron_right_rounded),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ExerciseContentScreen(
                      chapterTitle: 'Formulas',
                      exercise: ex,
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
