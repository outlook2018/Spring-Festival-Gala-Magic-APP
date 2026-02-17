import 'dart:math' as math;
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const CalculatorApp());
}

class CalculatorApp extends StatelessWidget {
  const CalculatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Calculator',
      theme: ThemeData.dark(useMaterial3: true),
      home: const CalculatorPage(),
    );
  }
}

class CalculatorPage extends StatefulWidget {
  const CalculatorPage({super.key});

  @override
  State<CalculatorPage> createState() => _CalculatorPageState();
}

class _CalculatorPageState extends State<CalculatorPage>
    with WidgetsBindingObserver {
  static const EventChannel _screenEvents = EventChannel(
    'com.muoshu.calculator/screen_events',
  );

  String _input = '';
  double? _acc;
  String? _op;
  String _exprLine = '';
  String _lastExprLeft = '';
  double? _lastResult;
  String? _exprPrefixOverride;
  final bool _propMode = true;
  bool _pendingPropInsert = false;
  StreamSubscription? _screenSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _screenSub = _screenEvents.receiveBroadcastStream().listen((event) {
      if (event is! String) return;
      switch (event) {
        case 'screen_off':
          _pendingPropInsert = true;
          return;
        case 'screen_on':
        case 'user_present':
          if (_propMode && _pendingPropInsert) {
            _pendingPropInsert = false;
            _insertTimeDiff();
          }
          return;
      }
    }, onError: (_) {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _screenSub?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
        _pendingPropInsert = true;
        return;
      case AppLifecycleState.resumed:
        if (_propMode && _pendingPropInsert) {
          _pendingPropInsert = false;
          _insertTimeDiff();
        }
        return;
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        return;
    }
  }

  void _allClear() {
    setState(() {
      _input = '';
      _acc = null;
      _op = null;
      _exprLine = '';
      _lastResult = null;
      _lastExprLeft = '';
    });
  }

  void _clearEntry() {
    if (_input.isEmpty) return;
    setState(() {
      _input = '';
    });
  }

  void _backspace() {
    if (_input.isEmpty) return;
    setState(() {
      _input = _input.substring(0, _input.length - 1);
      if (_input == '-') _input = '';
    });
  }

  void _append(String s) {
    setState(() {
      if (s == '.') {
        if (_input.contains('.')) return;
        if (_input.isEmpty || _input == '-') _input += '0';
      }
      if (_input == '-' && RegExp(r'^\d$').hasMatch(s)) {
        _input = '-$s';
        return;
      }
      if (_input == '0' && RegExp(r'^\d$').hasMatch(s)) {
        _input = s;
      } else {
        _input += s;
      }
    });
  }

  void _toggleSign() {
    setState(() {
      if (_input.isNotEmpty) {
        if (_input.startsWith('-')) {
          _input = _input.substring(1);
        } else {
          _input = '-$_input';
        }
        if (_input == '-') _input = '';
        return;
      }

      if (_acc != null && _op == null) {
        _acc = -_acc!;
        return;
      }

      _input = '-';
    });
  }

  void _percent() {
    if (_input.isNotEmpty) {
      final v = double.tryParse(_input);
      if (v == null) return;
      setState(() {
        _input = _format(v / 100);
      });
      return;
    }

    if (_acc != null && _op == null) {
      setState(() {
        _acc = _acc! / 100;
      });
    }
  }

  void _setOp(String op) {
    final cur = _parseForOp();

    setState(() {
      if (_acc == null) {
        _acc = cur;
      } else if (_op != null) {
        _acc = _apply(_acc!, _op!, cur);
      }
      _op = op;
      _exprLine = '${_format(_acc!)} $op';
      _input = '';
    });
  }

  void _equals() {
    if (_acc == null || _op == null) return;
    final cur = _parseForEquals();
    if (cur == null) return;

    final r = _apply(_acc!, _op!, cur);
    final left = _exprPrefixOverride != null
        ? '${_exprPrefixOverride!} + ${_format(cur)}'
        : '${_format(_acc!)} $_op ${_format(cur)}';
    setState(() {
      _exprLine = '$left = ${_format(r)}';
      _acc = r;
      _op = null;
      _input = '';
      _exprPrefixOverride = null;
      _lastExprLeft = left;
      _lastResult = r;
    });
  }

  double _parseForOp() {
    if (_input.isNotEmpty) return double.tryParse(_input) ?? 0;
    if (_acc != null) return _acc!;
    return 0;
  }

  double? _parseForEquals() {
    if (_input.isEmpty) return null;
    return double.tryParse(_input);
  }

  String _displayValue() {
    if (_input.isNotEmpty) return _input;
    if (_acc != null) return _format(_acc!);
    return '0';
  }

  double _apply(double a, String op, double b) {
    switch (op) {
      case '+':
        return a + b;
      case '-':
        return a - b;
      case '×':
        return a * b;
      case '÷':
        return b == 0 ? double.nan : a / b;
      default:
        return b;
    }
  }

  String _format(double v) {
    if (v.isNaN) return 'Error';
    final s = v.toStringAsFixed(10);
    return s.replaceFirst(RegExp(r'\.?0+$'), '');
  }

  String _timeCodeDigits(DateTime now) {
    return '${now.month}'
        '${now.day.toString().padLeft(2, '0')}'
        '${now.hour.toString().padLeft(2, '0')}'
        '${now.minute.toString().padLeft(2, '0')}';
  }

  void _insertTimeDiff() {
    if (!mounted) return;
    if (_lastResult == null || _lastExprLeft.isEmpty) return;
    if (_op != null) return;

    final now = DateTime.now();
    final targetStr = _timeCodeDigits(now);
    final target = int.tryParse(targetStr);
    if (target == null) return;

    final diff = target - _lastResult!;
    final diffStr = _format(diff);

    setState(() {
      _acc = _lastResult;
      _op = '+';
      _input = diffStr;
      _exprLine = '$_lastExprLeft +';
      _exprPrefixOverride = _lastExprLeft;
    });
  }

  @override
  Widget build(BuildContext context) {
    final clearLabel = _input.isEmpty ? 'AC' : 'C';
    final clearAction = _input.isEmpty ? _allClear : _clearEntry;

    const bgTop = Color(0xFF050A14);
    const bgBottom = Color(0xFF061B2C);

    const digitFill = Color(0xFF0B1222);
    const fnFill = Color(0xFF131A2F);
    const opFill = Color(0xFF072A3A);
    const eqFill = Color(0xFF0B3550);

    const digitFg = Color(0xFFEAF2FF);
    const fnFg = Color(0xFFB7C5FF);
    const opFg = Color(0xFF00E5FF);

    final rows = <List<_Btn>>[
      [
        _Btn(clearLabel, onTap: clearAction, fill: fnFill, fg: fnFg),
        _Btn('±', onTap: _toggleSign, fill: fnFill, fg: fnFg),
        _Btn('%', onTap: _percent, fill: fnFill, fg: fnFg),
        _Btn('÷', onTap: () => _setOp('÷'), fill: opFill, fg: opFg),
      ],
      [
        _Btn('7', onTap: () => _append('7'), fill: digitFill, fg: digitFg),
        _Btn('8', onTap: () => _append('8'), fill: digitFill, fg: digitFg),
        _Btn('9', onTap: () => _append('9'), fill: digitFill, fg: digitFg),
        _Btn('×', onTap: () => _setOp('×'), fill: opFill, fg: opFg),
      ],
      [
        _Btn('4', onTap: () => _append('4'), fill: digitFill, fg: digitFg),
        _Btn('5', onTap: () => _append('5'), fill: digitFill, fg: digitFg),
        _Btn('6', onTap: () => _append('6'), fill: digitFill, fg: digitFg),
        _Btn('-', onTap: () => _setOp('-'), fill: opFill, fg: opFg),
      ],
      [
        _Btn('1', onTap: () => _append('1'), fill: digitFill, fg: digitFg),
        _Btn('2', onTap: () => _append('2'), fill: digitFill, fg: digitFg),
        _Btn('3', onTap: () => _append('3'), fill: digitFill, fg: digitFg),
        _Btn('+', onTap: () => _setOp('+'), fill: opFill, fg: opFg),
      ],
      [
        _Btn(
          '0',
          onTap: () => _append('0'),
          span: 2,
          fill: digitFill,
          fg: digitFg,
        ),
        _Btn('.', onTap: () => _append('.'), fill: digitFill, fg: digitFg),
        _Btn('=', onTap: _equals, fill: eqFill, fg: opFg),
      ],
    ];

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [bgTop, bgBottom],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                flex: 2,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  alignment: Alignment.bottomRight,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _exprLine,
                              key: const Key('exprLine'),
                              maxLines: 2,
                              textAlign: TextAlign.right,
                              style: const TextStyle(
                                fontSize: 18,
                                color: Color(0xFF9FB2D3),
                              ),
                            ),
                          ),
                          IconButton(
                            key: const Key('backspace'),
                            onPressed: _backspace,
                            color: opFg,
                            icon: const Icon(Icons.backspace_outlined),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _displayValue(),
                        key: const Key('displayValue'),
                        maxLines: 2,
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontSize: 52,
                          fontWeight: FontWeight.w500,
                          color: digitFg,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                flex: 3,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: _ButtonPanel(rows: rows),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Btn {
  final String label;
  final VoidCallback onTap;
  final Color? fill;
  final Color? fg;
  final int span;
  _Btn(this.label, {required this.onTap, this.fill, this.fg, this.span = 1});
}

class _ButtonPanel extends StatelessWidget {
  final List<List<_Btn>> rows;
  const _ButtonPanel({required this.rows});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 10.0;
        const cols = 4;
        final cellW = math.max(
          0.0,
          (constraints.maxWidth - gap * (cols - 1)) / cols,
        );
        final cellH = math.max(
          0.0,
          (constraints.maxHeight - gap * (rows.length - 1)) / rows.length,
        );

        return Column(
          children: [
            for (var r = 0; r < rows.length; r++) ...[
              if (r > 0) const SizedBox(height: gap),
              Row(
                children: [
                  for (var c = 0; c < rows[r].length; c++) ...[
                    if (c > 0) const SizedBox(width: gap),
                    _CalcButton(
                      btn: rows[r][c],
                      width:
                          cellW * rows[r][c].span + gap * (rows[r][c].span - 1),
                      height: cellH,
                    ),
                  ],
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

class _CalcButton extends StatelessWidget {
  final _Btn btn;
  final double width;
  final double height;
  const _CalcButton({
    required this.btn,
    required this.width,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    final fill = btn.fill ?? const Color(0xFF303030);
    final fg = btn.fg ?? Colors.white;
    final isAccent = btn.fg == const Color(0xFF00E5FF);
    final borderColor = isAccent
        ? const Color(0x6600E5FF)
        : const Color(0x331C2B44);

    return SizedBox(
      key: Key('btn_${btn.label}'),
      width: width,
      height: height,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: borderColor, width: 1),
            boxShadow: [
              if (isAccent)
                const BoxShadow(
                  color: Color(0x3300E5FF),
                  blurRadius: 18,
                  spreadRadius: 0,
                ),
              const BoxShadow(
                color: Color(0x66000000),
                blurRadius: 10,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: btn.onTap,
            child: Center(
              child: Text(
                btn.label,
                style: TextStyle(
                  fontSize: btn.label.length <= 2 ? 26 : 18,
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
