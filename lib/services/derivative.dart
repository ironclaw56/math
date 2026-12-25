import 'calc_engine.dart';

/// Symbolic d/dx. Trig yahan hamesha radians mein hota hai.
class Derivative {
  static String of(String source) {
    final p = _P(source);
    final f = p.expr();
    if (p.i < p.t.length) throw const CalcException('Syntax Error');
    return _str(_d(f), true);
  }
}

/// k: n(number) s(symbol) + * ^ f(function)
class _E {
  final String k, name;
  final double v;
  final List<_E> a;
  const _E(this.k, {this.name = '', this.v = 0, this.a = const []});
  String get key => '$k$name$v(${a.map((e) => e.key).join(',')})';
  bool get hasX => (k == 's' && name == 'x') || a.any((e) => e.hasX);
  bool isNum(double n) => k == 'n' && v == n;
}

_E _n(double v) => _E('n', v: v);
_E _fn(String f, _E u) => _E('f', name: f, a: [u]);

_E _add(List<_E> items) {
  var c = 0.0;
  final terms = <String, (double, List<_E>)>{};
  void put(_E e) {
    if (e.k == '+') {
      e.a.forEach(put);
    } else if (e.k == 'n') {
      c += e.v;
    } else {
      var f = e.k == '*' ? e.a : [e];
      var co = 1.0;
      if (f.first.k == 'n') {
        co = f.first.v;
        f = f.sublist(1);
      }
      final key = f.map((x) => x.key).join();
      terms[key] = ((terms[key]?.$1 ?? 0) + co, f);
    }
  }

  items.forEach(put);
  final out = [
    for (final t in terms.values)
      if (t.$1 != 0) _mul([_n(t.$1), ...t.$2]),
    if (c != 0) _n(c),
  ];
  if (out.isEmpty) return _n(0);
  return out.length == 1 ? out.first : _E('+', a: out);
}

_E _mul(List<_E> items) {
  var c = 1.0;
  final fs = <String, (_E, _E)>{};
  void put(_E e) {
    if (e.k == '*') {
      e.a.forEach(put);
    } else if (e.k == 'n') {
      c *= e.v;
    } else {
      final b = e.k == '^' ? e.a[0] : e;
      final x = e.k == '^' ? e.a[1] : _n(1);
      final old = fs[b.key];
      fs[b.key] = (b, old == null ? x : _add([old.$2, x]));
    }
  }

  items.forEach(put);
  if (c == 0) return _n(0);
  final out = [
    for (final f in fs.values)
      if (!f.$2.isNum(0)) f.$2.isNum(1) ? f.$1 : _E('^', a: [f.$1, f.$2]),
  ];
  // constants pehle, phir x, phir baqi
  int rank(_E e) {
    final b = e.k == '^' ? e.a[0] : e;
    if (b.k == 's') return b.name == 'x' ? 1 : 0;
    return b.k == 'f' ? 3 : 2;
  }

  out.sort((a, b) => rank(a) - rank(b));
  if (out.isEmpty) return _n(c);
  if (c != 1) out.insert(0, _n(c));
  return out.length == 1 ? out.first : _E('*', a: out);
}

_E _pow(_E b, _E e) {
  if (e.isNum(0)) return _n(1);
  if (e.isNum(1)) return b;
  final whole = e.k == 'n' && e.v == e.v.roundToDouble();
  if (whole && b.k == 'n' && b.v != 0 && e.v.abs() <= 12) {
    var r = 1.0;
    for (var i = 0; i < e.v.abs(); i++) {
      r *= b.v;
    }
    return _n(e.v < 0 ? 1 / r : r);
  }
  if (whole && b.k == '^') return _pow(b.a[0], _mul([b.a[1], e]));
  if (whole && b.k == '*') return _mul([for (final f in b.a) _pow(f, e)]);
  return _E('^', a: [b, e]);
}

_E _d(_E e) {
  if (!e.hasX) return _n(0);
  switch (e.k) {
    case 's':
      return _n(1);
    case '+':
      return _add([for (final t in e.a) _d(t)]);
    case '*':
      return _add([
        for (var i = 0; i < e.a.length; i++)
          _mul([for (var j = 0; j < e.a.length; j++) i == j ? _d(e.a[j]) : e.a[j]])
      ]);
    case '^':
      final b = e.a[0], x = e.a[1];
      if (!x.hasX) return _mul([x, _pow(b, _add([x, _n(-1)])), _d(b)]);
      final lnB = b.name == 'e' ? _n(1) : _fn('ln', b);
      if (!b.hasX) return _mul([e, lnB, _d(x)]);
      return _mul([e, _add([_mul([_d(x), lnB]), _mul([x, _d(b), _pow(b, _n(-1))])])]);
  }
  final u = e.a[0], du = _d(u);
  _E root() => _pow(_add([_n(1), _mul([_n(-1), _pow(u, _n(2))])]), _n(-0.5));
  return switch (e.name) {
    'sin' => _mul([du, _fn('cos', u)]),
    'cos' => _mul([_n(-1), du, _fn('sin', u)]),
    'tan' => _mul([du, _pow(_fn('cos', u), _n(-2))]),
    'sin⁻¹' => _mul([du, root()]),
    'cos⁻¹' => _mul([_n(-1), du, root()]),
    'tan⁻¹' => _mul([du, _pow(_add([_n(1), _pow(u, _n(2))]), _n(-1))]),
    'ln' => _mul([du, _pow(u, _n(-1))]),
    'log' => _mul([du, _pow(u, _n(-1)), _pow(_fn('ln', _n(10)), _n(-1))]),
    _ => throw const CalcException('Math Error'),
  };
}

(int, int) _ratio(double v) {
  for (var q = 1; q <= 1000; q++) {
    final p = (v * q).roundToDouble();
    if ((v * q - p).abs() < 1e-9) return (p.toInt(), q);
  }
  return (0, 0);
}

String _num(double v) {
  final (p, q) = _ratio(v);
  final s = q == 0
      ? CalcEngine.format(v.abs())
      : q == 1 ? '${p.abs()}' : '${p.abs()}/$q';
  return v < 0 ? '−$s' : s;
}

/// [up] true ho to power upar (⟨ ⟩) likhi jati hai.
String _str(_E e, bool up) {
  String wrap(_E x) {
    final plain = x.k == 's' || x.k == 'f' || (x.k == 'n' && x.v >= 0 && x.v == x.v.roundToDouble());
    return plain ? _str(x, up) : '(${_str(x, up)})';
  }

  String power(_E b, _E x) {
    if (x.isNum(1)) return b.k == '+' ? '(${_str(b, up)})' : _str(b, up);
    if (x.isNum(0.5)) return '√(${_str(b, up)})';
    final simple = x.k == 's' || (x.k == 'n' && x.v == x.v.roundToDouble());
    return up && simple ? '${wrap(b)}⟨${_str(x, false)}⟩' : '${wrap(b)}^(${_str(x, false)})';
  }

  switch (e.k) {
    case 'n':
      return _num(e.v);
    case 's':
      return e.name;
    case 'f':
      return '${e.name}(${_str(e.a[0], up)})';
    case '+':
      var s = _str(e.a.first, up);
      for (final t in e.a.skip(1)) {
        final x = _str(t, up);
        s += x.startsWith('−') ? ' − ${x.substring(1)}' : ' + $x';
      }
      return s;
  }
  final factors = e.k == '*' ? e.a : [e];
  var c = 1.0;
  final top = <String>[], bottom = <String>[];
  for (final f in factors) {
    if (f.k == 'n') {
      c = f.v;
      continue;
    }
    final b = f.k == '^' ? f.a[0] : f;
    final x = f.k == '^' ? f.a[1] : _n(1);
    if (x.k == 'n' && x.v < 0) {
      bottom.add(power(b, _n(-x.v)));
    } else {
      top.add(power(b, x));
    }
  }
  var (p, q) = _ratio(c.abs());
  var coef = q == 0 ? CalcEngine.format(c.abs()) : '$p';
  if (q > 1) bottom.insert(0, '$q');
  if (coef == '1' && top.isNotEmpty) coef = '';
  var up1 = coef;
  for (final s in top) {
    final dot = up1.isNotEmpty && RegExp(r'^(sin|cos|tan|ln|log|\d)').hasMatch(s);
    up1 += dot ? '·$s' : s;
  }
  final down = bottom.length > 1 ? '(${bottom.join('·')})' : bottom.join();
  final out = down.isEmpty ? up1 : '$up1/$down';
  return c < 0 ? '−$out' : out;
}

class _P {
  final List<String> t;
  int i = 0;
  _P(String s)
      : t = RegExp(r'\d*\.?\d+\.?|sin⁻¹|cos⁻¹|tan⁻¹|sin|cos|tan|log|ln|root|√|∛|\S')
            .allMatches(s)
            .map((m) => m[0]!)
            .toList();

  String get peek => i < t.length ? t[i] : '';
  bool eat(String s) {
    if (peek != s) return false;
    i++;
    return true;
  }

  Never fail() => throw const CalcException('Syntax Error');

  _E expr() {
    var v = term();
    while (true) {
      if (eat('+')) {
        v = _add([v, term()]);
      } else if (eat('−') || eat('-')) {
        v = _add([v, _mul([_n(-1), term()])]);
      } else {
        return v;
      }
    }
  }

  _E term() {
    var v = unary();
    while (true) {
      if (eat('×')) {
        v = _mul([v, unary()]);
      } else if (eat('÷')) {
        final d = unary();
        if (d.isNum(0)) throw const CalcException('Cannot divide by zero');
        v = _mul([v, _pow(d, _n(-1))]);
      } else if (peek.isNotEmpty && !'+−-)],^!%°CP'.contains(peek)) {
        v = _mul([v, unary()]);
      } else {
        return v;
      }
    }
  }

  _E unary() {
    if (eat('−') || eat('-')) return _mul([_n(-1), unary()]);
    eat('+');
    final b = primary();
    return eat('^') ? _pow(b, unary()) : b;
  }

  _E group() {
    final v = expr();
    if (!eat(')') && !eat(']') && i < t.length) fail();
    return v;
  }

  _E primary() {
    if (i >= t.length) fail();
    final s = t[i++];
    final n = double.tryParse(s.startsWith('.') ? '0$s' : s.endsWith('.') ? '${s}0' : s);
    if (n != null && RegExp(r'^[\d.]').hasMatch(s)) return _n(n);
    if (s == 'x' || s == 'π' || s == 'e') return _E('s', name: s);
    if (s == '(' || s == '[') return group();
    if (s == 'root') {
      if (!eat('(')) fail();
      final k = expr();
      if (!eat(',')) fail();
      return _pow(group(), _pow(k, _n(-1)));
    }
    if (!(eat('('))) fail();
    if (s == '√') return _pow(group(), _n(0.5));
    if (s == '∛') return _pow(group(), _n(1 / 3));
    if (s.length < 2) fail();
    return _fn(s, group());
  }
}
