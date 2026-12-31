/// Pairs of units for the conversion tasks. No Flutter dependency.
///
/// Unit symbols are the same in every language the app speaks, so they are
/// data here rather than text in the ARB files.
library;

/// One big unit and the small one it is made of.
///
/// [code] is what a stored task keeps (in `operandC`), so it must **never be
/// renumbered or reused** - the review list and the statistics rebuild tasks
/// from it.
enum UnitPair {
  meterCentimeter(0, 'm', 'cm', 100),
  centimeterMillimeter(1, 'cm', 'mm', 10),
  kilometerMeter(2, 'km', 'm', 1000),
  kilogramGram(3, 'kg', 'g', 1000),
  tonneKilogram(4, 't', 'kg', 1000),
  hourMinute(5, 'h', 'min', 60),
  minuteSecond(6, 'min', 's', 60);

  const UnitPair(this.code, this.big, this.small, this.factor);

  final int code;
  final String big;
  final String small;

  /// How many [small] make one [big].
  final int factor;

  static UnitPair byCode(int code) =>
      values.firstWhere((pair) => pair.code == code);
}
