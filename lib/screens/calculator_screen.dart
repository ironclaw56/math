import 'package:flutter/material.dart';
import '../services/calc_engine.dart';
import '../widgets/class_button.dart';

/// Big gradient "Scientific Calculator" button for the Home screen.
class CalculatorButton extends StatelessWidget {
  const CalculatorButton({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: ClassButton(
        emoji: '🧮',
        label: 'Scientific Calculator',
        gradientColors: const [Color(0xFF00695C), Color(0xFF4DB6AC)],
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const CalculatorScreen()),
          );
        },
      ),
    );
  }
}

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  String _expr = '';
  String _result = '';
  bool _isError = false;
  bool _justEvaluated = false;
  bool _degrees = true; // DEG by default
  bool _inv = false; // INV (2nd) key
  double _ans = 0;

  static const List<String> _units = [
    'sin⁻¹(', 'cos⁻¹(', 'tan⁻¹(', 'sin(', 'cos(', 'tan(',
    'log(', 'ln(', '√(', '10^(', 'e^(', 'Ans',
  ];

  /// Adds [text] to the expression. Operators continue from the last
  /// answer; anything else after "=" starts a fresh calculation.
  void _input(String text, {bool isOperator = false}) {
    setState(() {
      if (_isError) {
        _isError = false;
        _result = '';
      }
      if (_justEvaluated) {
        _expr = isOperator ? 'Ans' : '';
        _result = '';
        _justEvaluated = false;
      }
      _expr += text;
      _inv = false;
    });
  }

  void _delete() {
    setState(() {
      if (_justEvaluated) {
        _expr = '';
        _result = '';
        _justEvaluated = false;
        return;
      }
      _isError = false;
      _result = '';
      for (final u in _units) {
        if (_expr.endsWith(u)) {
          _expr = _expr.substring(0, _expr.length - u.length);
          return;
        }
      }
      if (_expr.isNotEmpty) _expr = _expr.substring(0, _expr.length - 1);
    });
  }

  void _clear() {
    setState(() {
      _expr = '';
      _result = '';
      _isError = false;
      _justEvaluated = false;
      _inv = false;
    });
  }

  void _equals() {
    if (_expr.isEmpty) return;
    setState(() {
      try {
        final v = CalcEngine.evaluate(_expr, degrees: _degrees, ans: _ans);
        _ans = v;
        _result = CalcEngine.format(v);
        _isError = false;
        _justEvaluated = true;
      } on CalcException catch (e) {
        _result = e.message;
        _isError = true;
        _justEvaluated = false;
      }
    });
  }

  // ---- UI ---------------------------------------------------------------

  Widget _btn(
    String label,
    VoidCallback onTap, {
    Color? bg,
    Color? fg,
    double fontSize = 20,
  }) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Material(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w600,
                    color: fg,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(List<Widget> children) => Expanded(child: Row(children: children));

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    Widget num(String t) => _btn(t, () => _input(t),
        bg: cs.surfaceContainerHighest, fg: cs.onSurface, fontSize: 22);
    Widget op(String t, {String? insert}) => _btn(
        t, () => _input(insert ?? t, isOperator: true),
        bg: cs.primaryContainer, fg: cs.onPrimaryContainer, fontSize: 22);
    Widget fn(String label, String insert, {bool operator = false}) => _btn(
        label, () => _input(insert, isOperator: operator),
        bg: cs.secondaryContainer, fg: cs.onSecondaryContainer, fontSize: 17);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scientific Calculator'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: true, label: Text('DEG')),
                ButtonSegment(value: false, label: Text('RAD')),
              ],
              selected: {_degrees},
              onSelectionChanged: (s) => setState(() => _degrees = s.first),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // ---- display ----
            Expanded(
              flex: 3,
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${_degrees ? 'DEG' : 'RAD'}${_inv ? '  INV' : ''}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: cs.primary,
                        ),
                      ),
                    ),
                    const Spacer(),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      reverse: true,
                      child: Text(
                        _expr.isEmpty ? '0' : _expr,
                        style: TextStyle(fontSize: 28, color: cs.onSurface),
                      ),
                    ),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        _result.isEmpty ? ' ' : _result,
                        style: TextStyle(
                          fontSize: 40,
                          fontWeight: FontWeight.bold,
                          color: _isError ? cs.error : cs.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // ---- keypad ----
            Expanded(
              flex: 8,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                child: Column(
                  children: [
                    _row([
                      _btn('INV', () => setState(() => _inv = !_inv),
                          bg: _inv ? cs.primary : cs.tertiaryContainer,
                          fg: _inv ? cs.onPrimary : cs.onTertiaryContainer,
                          fontSize: 17),
                      fn(_inv ? 'sin⁻¹' : 'sin', _inv ? 'sin⁻¹(' : 'sin('),
                      fn(_inv ? 'cos⁻¹' : 'cos', _inv ? 'cos⁻¹(' : 'cos('),
                      fn(_inv ? 'tan⁻¹' : 'tan', _inv ? 'tan⁻¹(' : 'tan('),
                      _btn('DEL', _delete,
                          bg: cs.errorContainer,
                          fg: cs.onErrorContainer,
                          fontSize: 17),
                    ]),
                    _row([
                      fn('x²', '^2', operator: true),
                      fn('xʸ', '^', operator: true),
                      fn('√', '√('),
                      fn(_inv ? '10ˣ' : 'log', _inv ? '10^(' : 'log('),
                      fn(_inv ? 'eˣ' : 'ln', _inv ? 'e^(' : 'ln('),
                    ]),
                    _row([
                      fn('(', '('),
                      fn(')', ')'),
                      fn('π', 'π'),
                      fn('e', 'e'),
                      fn('n!', '!', operator: true),
                    ]),
                    _row([
                      num('7'), num('8'), num('9'), op('÷'),
                      _btn('AC', _clear,
                          bg: cs.errorContainer,
                          fg: cs.onErrorContainer,
                          fontSize: 20),
                    ]),
                    _row([
                      num('4'), num('5'), num('6'), op('×'),
                      fn('Ans', 'Ans'),
                    ]),
                    _row([
                      num('1'), num('2'), num('3'), op('−'),
                      fn('%', '%', operator: true),
                    ]),
                    _row([
                      num('0'),
                      num('.'),
                      fn('x⁻¹', '^(−1)', operator: true),
                      op('+'),
                      _btn('=', _equals,
                          bg: cs.primary, fg: cs.onPrimary, fontSize: 26),
                    ]),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
