import 'package:flutter/material.dart';

class FormulaTopic {
  final String title;
  final IconData icon;
  final List<String> formulas;
  const FormulaTopic(this.title, this.icon, this.formulas);
}

const _topics = <FormulaTopic>[
  FormulaTopic('Integration', Icons.functions_rounded, [
    '∫ xⁿ dx = xⁿ⁺¹ / (n+1) + C   (n ≠ −1)',
    '∫ 1/x dx = ln|x| + C',
    '∫ eˣ dx = eˣ + C',
    '∫ aˣ dx = aˣ / ln a + C',
    '∫ sin x dx = −cos x + C',
    '∫ cos x dx = sin x + C',
    '∫ sec²x dx = tan x + C',
    '∫ csc²x dx = −cot x + C',
    '∫ sec x tan x dx = sec x + C',
    '∫ csc x cot x dx = −csc x + C',
    '∫ tan x dx = ln|sec x| + C',
    '∫ cot x dx = ln|sin x| + C',
    '∫ sec x dx = ln|sec x + tan x| + C',
    '∫ csc x dx = ln|csc x − cot x| + C',
    '∫ dx / (a² + x²) = (1/a) tan⁻¹(x/a) + C',
    '∫ dx / √(a² − x²) = sin⁻¹(x/a) + C',
    'By parts: ∫ u dv = uv − ∫ v du',
  ]),
  FormulaTopic('Differentiation', Icons.show_chart_rounded, [
    'd/dx (c) = 0',
    'd/dx (xⁿ) = n xⁿ⁻¹',
    'd/dx (eˣ) = eˣ',
    'd/dx (aˣ) = aˣ ln a',
    'd/dx (ln x) = 1/x',
    'd/dx (sin x) = cos x',
    'd/dx (cos x) = −sin x',
    'd/dx (tan x) = sec²x',
    'd/dx (cot x) = −csc²x',
    'd/dx (sec x) = sec x tan x',
    'd/dx (csc x) = −csc x cot x',
    'd/dx (sin⁻¹x) = 1 / √(1 − x²)',
    'd/dx (cos⁻¹x) = −1 / √(1 − x²)',
    'd/dx (tan⁻¹x) = 1 / (1 + x²)',
    'Product rule: (uv)′ = u′v + uv′',
    'Quotient rule: (u/v)′ = (u′v − uv′) / v²',
    'Chain rule: d/dx f(g(x)) = f′(g(x)) · g′(x)',
  ]),
  FormulaTopic('Trigonometry', Icons.change_history_rounded, [
    'sin²θ + cos²θ = 1',
    '1 + tan²θ = sec²θ',
    '1 + cot²θ = csc²θ',
    'sin(A ± B) = sinA cosB ± cosA sinB',
    'cos(A ± B) = cosA cosB ∓ sinA sinB',
    'tan(A ± B) = (tanA ± tanB) / (1 ∓ tanA tanB)',
    'sin 2θ = 2 sinθ cosθ',
    'cos 2θ = cos²θ − sin²θ = 2cos²θ − 1 = 1 − 2sin²θ',
    'tan 2θ = 2 tanθ / (1 − tan²θ)',
    'sin 3θ = 3 sinθ − 4 sin³θ',
    'cos 3θ = 4 cos³θ − 3 cosθ',
    'sin²θ = (1 − cos 2θ) / 2',
    'cos²θ = (1 + cos 2θ) / 2',
    'sinA + sinB = 2 sin((A+B)/2) cos((A−B)/2)',
    'cosA + cosB = 2 cos((A+B)/2) cos((A−B)/2)',
    'Law of sines: a/sinA = b/sinB = c/sinC = 2R',
  ]),
];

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
            for (final topic in _topics)
              ListTile(
                leading: Icon(topic.icon),
                title: Text(topic.title),
                trailing: const Icon(Icons.chevron_right_rounded),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => FormulasScreen(topic: topic),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Shows the list of formulas for one topic.
class FormulasScreen extends StatelessWidget {
  final FormulaTopic topic;
  const FormulasScreen({super.key, required this.topic});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(topic.title)),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: topic.formulas.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) => Card(
          elevation: 0,
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              topic.formulas[i],
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
        ),
      ),
    );
  }
}
