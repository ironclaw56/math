import 'dart:math' as math;

/// Error text shown on the calculator display ("Syntax Error", ...).
class CalcException implements Exception {
  final String message;
  const CalcException(this.message);
  @override
  String toString() => message;
}

enum _T { number, op, open, close, func }

class _Tok {
  final _T type;
  final double value;
  final String text;
  const _Tok(this.type, {this.value = 0, this.text = ''});
}

class CalcEngine {
  CalcEngine._();

  static const List<List<String>> _funcNames = [
    ['sin⁻¹', 'asin'],
    ['cos⁻¹', 'acos'],
    ['tan⁻¹', 'atan'],
    ['sin', 'sin'],
    ['cos', 'cos'],
    ['tan', 'tan'],
    ['log', 'log'],
    ['ln', 'ln'],
    ['√', 'sqrt'],
    ['∛', 'cbrt'],
  ];

  /// Evaluates [source]. Throws [CalcException] on any error.
  static double evaluate(
    String source, {
    bool degrees = true,
    double ans = 0,
  }) {
    final tokens = _tokenize(source, ans);
    if (tokens.isEmpty) throw const CalcException('Syntax Error');
    final value = _Parser(tokens, degrees).parseAll();
    if (!value.isFinite) throw const CalcException('Math Error');
    return value;
  }

  /// Formats a result with 12 significant digits (no float noise).
  static String format(double v) {
    if (v == 0) return '0';
    final s = v.toStringAsPrecision(12);
    final e = s.indexOf('e');
    if (e != -1) {
      var m = s.substring(0, e);
      final ex = int.parse(s.substring(e + 1));
      if (m.contains('.')) m = _trimZeros(m);
      return '$m×10^$ex';
    }
    return s.contains('.') ? _trimZeros(s) : s;
  }

  static String _trimZeros(String s) {
    var end = s.length;
    while (end > 0 && s[end - 1] == '0') {
      end--;
    }
    if (end > 0 && s[end - 1] == '.') end--;
    return s.substring(0, end);
  }

  static bool _isDigit(String c) {
    final u = c.codeUnitAt(0);
    return u >= 48 && u <= 57;
  }

  static List<_Tok> _tokenize(String s, double ans) {
    final toks = <_Tok>[];
    var i = 0;
    while (i < s.length) {
      final c = s[i];
      if (c == ' ') {
        i++;
        continue;
      }
      if (_isDigit(c) || c == '.') {
        var j = i;
        var dots = 0;
        while (j < s.length && (_isDigit(s[j]) || s[j] == '.')) {
          if (s[j] == '.') dots++;
          j++;
        }
        var txt = s.substring(i, j);
        if (dots > 1 || txt == '.') throw const CalcException('Syntax Error');
        if (txt.startsWith('.')) txt = '0$txt';
        if (txt.endsWith('.')) txt = '${txt}0';
        toks.add(_Tok(_T.number, value: double.parse(txt)));
        i = j;
        continue;
      }
      var matched = false;
      for (final pair in _funcNames) {
        if (s.startsWith(pair[0], i)) {
          toks.add(_Tok(_T.func, text: pair[1]));
          i += pair[0].length;
          matched = true;
          break;
        }
      }
      if (matched) continue;
      if (s.startsWith('Ans', i)) {
        toks.add(_Tok(_T.number, value: ans));
        i += 3;
        continue;
      }
      if (c == 'π') {
        toks.add(const _Tok(_T.number, value: math.pi));
        i++;
        continue;
      }
      if (c == 'e') {
        toks.add(const _Tok(_T.number, value: math.e));
        i++;
        continue;
      }
      String? op;
      if (c == '+') {
        op = '+';
      } else if (c == '-' || c == '−') {
        op = '-';
      } else if (c == '×' || c == '*') {
        op = '*';
      } else if (c == '÷' || c == '/') {
        op = '/';
      } else if (c == '^' || c == '!' || c == '%') {
        op = c;
      }
      if (op != null) {
        toks.add(_Tok(_T.op, text: op));
        i++;
        continue;
      }
      if (c == '(') {
        toks.add(const _Tok(_T.open));
        i++;
        continue;
      }
      if (c == ')') {
        toks.add(const _Tok(_T.close));
        i++;
        continue;
      }
      throw const CalcException('Syntax Error');
    }
    return toks;
  }
}

class _Parser {
  final List<_Tok> toks;
  final bool degrees;
  int pos = 0;

  _Parser(this.toks, this.degrees);

  _Tok? get _peek => pos < toks.length ? toks[pos] : null;

  bool _isOp(String op) {
    final t = _peek;
    return t != null && t.type == _T.op && t.text == op;
  }

  bool get _startsPrimary {
    final t = _peek;
    return t != null &&
        (t.type == _T.number || t.type == _T.open || t.type == _T.func);
  }

  double parseAll() {
    final v = _expr();
    if (pos < toks.length) throw const CalcException('Syntax Error');
    return v;
  }

  // expr := term (('+' | '-') term)*
  double _expr() {
    var v = _term();
    while (_isOp('+') || _isOp('-')) {
      final sub = _peek!.text == '-';
      pos++;
      v = _addSub(v, _term(), sub);
    }
    return v;
  }

  // term := unary (('*' | '/' | implicit) unary)*
  double _term() {
    var v = _unary();
    while (true) {
      if (_isOp('*') || _isOp('/')) {
        final div = _peek!.text == '/';
        pos++;
        final r = _unary();
        if (div) {
          if (r == 0) throw const CalcException('Cannot divide by zero');
          v = v / r;
        } else {
          v = v * r;
        }
      } else if (_startsPrimary) {
        v = v * _unary(); // implicit multiplication: 2π, 3(4+1), 2sin(30)
      } else {
        break;
      }
    }
    return v;
  }

  // unary := ('-' | '+') unary | power      (so -2^2 = -4)
  double _unary() {
    if (_isOp('-')) {
      pos++;
      return -_unary();
    }
    if (_isOp('+')) {
      pos++;
      return _unary();
    }
    return _power();
  }

  // power := postfix ('^' unary)?           (right associative)
  double _power() {
    final base = _postfix();
    if (_isOp('^')) {
      pos++;
      return _pow(base, _unary());
    }
    return base;
  }

  // postfix := primary ('!' | '%')*
  double _postfix() {
    var v = _primary();
    while (_isOp('!') || _isOp('%')) {
      if (_peek!.text == '!') {
        v = _factorial(v);
      } else {
        v = v / 100;
      }
      pos++;
    }
    return v;
  }

  double _primary() {
    if (pos >= toks.length) throw const CalcException('Syntax Error');
    final t = toks[pos++];
    switch (t.type) {
      case _T.number:
        return t.value;
      case _T.open:
        final v = _expr();
        _closeParen();
        return v;
      case _T.func:
        final n = _peek;
        if (n == null || n.type != _T.open) {
          throw const CalcException('Syntax Error');
        }
        pos++;
        final x = _expr();
        _closeParen();
        return _applyFunc(t.text, x);
      default:
        throw const CalcException('Syntax Error');
    }
  }

  // A missing ')' at the very end is closed automatically.
  void _closeParen() {
    final t = _peek;
    if (t == null) return;
    if (t.type == _T.close) {
      pos++;
      return;
    }
    throw const CalcException('Syntax Error');
  }

  // ---- maths helpers ----------------------------------------------------

  // a ± b, but if the result is only floating-point noise, return 0
  // (so 0.1+0.2-0.3 = 0 and log(1000)-3 = 0).
  double _addSub(double a, double b, bool sub) {
    final r = sub ? a - b : a + b;
    final m = math.max(a.abs(), b.abs());
    if (r.abs() < 1e-15 * m) return 0;
    return r;
  }

  // If x is a (non-zero) multiple of 90 degrees, returns that multiple.
  double? _exactMultiple(double x) {
    final k = degrees ? x / 90 : x / (math.pi / 2);
    final n = k.roundToDouble();
    if (n != 0 && (k - n).abs() < 1e-12 * math.max(1.0, n.abs())) return n;
    return null;
  }

  double _toRad(double x) {
    if (!degrees) return x;
    final r = x % 360; // always 0 <= r < 360 in Dart
    return r * math.pi / 180;
  }

  double _sin(double x) {
    final n = _exactMultiple(x);
    if (n != null) return const [0.0, 1.0, 0.0, -1.0][(n % 4).toInt()];
    return math.sin(_toRad(x));
  }

  double _cos(double x) {
    final n = _exactMultiple(x);
    if (n != null) return const [1.0, 0.0, -1.0, 0.0][(n % 4).toInt()];
    return math.cos(_toRad(x));
  }

  double _tan(double x) {
    final n = _exactMultiple(x);
    if (n != null) {
      if (n.abs() % 2 == 1) throw const CalcException('Math Error');
      return 0;
    }
    return math.tan(_toRad(x));
  }

  double _inverse(String name, double x) {
    var v = x;
    if (name != 'atan' && v.abs() > 1) {
      if (v.abs() < 1 + 1e-12) {
        v = v.sign;
      } else {
        throw const CalcException('Math Error');
      }
    }
    final r = name == 'asin'
        ? math.asin(v)
        : name == 'acos'
            ? math.acos(v)
            : math.atan(v);
    return degrees ? r * 180 / math.pi : r;
  }

  double _factorial(double v) {
    if (v < 0 || v != v.floorToDouble() || v > 170) {
      throw const CalcException('Math Error');
    }
    var r = 1.0;
    for (var i = 2; i <= v; i++) {
      r *= i;
    }
    return r;
  }

  double _pow(double a, double b) {
    if (a == 0 && b <= 0) throw const CalcException('Math Error');
    final r = math.pow(a, b).toDouble();
    if (!r.isFinite) throw const CalcException('Math Error');
    return r;
  }

  double _applyFunc(String name, double x) {
    switch (name) {
      case 'sin':
        return _sin(x);
      case 'cos':
        return _cos(x);
      case 'tan':
        return _tan(x);
      case 'asin':
      case 'acos':
      case 'atan':
        return _inverse(name, x);
      case 'log':
        if (x <= 0) throw const CalcException('Math Error');
        return math.log(x) / math.ln10;
      case 'ln':
        if (x <= 0) throw const CalcException('Math Error');
        return math.log(x);
      case 'sqrt':
        if (x < 0) throw const CalcException('Math Error');
        return math.sqrt(x);
            case 'cbrt':
        final c = x < 0 ? -math.pow(-x, 1 / 3) : math.pow(x, 1 / 3);
        final cd = c.toDouble();
        final cn = cd.roundToDouble();
        return (cn * cn * cn == x) ? cn : cd;
    }
    throw const CalcException('Syntax Error');
  }
}
/// Casio-"Math"-style exact form of a result: a fraction, a multiple of
/// pi, or a simple surd. Null means the plain decimal is the best answer.
class ExactForm {
  final String sign; // '' or '−'
  final String num;
  final String den; // '1' means there is no denominator
  const ExactForm(this.sign, this.num, this.den);

  static ExactForm? from(double v) {
    if (!v.isFinite || v == 0) return null;
    final x = v.abs();
    if (x >= 1e9 || x < 1e-9) return null;
    final sign = v < 0 ? '−' : '';
    final tol = 1e-11 * math.max(1.0, x);

    final f = _fraction(x, 1000);
    if (f != null) {
      if (f.q == 1) return null; // whole number: decimal is enough
      return ExactForm(sign, '${f.p}', '${f.q}');
    }
    if (x >= 1000) return null;

    final fp = _fraction(x / math.pi, 100);
    if (fp != null &&
        fp.p <= 100 &&
        (x - fp.p * math.pi / fp.q).abs() <= tol) {
      return ExactForm(sign, fp.p == 1 ? 'π' : '${fp.p}π', '${fp.q}');
    }

    final f2 = _fraction(x * x, 100);
    if (f2 != null) {
      var m = f2.p * f2.q;
      if (m <= 100000000) {
        var a = 1;
        for (var i = 2; i * i <= m; i++) {
          while (m % (i * i) == 0) {
            m ~/= i * i;
            a *= i;
          }
        }
        var d = f2.q;
        if (m > 1 && m <= 200) {
          final g = _gcd(a, d);
          a ~/= g;
          d ~/= g;
          if (a <= 50 && (x - a * math.sqrt(m) / d).abs() <= tol) {
            // a√m / m  ==  a / √m   (e.g. √2/2 -> 1/√2, √3/3 -> 1/√3)
            if (d == m) return ExactForm(sign, '$a', '√$m');
            return ExactForm(sign, a == 1 ? '√$m' : '$a√$m', '$d');
          }
        }
      }
    }
    return null;
  }

  static ({int p, int q})? _fraction(double x, int maxDen) {
    var h1 = 1, h0 = 0, k1 = 0, k0 = 1;
    var b = x;
    for (var i = 0; i < 40; i++) {
      final a = b.floor();
      final h2 = a * h1 + h0;
      final k2 = a * k1 + k0;
      if (k2 > maxDen) break;
      h0 = h1;
      h1 = h2;
      k0 = k1;
      k1 = k2;
      if ((x - h1 / k1).abs() <= 1e-11 * math.max(1.0, x)) {
        return (p: h1, q: k1);
      }
      final frac = b - a;
      if (frac < 1e-15) break;
      b = 1 / frac;
    }
    return null;
  }

  static int _gcd(int a, int b) {
    while (b != 0) {
      final t = a % b;
      a = b;
      b = t;
    }
    return a;
  }
}
