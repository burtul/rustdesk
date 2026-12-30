// SC keyboard overlay for the mobile remote session.
// Ported from GameNative's split-trackpad on-screen keyboard
// (utkarshdalal/GameNative, app/gamenative/steamcontroller/ScKeyboard.kt):
// two 5x5 grids (left: 1-5/qwerty-asdfg-zxcvb, right: 6-0/yuiop-hjkl/nm),
// sticky Shift, a symbol page, Space/Enter/Backspace. A tap sends the key
// straight to the remote session via the standard InputModel.inputKey path,
// so no Android IME is involved.
import 'package:flutter/material.dart';

import '../../models/model.dart';

enum _KbKeyType { chr, shift, backspace, space, enter, close, sym, abc, empty }

class _KbKey {
  final String label;
  final String? char; // character(s) sent to the remote; null for special keys
  final _KbKeyType type;
  const _KbKey(this.label, this.char, this.type);
  const _KbKey.chr(String c) : this(c, c, _KbKeyType.chr);
  const _KbKey.glyph(String glyph) : this(glyph, glyph, _KbKeyType.chr);
  const _KbKey.special(String label, _KbKeyType t) : this(label, null, t);
  const _KbKey.empty() : this('', null, _KbKeyType.empty);
}

class _ScKeyboardLayout {
  static const cols = 5;
  static const rows = 5;

  static const left = <_KbKey>[
    _KbKey.chr('1'), _KbKey.chr('2'), _KbKey.chr('3'), _KbKey.chr('4'), _KbKey.chr('5'),
    _KbKey.chr('q'), _KbKey.chr('w'), _KbKey.chr('e'), _KbKey.chr('r'), _KbKey.chr('t'),
    _KbKey.chr('a'), _KbKey.chr('s'), _KbKey.chr('d'), _KbKey.chr('f'), _KbKey.chr('g'),
    _KbKey.chr('z'), _KbKey.chr('x'), _KbKey.chr('c'), _KbKey.chr('v'), _KbKey.chr('b'),
    _KbKey.special('Shift', _KbKeyType.shift), _KbKey.chr(','), _KbKey.chr('.'), _KbKey.chr('-'), _KbKey.special('space', _KbKeyType.space),
  ];

  static const right = <_KbKey>[
    _KbKey.chr('6'), _KbKey.chr('7'), _KbKey.chr('8'), _KbKey.chr('9'), _KbKey.chr('0'),
    _KbKey.chr('y'), _KbKey.chr('u'), _KbKey.chr('i'), _KbKey.chr('o'), _KbKey.chr('p'),
    _KbKey.chr('h'), _KbKey.chr('j'), _KbKey.chr('k'), _KbKey.chr('l'), _KbKey.special('Enter', _KbKeyType.enter),
    _KbKey.chr('n'), _KbKey.chr('m'), _KbKey.special('BS', _KbKeyType.backspace), _KbKey.special('Close', _KbKeyType.close), _KbKey.special('?123', _KbKeyType.sym),
    _KbKey.special('space', _KbKeyType.space), _KbKey.empty(), _KbKey.empty(), _KbKey.empty(), _KbKey.empty(),
  ];

  // Symbol page: functional keys keep their place, character cells become symbols.
  static const leftSym = <_KbKey>[
    _KbKey.glyph('!'), _KbKey.glyph('@'), _KbKey.glyph('#'), _KbKey.glyph('$'), _KbKey.glyph('%'),
    _KbKey.glyph('^'), _KbKey.glyph('&'), _KbKey.glyph('*'), _KbKey.glyph('('), _KbKey.glyph(')'),
    _KbKey.chr('-'), _KbKey.glyph('_'), _KbKey.chr('='), _KbKey.glyph('+'), _KbKey.chr('\\'),
    _KbKey.glyph('|'), _KbKey.chr(';'), _KbKey.glyph(':'), _KbKey.chr("'"), _KbKey.glyph('"'),
    _KbKey.special('Shift', _KbKeyType.shift), _KbKey.chr('`'), _KbKey.glyph('~'), _KbKey.chr('/'), _KbKey.special('space', _KbKeyType.space),
  ];

  static const rightSym = <_KbKey>[
    _KbKey.chr('['), _KbKey.chr(']'), _KbKey.glyph('{'), _KbKey.glyph('}'), _KbKey.glyph('?'),
    _KbKey.glyph('<'), _KbKey.glyph('>'), _KbKey.chr(','), _KbKey.chr('.'), _KbKey.empty(),
    _KbKey.empty(), _KbKey.empty(), _KbKey.empty(), _KbKey.empty(), _KbKey.special('Enter', _KbKeyType.enter),
    _KbKey.empty(), _KbKey.empty(), _KbKey.special('BS', _KbKeyType.backspace), _KbKey.special('Close', _KbKeyType.close), _KbKey.special('ABC', _KbKeyType.abc),
    _KbKey.special('space', _KbKeyType.space), _KbKey.empty(), _KbKey.empty(), _KbKey.empty(), _KbKey.empty(),
  ];

  static List<_KbKey> leftFor(bool symbols) => symbols ? leftSym : left;
  static List<_KbKey> rightFor(bool symbols) => symbols ? rightSym : right;
}

/// Floating split keyboard over the remote canvas. Owns its toggle button so
/// the integration into the remote page is a single widget insertion.
class ScKeyboardOverlay extends StatefulWidget {
  final Ffi ffi;
  const ScKeyboardOverlay({super.key, required this.ffi});

  @override
  State<ScKeyboardOverlay> createState() => _ScKeyboardOverlayState();
}

class _ScKeyboardOverlayState extends State<ScKeyboardOverlay> {
  bool _open = false;
  bool _shift = false;
  bool _symbols = false;

  void _send(String name, {bool? down, bool? press}) {
    widget.ffi.inputModel.inputKey(name, down: down, press: press);
  }

  void _tapKey(_KbKey key) {
    switch (key.type) {
      case _KbKeyType.chr:
        if (key.char == null || key.char!.isEmpty) return;
        if (_shift && key.char!.length == 1) {
          // Hold Shift, press the base key, release Shift.
          _send('VK_SHIFT', down: true, press: false);
          _send(key.char!);
          _send('VK_SHIFT', down: false, press: false);
          setState(() => _shift = false);
        } else {
          _send(key.char!);
        }
        break;
      case _KbKeyType.shift:
        setState(() => _shift = !_shift);
        break;
      case _KbKeyType.sym:
      case _KbKeyType.abc:
        setState(() => _symbols = !_symbols);
        break;
      case _KbKeyType.backspace:
        _send('VK_BACK');
        break;
      case _KbKeyType.space:
        _send('VK_SPACE');
        break;
      case _KbKeyType.enter:
        _send('VK_RETURN');
        break;
      case _KbKeyType.close:
        setState(() {
          _open = false;
          _shift = false;
          _symbols = false;
        });
        break;
      case _KbKeyType.empty:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_open) {
      return Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Material(
            color: Colors.black54,
            borderRadius: BorderRadius.circular(24),
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: () => setState(() => _open = true),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Icon(Icons.keyboard, color: Colors.white, size: 22),
              ),
            ),
          ),
        ),
      );
    }
    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0x96000000),
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.all(6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _grid(_ScKeyboardLayout.leftFor(_symbols))),
              const SizedBox(width: 10),
              Expanded(child: _grid(_ScKeyboardLayout.rightFor(_symbols))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _grid(List<_KbKey> keys) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int row = 0; row < _ScKeyboardLayout.rows; row++)
          Row(
            children: [
              for (int col = 0; col < _ScKeyboardLayout.cols; col++)
                Expanded(
                  child: _cell(keys[row * _ScKeyboardLayout.cols + col]),
                ),
            ],
          ),
      ],
    );
  }

  Widget _cell(_KbKey key) {
    if (key.type == _KbKeyType.empty) return const SizedBox();
    final isShiftCell = key.type == _KbKeyType.shift;
    final isToggle = key.type == _KbKeyType.sym || key.type == _KbKeyType.abc;
    Color bg = const Color(0xD2282C34);
    if (isShiftCell && _shift) bg = const Color(0xEB4CAF50);
    if (isToggle) bg = const Color(0xD23A4048);
    final label = key.label == 'space' ? '␣' : key.label;
    return Padding(
      padding: const EdgeInsets.all(2),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: () => _tapKey(key),
          child: SizedBox(
            height: 34,
            child: Center(
              child: Text(
                _shift && key.type == _KbKeyType.chr && key.label.length == 1
                    ? key.label.toUpperCase()
                    : label,
                style: const TextStyle(color: Colors.white, fontSize: 13),
                overflow: TextOverflow.clip,
                maxLines: 1,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
