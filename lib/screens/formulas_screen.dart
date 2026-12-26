import 'package:flutter/material.dart';
import '../models/exercise_model.dart';
import '../widgets/class_button.dart';
import '../widgets/exercise_card.dart';
import 'exercise_content_screen.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../ads/banner_ad_box.dart';
import '../services/remote_config.dart';

/// The three formula PDFs. Upload each file to assets/pdfs/ in the repo
/// using exactly these names:
///   formulas-trigonometry.pdf
///   formulas-derivative.pdf
///   formulas-integration.pdf
const _builtIn = [
  ExerciseModel(id: 'formulas-trigonometry', title: 'Trigonometry'),
  ExerciseModel(id: 'formulas-derivative', title: 'Derivative'),
  ExerciseModel(id: 'formulas-integration', title: 'Integration'),
];

/// Firebase ki "formulas" list; khali ho to upar wali.
List<ExerciseModel> get formulaExercises {
  try {
    final items = Remote.list('formulas').map(ExerciseModel.fromJson).toList();
    return items.isEmpty ? _builtIn : items;
  } catch (_) {
    return _builtIn;
  }
}

/// Big gradient "Formulas" button for the Home screen, styled like the
/// Class 9 / 10 / 11 / 12 buttons but in its own (purple) color.
class FormulasButton extends StatelessWidget {
  const FormulasButton({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: ClassButton(
        emoji: '📐',
        label: 'Formulas',
        gradientColors: const [Color(0xFF6A1B9A), Color(0xFFBA68C8)],
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const FormulasScreen()),
          );
        },
      ),
    );
  }
}

/// Lists the three formula topics. Each opens its own PDF.
class FormulasScreen extends StatelessWidget {
  const FormulasScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Formulas')),
      body: RemoteBuilder(builder: (context) => ListView.builder(
        padding: const EdgeInsets.only(top: 12, bottom: 24),
        itemCount: formulaExercises.length + 1,
        itemBuilder: (context, index) {
          if (index == formulaExercises.length) {
            return const Padding(
              padding: EdgeInsets.only(top: 32),
              child: BannerAdBox(size: AdSize.mediumRectangle),
            );
          }
          final exercise = formulaExercises[index];
          return ExerciseCard(
            exercise: exercise,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ExerciseContentScreen(
                    chapterTitle: 'Formulas',
                    exercise: exercise,
                  ),
                ),
              );
            },
          );
        },
      )),
    );
  }
}
