/// Money: which currency a language uses, its coins and notes, how the pile of
/// a counting task is rebuilt, and the things sold in the shopping lessons.
/// No Flutter dependency.
///
/// Amounts are integer cents everywhere. The currency is **not stored**: it
/// follows the language, and every stored task stays solvable in the other.
library;

/// The money a language counts in.
enum Currency {
  euro,
  usDollar;

  /// The currency for the language of the **resolved** locale: the euro where
  /// the app speaks German, French, Spanish or Italian, the dollar wherever it
  /// speaks English, which includes every unknown language.
  static Currency forLanguage(String code) => switch (code.split('_').first) {
        'de' || 'fr' || 'es' || 'it' => euro,
        _ => usDollar,
      };

  /// The pieces on the pad for laying out an amount, smallest first. The last
  /// two are never drawn into an amount.
  List<int> get padPieces => switch (this) {
        euro => const [5, 10, 20, 50, 100, 200, 500, 1000, 2000],
        usDollar => const [5, 10, 25, 100, 500, 1000, 2000],
      };

  /// The coins worth less than one unit, one and two cent pieces included.
  List<int> get coins => switch (this) {
        euro => const [1, 2, 5, 10, 20, 50],
        usDollar => const [1, 5, 10, 25],
      };

  /// What is handed over at the till.
  List<int> get handedAmounts => switch (this) {
        euro => const [100, 200, 500, 1000, 2000],
        usDollar => const [100, 500, 1000, 2000],
      };

  /// Whether a coin or note of exactly [cents] exists.
  bool hasPiece(int cents) => switch (this) {
        euro => const [1, 2, 5, 10, 20, 50, 100, 200, 500, 1000, 2000, 5000,
              10000]
            .contains(cents),
        usDollar => const [1, 5, 10, 25, 100, 500, 1000, 2000, 5000, 10000]
            .contains(cents),
      };

  /// Notes rather than coins: from 5 euros, from one dollar.
  bool isNote(int cents) => cents >= (this == euro ? 500 : 100);
}

/// What a counting lesson lays out. The [code] is stored in `operandC` and is
/// **never renumbered**.
enum CountKind {
  /// Coins below one unit, answered in cents.
  cents(1, 3, 6, 6, 99),

  /// Coins and notes of whole units.
  whole(2, 2, 6, 300, 10000),

  /// Both, answered in two boxes.
  mixed(3, 3, 7, 105, 5000);

  const CountKind(
    this.code,
    this.minPieces,
    this.maxPieces,
    this.minTotal,
    this.maxTotal,
  );

  final int code;
  final int minPieces;
  final int maxPieces;

  /// Bounds of the total, in cents.
  final int minTotal;
  final int maxTotal;

  static CountKind byCode(int code) =>
      values.firstWhere((kind) => kind.code == code);

  /// The pieces that may come up.
  List<int> denominations(Currency currency) => switch (this) {
        cents => currency.coins,
        whole => currency == Currency.euro
            ? const [100, 200, 500, 1000, 2000, 5000]
            : const [100, 500, 1000, 2000, 5000],
        // No one and two cent pieces: these totals land on five cents.
        mixed => currency == Currency.euro
            ? const [5, 10, 20, 50, 100, 200, 500, 1000, 2000]
            : const [5, 10, 25, 100, 500, 1000, 2000],
      };

  /// Whether [pieces] adding up to [total] make a task of this kind.
  bool accepts(List<int> pieces, int total) {
    if (pieces.length < minPieces || pieces.length > maxPieces) return false;
    if (total < minTotal || total > maxTotal) return false;
    if (this != mixed) return true;
    return pieces.any((p) => p < 100) &&
        pieces.any((p) => p >= 100) &&
        total % 100 != 0;
  }
}

final _piles = <(CountKind, Currency), Map<int, List<List<int>>>>{};

/// Every pile of a kind, grouped by its total, each biggest piece first. The
/// order is fixed: a stored task refers to a pile by its place in the list.
Map<int, List<List<int>>> _pilesOf(CountKind kind, Currency currency) =>
    _piles.putIfAbsent((kind, currency), () {
      final values = kind.denominations(currency).reversed.toList();
      final result = <int, List<List<int>>>{};
      final pile = <int>[];
      void extend(int from, int total) {
        if (kind.accepts(pile, total)) {
          result.putIfAbsent(total, () => []).add(List.unmodifiable(pile));
        }
        if (pile.length == kind.maxPieces) return;
        for (var i = from; i < values.length; i++) {
          if (total + values[i] > kind.maxTotal) continue;
          pile.add(values[i]);
          extend(i, total + values[i]);
          pile.removeLast();
        }
      }

      extend(0, 0);
      return result;
    });

/// The seed that brings up exactly [pieces] again.
int pileSeed(CountKind kind, Currency currency, List<int> pieces) {
  final sorted = [...pieces]..sort((a, b) => b.compareTo(a));
  final total = sorted.fold<int>(0, (sum, p) => sum + p);
  final index = _pilesOf(kind, currency)[total]!.indexWhere(
      (pile) => pile.join(',') == sorted.join(','));
  return index + 1;
}

/// The pieces of a counting task, biggest first. Always adds up to [amount],
/// whatever the currency: where no pile of the usual size makes it - a task
/// stored in the other currency - the biggest pieces that fit are taken.
List<int> countPile(
  CountKind kind,
  int amount,
  int seed,
  Currency currency,
) {
  final options = _pilesOf(kind, currency)[amount];
  if (options != null) return options[(seed - 1) % options.length];
  final pieces = <int>[];
  var rest = amount;
  for (final piece in kind.denominations(currency).reversed) {
    while (rest >= piece) {
      pieces.add(piece);
      rest -= piece;
    }
  }
  return pieces;
}

/// The same pile in the order it lies on the table: a little mixed, and the
/// same on every rebuild.
List<int> tableOrder(List<int> pieces, int seed) {
  final result = [...pieces];
  var state = (seed * 7919 + pieces.fold<int>(0, (s, p) => s + p)) & 0x7FFFFFFF;
  for (var i = result.length - 1; i > 0; i--) {
    state = (state * 1103515245 + 12345) & 0x7FFFFFFF;
    final j = (state >> 16) % (i + 1);
    final swap = result[i];
    result[i] = result[j];
    result[j] = swap;
  }
  return result;
}

/// Something sold at the bazaar. The [code] is stored inside a task and is
/// **never renumbered**; the prices belong to the code.
class ShopItem {
  final int code;
  final String emoji;

  /// Price in the whole-unit lesson.
  final int wholeCents;

  /// Price in the price-list lesson.
  final int oddCents;

  const ShopItem(this.code, this.emoji, this.wholeCents, this.oddCents);
}

const shopItems = [
  ShopItem(1, '🍎', 100, 60),
  ShopItem(2, '🍌', 200, 45),
  ShopItem(3, '🍪', 300, 85),
  ShopItem(4, '🍩', 400, 120),
  ShopItem(5, '🌻', 500, 150),
  ShopItem(6, '✏️', 200, 75),
  ShopItem(7, '🎈', 300, 35),
  ShopItem(8, '🎲', 600, 195),
  ShopItem(9, '📕', 800, 450),
  ShopItem(10, '⚽', 1200, 380),
  ShopItem(11, '🎨', 900, 240),
  ShopItem(12, '🚗', 700, 225),
];

ShopItem shopItem(int code) => shopItems[code - 1];

/// One line of a shopping list, stored as `code * 10 + quantity`.
class Purchase {
  final ShopItem item;
  final int quantity;

  const Purchase(this.item, this.quantity);

  factory Purchase.unpack(int stored) =>
      Purchase(shopItem(stored ~/ 10), stored % 10);

  int get stored => item.code * 10 + quantity;

  int price({required bool whole}) =>
      whole ? item.wholeCents : item.oddCents;

  int total({required bool whole}) => quantity * price(whole: whole);
}

/// The four things on the price list of a shopping task, in catalogue order:
/// the two on the shopping list and two others, the same every time.
List<ShopItem> priceListFor(int storedA, int storedB) {
  final codes = {storedA ~/ 10, storedB ~/ 10};
  var state = (storedA * 131 + storedB) & 0x7FFFFFFF;
  while (codes.length < 4) {
    state = (state * 1103515245 + 12345) & 0x7FFFFFFF;
    codes.add((state >> 16) % shopItems.length + 1);
  }
  return [for (final code in codes.toList()..sort()) shopItem(code)];
}
