import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../services/calc_engine.dart';

/// Quadratic aur do simultaneous linear equations hal karta hai.
void showEquationSolver(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _Solver(),
  );
}

class _Solver extends StatefulWidget {
  const _Solver();

  @override
  State<_Solver> createState() => _SolverState();
}

class _SolverState extends State<_Solver> {
  // 0..5: quadratic a,b,c ya linear a1,b1,c1,a2,b2,c2
  final _in = List.generate(6, (_) => TextEditingController());
  bool _linear = false;
  String _answer = '';

  @override
  void dispose() {
    for (final c in _in) {
      c.dispose();
    }
    super.dispose();
  }

  String _show(double v) {
    if (v == 0) return '0';
    final e = ExactForm.from(v);
    if (e == null) return CalcEngine.format(v);
    return e.den == '1' ? '${e.sign}${e.num}' : '${e.sign}${e.num}/${e.den}';
  }

  /// -3, 2.5 aur 1/2 sab chalte hain.
  double _read(int i) => CalcEngine.evaluate(
      _in[i].text.trim().replaceAll('-', '−').replaceAll('/', '÷'));

  String _quadratic() {
    final a = _read(0), b = _read(1), c = _read(2);
    if (a == 0) {
      return b == 0 ? 'a aur b dono 0 nahi ho sakte' : 'x = ${_show(-c / b)}';
    }
    final d = b * b - 4 * a * c;
    final head = 'D = b² − 4ac = ${_show(d)}\n';
    if (d < 0) {
      final re = _show(-b / (2 * a));
      final im = _show(math.sqrt(-d) / (2 * a).abs());
      return '${head}x = $re ± ($im)i  (complex roots)';
    }
    final r = math.sqrt(d);
    return '${head}x₁ = ${_show((-b + r) / (2 * a))}\n'
        'x₂ = ${_show((-b - r) / (2 * a))}';
  }

  String _simultaneous() {
    final v = [for (var i = 0; i < 6; i++) _read(i)];
    final det = v[0] * v[4] - v[3] * v[1];
    if (det == 0) return 'Koi ek (unique) solution nahi';
    return 'x = ${_show((v[2] * v[4] - v[5] * v[1]) / det)}\n'
        'y = ${_show((v[0] * v[5] - v[3] * v[2]) / det)}';
  }

  void _solve() {
    setState(() {
      try {
        _answer = _linear ? _simultaneous() : _quadratic();
      } catch (_) {
        _answer = 'Har box mein sahi number likhein';
      }
    });
  }

  Widget _row(List<int> ids, List<String> names) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Row(
          children: [
            for (var i = 0; i < ids.length; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: TextField(
                    controller: _in[ids[i]],
                    keyboardType: const TextInputType.numberWithOptions(
                        signed: true, decimal: true),
                    decoration: InputDecoration(
                      labelText: names[i],
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Padding(
      // keyboard ke upar rahe
      padding: EdgeInsets.fromLTRB(
          16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Quadratic')),
                ButtonSegment(value: true, label: Text('x, y equations')),
              ],
              selected: {_linear},
              onSelectionChanged: (s) => setState(() {
                _linear = s.first;
                _answer = '';
                for (final c in _in) {
                  c.clear();
                }
              }),
            ),
            const SizedBox(height: 10),
            Text(_linear
                ? 'a₁x + b₁y = c₁\na₂x + b₂y = c₂'
                : 'ax² + bx + c = 0'),
            if (_linear) ...[
              _row([0, 1, 2], ['a₁', 'b₁', 'c₁']),
              _row([3, 4, 5], ['a₂', 'b₂', 'c₂']),
            ] else
              _row([0, 1, 2], ['a', 'b', 'c']),
            const SizedBox(height: 12),
            FilledButton(onPressed: _solve, child: const Text('Solve')),
            const SizedBox(height: 12),
            Text(_answer,
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
