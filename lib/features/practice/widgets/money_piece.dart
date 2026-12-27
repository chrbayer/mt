import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../domain/money.dart';
import '../../../l10n/formatters.dart';
import '../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';

/// Coins and notes drawn by code: a round shape or a rectangle, a colour and
/// the value. Deliberately no imitation of any real design.
///
/// All sizes are in "millimetres" and scaled by a `unit` in dp, so the coins
/// keep the size order of the real ones.
class MoneyStyle {
  /// The face, and the ring around it for the two-coloured coins.
  final Color face;
  final Color? ring;

  const MoneyStyle(this.face, [this.ring]);

  /// The value is written in this on every face.
  static const ink = AppColors.text;

  static const _copper = Color(0xFFD59266);
  static const _gold = Color(0xFFE9C75B);
  static const _silver = Color(0xFFD6DAE0);

  static MoneyStyle of(Currency currency, int cents) => switch (currency) {
        Currency.euro => switch (cents) {
            1 || 2 || 5 => const MoneyStyle(_copper),
            10 || 20 || 50 => const MoneyStyle(_gold),
            100 => const MoneyStyle(_silver, _gold),
            200 => const MoneyStyle(_gold, _silver),
            500 => const MoneyStyle(Color(0xFFD5D8DD)),
            1000 => const MoneyStyle(Color(0xFFF4B4AE)),
            2000 => const MoneyStyle(Color(0xFFB7D2F6)),
            5000 => const MoneyStyle(Color(0xFFFAC78D)),
            _ => const MoneyStyle(Color(0xFFBDE4B1)),
          },
        Currency.usDollar => switch (cents) {
            1 => const MoneyStyle(_copper),
            5 || 10 || 25 => const MoneyStyle(_silver),
            100 => const MoneyStyle(Color(0xFFE6EEDC)),
            500 => const MoneyStyle(Color(0xFFD3E0B4)),
            1000 => const MoneyStyle(Color(0xFFB9DDC6)),
            2000 => const MoneyStyle(Color(0xFFA5CF9F)),
            5000 => const MoneyStyle(Color(0xFFC9CFA0)),
            _ => const MoneyStyle(Color(0xFF9CCCC0)),
          },
      };
}

const _noteWidth = 46.0;
const _noteHeight = 23.0;
const _largestCoin = 25.75;

/// Diameter of a coin or the box of a note, in millimetres.
Size moneySize(Currency currency, int cents) {
  if (currency.isNote(cents)) return const Size(_noteWidth, _noteHeight);
  final d = switch (currency) {
    Currency.euro => switch (cents) {
        1 => 16.25,
        2 => 18.75,
        5 => 21.25,
        10 => 19.75,
        20 => 22.25,
        50 => 24.25,
        100 => 23.25,
        _ => _largestCoin,
      },
    Currency.usDollar => switch (cents) {
        1 => 19.05,
        5 => 21.21,
        10 => 17.91,
        _ => 24.26,
      },
  };
  return Size(d, d);
}

/// One coin or note.
class MoneyPiece extends StatelessWidget {
  final int cents;

  /// Dp per millimetre.
  final double unit;

  const MoneyPiece({super.key, required this.cents, required this.unit});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final currency = currencyOf(l10n);
    final style = MoneyStyle.of(currency, cents);
    final size = moneySize(currency, cents) * unit;
    final note = currency.isNote(cents);
    final value = formatPiece(l10n, cents);
    // Number over unit where the language writes a space: "50 / ct".
    final text = FittedBox(
      fit: BoxFit.contain,
      child: Text(
        note ? value : value.replaceFirst(RegExp(r'\s'), '\n'),
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 40,
          height: 1,
          fontWeight: FontWeight.w700,
          color: MoneyStyle.ink,
        ),
      ),
    );

    final Widget shape;
    if (note) {
      shape = Container(
        padding: EdgeInsets.all(unit * 1.8),
        decoration: BoxDecoration(
          color: style.face,
          borderRadius: BorderRadius.circular(unit * 2),
          border: Border.all(color: AppColors.textMuted, width: 1.5),
        ),
        child: Container(
          alignment: Alignment.center,
          padding: EdgeInsets.all(unit * 1.5),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.textMuted, width: 1),
            borderRadius: BorderRadius.circular(unit),
          ),
          child: text,
        ),
      );
    } else {
      Widget disc(Color color, {Widget? child, bool edge = true}) => Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: edge
                  ? Border.all(color: AppColors.textMuted, width: 1.5)
                  : null,
            ),
            child: child,
          );
      final label = SizedBox(
        width: size.width * (style.ring == null ? 0.66 : 0.58),
        height: size.width * (style.ring == null ? 0.66 : 0.58),
        child: text,
      );
      shape = style.ring == null
          ? disc(style.face, child: label)
          : disc(
              style.ring!,
              child: SizedBox(
                width: size.width * 0.74,
                height: size.width * 0.74,
                child: disc(style.face, edge: false, child: label),
              ),
            );
    }

    return Semantics(
      label: value,
      excludeSemantics: true,
      child: SizedBox(width: size.width, height: size.height, child: shape),
    );
  }
}

/// A coin or note filling a key of the pad. Coins share one scale, so their
/// sizes still compare; a note takes the width of the key.
class MoneyKeyFace extends StatelessWidget {
  final int cents;
  final Size size;

  const MoneyKeyFace({super.key, required this.cents, required this.size});

  @override
  Widget build(BuildContext context) {
    final currency = currencyOf(context.l10n);
    final side = math.min(size.width, size.height);
    final unit = currency.isNote(cents)
        ? math.min(size.width * 0.9 / _noteWidth, side * 0.9 / _noteHeight)
        : side * 0.9 / _largestCoin;
    return Center(child: MoneyPiece(cents: cents, unit: unit));
  }
}

/// Many pieces side by side, wrapped into rows and as large as the room
/// allows. Nothing moves on a rebuild.
class MoneyPile extends StatelessWidget {
  final List<int> pieces;

  /// The largest scale, in dp per millimetre.
  final double maxUnit;

  static const _gap = 10.0;

  const MoneyPile({super.key, required this.pieces, this.maxUnit = 4.6});

  /// The rows at [unit] within [width].
  List<List<int>> _rows(Currency currency, double unit, double width) {
    final rows = <List<int>>[];
    var used = 0.0;
    for (final piece in pieces) {
      final w = moneySize(currency, piece).width * unit;
      if (rows.isEmpty || used + _gap + w > width) {
        rows.add([piece]);
        used = w;
      } else {
        rows.last.add(piece);
        used += _gap + w;
      }
    }
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final currency = currencyOf(context.l10n);
    return LayoutBuilder(
      builder: (context, constraints) {
        if (pieces.isEmpty) return const SizedBox.shrink();
        var unit = maxUnit;
        late List<List<int>> rows;
        while (true) {
          rows = _rows(currency, unit, constraints.maxWidth);
          var height = _gap * (rows.length - 1);
          var width = 0.0;
          for (final row in rows) {
            height += row
                .map((p) => moneySize(currency, p).height * unit)
                .reduce(math.max);
            for (final piece in row) {
              width = math.max(width, moneySize(currency, piece).width * unit);
            }
          }
          if ((height <= constraints.maxHeight &&
                  width <= constraints.maxWidth) ||
              unit < 0.4) {
            break;
          }
          unit *= 0.95;
        }
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final (index, row) in rows.indexed) ...[
              if (index > 0) const SizedBox(height: _gap),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final (i, piece) in row.indexed) ...[
                    if (i > 0) const SizedBox(width: _gap),
                    MoneyPiece(cents: piece, unit: unit),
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
