/// How a written multiplication is set out. No Flutter dependency.
///
/// A property of the language like `ClockSpeech` and `Currency`: taken from
/// the resolved locale, never stored.
library;

enum MulNotation {
  /// `236 · 4` on one line with the result below, as German schools write it.
  inLine,

  /// The factor under the number.
  stacked;

  static MulNotation forLanguage(String languageCode) =>
      languageCode == 'de' ? inLine : stacked;
}
