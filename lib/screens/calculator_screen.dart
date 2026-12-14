import 'package:flutter/material.dart';
import '../services/calc_engine.dart';

// ---- palette: silver body, purple frame, grey-green LCD ----
const _frame = Color(0xFF55548C);
const _lcd = Color(0xFFCCD5D6);
const _ink = Color(0xFF1B1F1E);
const _keyDark = Color(0xFF3B3E45);
const _keyLight = Color(0xFFF5F5F5);
const _keyOrange = Color(0xFFF0922B);
const _keyPurple = Color(0xFF6E69B5);
const _legend = Color(0xFFA06A00);

/// One item of the expression: [show] is drawn on the LCD (text inside
/// ⟨ ⟩ is drawn raised, like a superscript), [eng] is what the engine reads.
class _Tk {
  final String show;
  final String eng;
  final bool op;
  /// 0 = normal, 1 = fraction start, 2 = fraction middle line, 3 = fraction end
  final int kind;
  const _Tk(this.show, this.eng, {this.op = false, this.kind = 0});
}

Widget _markup(
  String s, {
  required double size,
  required Color color,
  FontWeight weight = FontWeight.w600,
  String? family,
}) {
  TextStyle st(double sz) => TextStyle(
        fontSize: sz,
        color: color,
        fontWeight: weight,
        fontFamily: family,
        height: 1.0,
      );
  final parts = <Widget>[];
  var last = 0;
  for (final m in RegExp('⟨([^⟩]*)⟩').allMatches(s)) {
    if (m.start > last) {
      parts.add(Text(s.substring(last, m.start), style: st(size)));
    }
    parts.add(Transform.translate(
      offset: Offset(0, -size * 0.38),
      child: Text(m.group(1)!, style: st(size * 0.62)),
    ));
    last = m.end;
  }
  if (last < s.length) parts.add(Text(s.substring(last), style: st(size)));
  return Row(mainAxisSize: MainAxisSize.min, children: parts);
}

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  final List<_Tk> _tokens = [];
  int _caret = 0; // insert position, 0.._tokens.length
  int? _sel; // selected token (typing replaces it)
  bool _shift = false;
  bool _degrees = true;
  bool _justEvaluated = false;
  bool _isError = false;
  String _errorText = '';
  double _value = 0;
  double _ans = 0;
  ExactForm? _exact;
  bool _showDecimal = false;
  final List<List<_Tk>> _history = [];
  int _hIdx = 0;
  final ScrollController _scroll = ScrollController();
  final GlobalKey _focusKey = GlobalKey();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- logic

  void _scrollToFocus() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _focusKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.5,
          duration: const Duration(milliseconds: 100),
        );
      }
    });
  }

  /// Leaves the "result" view and clears any error, keeping the expression.
  void _enterEdit() {
    _justEvaluated = false;
    _exact = null;
    _showDecimal = false;
    _isError = false;
    _errorText = '';
  }

  void _press(_Tk t) {
    setState(() {
      if (_isError) {
        _isError = false;
        _errorText = '';
      }
      if (_justEvaluated) {
        _enterEdit();
        _sel = null;
        _tokens.clear();
        if (t.op) {
          _tokens.add(const _Tk('Ans', 'Ans'));
          _caret = 1;
        } else {
          _caret = 0;
        }
      }
      if (_sel != null) {
        _tokens[_sel!] = t; // replace the selected item
        _caret = _sel! + 1;
        _sel = null;
      } else {
        _tokens.insert(_caret, t);
        _caret++;
      }
      _shift = false;
    });
    _scrollToFocus();
  }

  void _tapToken(int i) {
    setState(() {
      _enterEdit();
      _sel = (_sel == i) ? null : i;
      _caret = i + 1;
    });
    _scrollToFocus();
  }

  void _tapBlank() {
    setState(() {
      _enterEdit();
      _sel = null;
      _caret = _tokens.length;
    });
    _scrollToFocus();
  }

  void _delete() {
    setState(() {
      if (_justEvaluated) {
        _enterEdit();
        _sel = null;
        _caret = _tokens.length;
      } else {
        _enterEdit();
      }
      if (_sel != null) {
        _tokens.removeAt(_sel!);
        _caret = _sel!;
        _sel = null;
      } else if (_caret > 0) {
        if (_tokens[_caret - 1].kind != 0) {
          _caret = _removeFraction(_caret - 1);
        } else {
          _tokens.removeAt(_caret - 1);
          _caret--;
        }
      }
      _shift = false;
    });
    _scrollToFocus();
  }
   /// Removes the fraction layout around marker [idx] but keeps its contents.
  /// Returns the new caret position.
  int _removeFraction(int idx) {
    var o = idx;
    while (_tokens[o].kind != 1) {
      o--;
    }
    var m = o + 1;
    while (_tokens[m].kind != 2) {
      m++;
    }
    var c = m + 1;
    while (c < _tokens.length && _tokens[c].kind != 3) {
      c++;
    }
    if (c < _tokens.length) _tokens.removeAt(c);
    _tokens.removeAt(m);
    _tokens.removeAt(o);
    return m - 1;
  }

  bool _isNumTok(_Tk t) =>
      t.kind == 0 &&
      (t.eng == 'Ans' ||
          t.eng == 'π' ||
          t.eng == 'e' ||
          (t.eng.length == 1 && '0123456789.'.contains(t.eng)));

  void _fraction() {
    setState(() {
      if (_isError) {
        _isError = false;
        _errorText = '';
      }
      if (_justEvaluated) {
        _enterEdit();
        _tokens.clear();
        _tokens.add(const _Tk('Ans', 'Ans'));
        _caret = 1;
      }
      if (_sel != null) {
        _caret = _sel! + 1;
        _sel = null;
      }
      // already inside a fraction? (nested fractions are not supported)
      for (var i = _caret - 1; i >= 0; i--) {
        final k = _tokens[i].kind;
        if (k == 3) break;
        if (k == 1 || k == 2) return;
      }
      var s = _caret;
      while (s > 0 && _isNumTok(_tokens[s - 1])) {
        s--;
      }
      final c = _caret;
      _tokens.insert(c, const _Tk('', '))', kind: 3));
      _tokens.insert(c, const _Tk('', ')÷(', kind: 2));
      _tokens.insert(s, const _Tk('', '((', kind: 1));
      _caret = c + 2; // inside the denominator
      _shift = false;
    });
    _scrollToFocus();
  }

  void _clear() {
    setState(() {
      _tokens.clear();
      _caret = 0;
      _sel = null;
      _shift = false;
      _enterEdit();
      _hIdx = _history.length;
    });
  }

  void _left() {
    setState(() {
      if (_justEvaluated || _isError) {
        _enterEdit();
        _sel = null;
        _caret = _tokens.length;
      } else if (_sel != null) {
        _caret = _sel!;
        _sel = null;
      } else if (_caret > 0) {
        _caret--;
      }
    });
    _scrollToFocus();
  }

  void _right() {
    setState(() {
      if (_justEvaluated || _isError) {
        _enterEdit();
        _sel = null;
        _caret = 0;
      } else if (_sel != null) {
        _caret = _sel! + 1;
        _sel = null;
      } else if (_caret < _tokens.length) {
        _caret++;
      }
    });
    _scrollToFocus();
  }

  void _historyStep(int dir) {
    if (_history.isEmpty) return;
    setState(() {
      _enterEdit();
      var idx = _hIdx + dir;
      if (idx < 0) idx = 0;
      if (idx > _history.length) idx = _history.length;
      _hIdx = idx;
      _tokens.clear();
      if (idx < _history.length) _tokens.addAll(_history[idx]);
      _caret = _tokens.length;
      _sel = null;
    });
    _scrollToFocus();
  }

  String _src(List<_Tk> l) => l.map((t) => t.eng).join();

  void _equals() {
    if (_tokens.isEmpty) return;
    final src = _src(_tokens);
    setState(() {
      _sel = null;
      _shift = false;
      try {
        final v = CalcEngine.evaluate(src, degrees: _degrees, ans: _ans);
        _value = v;
        _ans = v;
        _exact = ExactForm.from(v);
        _showDecimal = false;
        _justEvaluated = true;
        _isError = false;
        if (_history.isEmpty || _src(_history.last) != src) {
          _history.add(List<_Tk>.from(_tokens));
          if (_history.length > 30) _history.removeAt(0);
        }
        _hIdx = _history.length;
      } on CalcException catch (e) {
        _isError = true;
        _errorText = e.message;
        _justEvaluated = false;
        _caret = _tokens.length;
      }
    });
  }

  void _toggleSD() {
    if (_justEvaluated && _exact != null) {
      setState(() => _showDecimal = !_showDecimal);
    }
  }

  // ------------------------------------------------------------------- UI

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _frame,
      appBar: AppBar(
        backgroundColor: _frame,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Scientific Calculator',
            style: TextStyle(fontSize: 17)),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFE6E7EA), Color(0xFFC8CACF)],
              ),
            ),
            child: Column(
              children: [
                const Row(
                  children: [
                    Text(
                      'ABSOLUTE MATHEMATIC',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                        color: Color(0xFF2A2C4A),
                      ),
                    ),
                    Spacer(),
                    Text(
                      'SCIENTIFIC',
                      style: TextStyle(
                        fontSize: 11,
                        fontStyle: FontStyle.italic,
                        color: Color(0xFF50536E),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Expanded(flex: 9, child: _buildLcd()),
                const SizedBox(height: 6),
                Expanded(flex: 22, child: _buildKeypad()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _badge(String t) => Container(
        margin: const EdgeInsets.only(right: 6),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
        color: _ink,
        child: Text(t,
            style: const TextStyle(
                fontSize: 10, color: _lcd, fontWeight: FontWeight.bold)),
      );

  Widget _buildLcd() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
      decoration: BoxDecoration(
        color: _lcd,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFF3A3C5A), width: 3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (_shift) _badge('S'),
              _badge(_degrees ? 'D' : 'R'),
              const Spacer(),
              const Text('Math',
                  style: TextStyle(
                      fontSize: 11,
                      color: _ink,
                      fontWeight: FontWeight.w600)),
            ],
          ),
          SizedBox(
            height: 66,
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: _tapBlank,
              child: SingleChildScrollView(
                controller: _scroll,
                scrollDirection: Axis.horizontal,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [..._exprChildren(), const SizedBox(width: 16)],
                ),
              ),
            ),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.bottomRight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: _buildResult(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _exprChildren() {
    final showCaret = !_justEvaluated && _sel == null;
    final out = <Widget>[];

    void caretAt(List<Widget> list, int i) {
      if (showCaret && _caret == i) list.add(_Caret(key: _focusKey));
    }

    var i = 0;
    while (i < _tokens.length) {
      caretAt(out, i);
      if (_tokens[i].kind == 1) {
        final nums = <Widget>[];
        final dens = <Widget>[];
        var j = i + 1;
        while (j < _tokens.length && _tokens[j].kind != 2) {
          caretAt(nums, j);
          nums.add(_tokenWidget(j, size: 20, h: 26));
          j++;
        }
        caretAt(nums, j); // end of numerator
        j++;
        while (j < _tokens.length && _tokens[j].kind != 3) {
          caretAt(dens, j);
          dens.add(_tokenWidget(j, size: 20, h: 26));
          j++;
        }
        caretAt(dens, j); // end of denominator
        out.add(_fracWidget(nums, dens));
        i = j + 1;
      } else {
        out.add(_tokenWidget(i));
        i++;
      }
    }
    caretAt(out, _tokens.length);
    return out;
  }

  Widget _fracSlot(List<Widget> items) {
    final hasToken = items.any((w) => w is! _Caret);
    return Container(
      constraints: const BoxConstraints(minWidth: 14, minHeight: 26),
      alignment: Alignment.center,
      decoration: hasToken
          ? null
          : BoxDecoration(border: Border.all(color: _ink, width: 1)),
      child: Row(mainAxisSize: MainAxisSize.min, children: items),
    );
  }

  Widget _fracWidget(List<Widget> nums, List<Widget> dens) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: IntrinsicWidth(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: _fracSlot(nums)),
            Container(height: 2, color: _ink),
            Center(child: _fracSlot(dens)),
          ],
        ),
      ),
    );
  }
  Widget _tokenWidget(int i, {double size = 28, double h = 40}) {
    final selected = _sel == i;
    return GestureDetector(
      key: selected ? _focusKey : null,
      behavior: HitTestBehavior.opaque,
      onTap: () => _tapToken(i),
      child: Container(
        height: h,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 2),
        color: selected ? _ink : Colors.transparent,
        child: _markup(
          _tokens[i].show,
          size: size,
          color: selected ? _lcd : _ink,
          weight: FontWeight.w500,
          family: 'monospace',
        ),
      ),
    );
  }


  Widget _buildResult() {
    const style =
        TextStyle(fontSize: 34, fontWeight: FontWeight.w600, color: _ink);
    if (_isError) {
      return Text(_errorText,
          style: const TextStyle(
              fontSize: 22, fontWeight: FontWeight.w600, color: _ink));
    }
    if (!_justEvaluated) return const SizedBox.shrink();
    if (_exact != null && !_showDecimal) return _exactWidget(_exact!, style);
    return Text(CalcEngine.format(_value), style: style);
  }

  Widget _exactWidget(ExactForm e, TextStyle s) {
    final body = e.den == '1'
        ? Text(e.num, style: s)
        : IntrinsicWidth(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: Text(e.num, style: s)),
                Container(
                  height: 2.5,
                  margin: const EdgeInsets.symmetric(vertical: 2),
                  color: _ink,
                ),
                Center(child: Text(e.den, style: s)),
              ],
            ),
          );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [if (e.sign.isNotEmpty) Text('${e.sign} ', style: s), body],
    );
  }

  // --------------------------------------------------------------- keypad

  Widget _key(
    String label,
    VoidCallback onTap, {
    required Color bg,
    required Color fg,
    String? legend,
    double font = 17,
  }) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1.5),
        child: Column(
          children: [
            SizedBox(
              height: 15,
              child: legend == null
                  ? null
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      child: _markup(legend,
                          size: 11,
                          color: _legend,
                          weight: FontWeight.w700),
                    ),
            ),
            Expanded(
              child: Material(
                color: bg,
                elevation: 2,
                shadowColor: Colors.black54,
                borderRadius: BorderRadius.circular(11),
                child: InkWell(
                  borderRadius: BorderRadius.circular(11),
                  onTap: onTap,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: _markup(label,
                            size: font,
                            color: fg,
                            weight: FontWeight.w600),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Dark function key; [shifted] is used when SHIFT is on.
  Widget _fn(String label, _Tk t,
      {_Tk? shifted, String? legend, double font = 16}) {
    return _key(
      label,
      () => _press(_shift && shifted != null ? shifted : t),
      bg: _keyDark,
      fg: Colors.white,
      legend: legend,
      font: font,
    );
  }

  Widget _num(String c) => _key(c, () => _press(_Tk(c, c)),
      bg: _keyLight, fg: _ink, font: 24);

  Widget _opKey(String c) => _key(c, () => _press(_Tk(c, c, op: true)),
      bg: _keyLight, fg: _ink, font: 24);

  Widget _row(int flex, List<Widget> keys) =>
      Expanded(flex: flex, child: Row(children: keys));

  Widget _buildKeypad() {
    return Column(
      children: [
        _row(6, [
          _key('SHIFT', () => setState(() => _shift = !_shift),
              bg: _shift ? const Color(0xFF9D97E6) : _keyPurple,
              fg: Colors.white,
              font: 13),
          _key(_degrees ? 'DEG' : 'RAD',
              () => setState(() => _degrees = !_degrees),
              bg: _keyPurple, fg: Colors.white, font: 14),
          Expanded(flex: 3, child: _replayPad()),
          _key('S↔D', _toggleSD,
              bg: _keyPurple, fg: Colors.white, font: 13),
          _key('%', () => _press(const _Tk('%', '%', op: true)),
              bg: _keyPurple, fg: Colors.white, font: 18),
        ]),
        _row(4, [
          _key('a⁄b', _fraction,
              bg: _keyDark, fg: Colors.white, font: 17),
          _fn('(', const _Tk('(', '('), font: 20),
          _fn(')', const _Tk(')', ')'), font: 20),
          _fn('π', const _Tk('π', 'π'), font: 20),
          _fn('e', const _Tk('e', 'e'), font: 20),
        ]),
        _row(4, [
          _fn('x⟨−1⟩', const _Tk('⟨−1⟩', '^(−1)', op: true)),
          _fn('√', const _Tk('√(', '√('),
              shifted: const _Tk('∛(', '∛('), legend: '∛', font: 19),
          _fn('x⟨2⟩', const _Tk('⟨2⟩', '^(2)', op: true),
              shifted: const _Tk('⟨3⟩', '^(3)', op: true),
              legend: 'x⟨3⟩'),
          _fn('x⟨y⟩', const _Tk('^', '^', op: true)),
          _fn('n!', const _Tk('!', '!', op: true)),
        ]),
        _row(4, [
          _fn('log', const _Tk('log(', 'log('),
              shifted: const _Tk('10^(', '10^('), legend: '10⟨x⟩'),
          _fn('ln', const _Tk('ln(', 'ln('),
              shifted: const _Tk('e^(', 'e^('), legend: 'e⟨x⟩'),
          _fn('sin', const _Tk('sin(', 'sin('),
              shifted: const _Tk('sin⟨−1⟩(', 'sin⁻¹('),
              legend: 'sin⟨−1⟩'),
          _fn('cos', const _Tk('cos(', 'cos('),
              shifted: const _Tk('cos⟨−1⟩(', 'cos⁻¹('),
              legend: 'cos⟨−1⟩'),
          _fn('tan', const _Tk('tan(', 'tan('),
              shifted: const _Tk('tan⟨−1⟩(', 'tan⁻¹('),
              legend: 'tan⟨−1⟩'),
        ]),
        _row(4, [
          _num('7'),
          _num('8'),
          _num('9'),
          _key('DEL', _delete, bg: _keyOrange, fg: _ink, font: 18),
          _key('AC', _clear, bg: _keyOrange, fg: _ink, font: 18),
        ]),
        _row(4, [_num('4'), _num('5'), _num('6'), _opKey('×'), _opKey('÷')]),
        _row(4, [_num('1'), _num('2'), _num('3'), _opKey('+'), _opKey('−')]),
        _row(4, [
          _num('0'),
          _num('.'),
          _key('×10⟨x⟩', () => _press(const _Tk('×10^', '×10^', op: true)),
              bg: _keyLight, fg: _ink, font: 17),
          _key('Ans', () => _press(const _Tk('Ans', 'Ans')),
              bg: _keyLight, fg: _ink, font: 19),
          _key('=', _equals, bg: _keyLight, fg: _ink, font: 28),
        ]),
      ],
    );
  }

  Widget _replayPad() {
    return Center(
      child: AspectRatio(
        aspectRatio: 1,
        child: LayoutBuilder(
          builder: (context, c) {
            final w = c.maxWidth;
            final h = c.maxHeight;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) {
                final dx = d.localPosition.dx - w / 2;
                final dy = d.localPosition.dy - h / 2;
                if (dx.abs() > dy.abs()) {
                  if (dx < 0) {
                    _left();
                  } else {
                    _right();
                  }
                } else {
                  _historyStep(dy < 0 ? -1 : 1);
                }
              },
              child: Container(
                margin: const EdgeInsets.all(2),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [Color(0xFF8C86D6), Color(0xFF5E58A8)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black38,
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: w * 0.38,
                      height: h * 0.38,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF7770C8),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: const FittedBox(
                        child: Padding(
                          padding: EdgeInsets.all(2),
                          child: Text('REPLAY',
                              style: TextStyle(
                                  fontSize: 8,
                                  color: Colors.white70,
                                  fontWeight: FontWeight.w700)),
                        ),
                      ),
                    ),
                    const Align(
                        alignment: Alignment.topCenter,
                        child: Icon(Icons.arrow_drop_up,
                            color: Colors.white, size: 22)),
                    const Align(
                        alignment: Alignment.bottomCenter,
                        child: Icon(Icons.arrow_drop_down,
                            color: Colors.white, size: 22)),
                    const Align(
                        alignment: Alignment.centerLeft,
                        child: Icon(Icons.arrow_left,
                            color: Colors.white, size: 22)),
                    const Align(
                        alignment: Alignment.centerRight,
                        child: Icon(Icons.arrow_right,
                            color: Colors.white, size: 22)),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Blinking text cursor.
class _Caret extends StatefulWidget {
  const _Caret({super.key});

  @override
  State<_Caret> createState() => _CaretState();
}

class _CaretState extends State<_Caret> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 550),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.15, end: 1.0).animate(_c),
      child: Container(width: 2.5, height: 32, color: _ink),
    );
  }
}
