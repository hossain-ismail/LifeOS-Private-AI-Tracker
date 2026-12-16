/// Cuts a message into one clause per thing the user described.
///
/// Splits on commas, semicolons, the Bangla full stop, line breaks and the
/// words "and" / "আর" / "ও" / "then" / "তারপর". A comma inside a number
/// ("45,000") is not a split.
class Segmenter {
  const Segmenter._();

  static final RegExp _splitters = RegExp(
    r'(?<!\d),|,(?!\d)|[;।،\n]|\s(?:and(?!\s+a\s+half)|then|ar|ebong|ebom|আর|ও|এবং|তারপর)\s',
    caseSensitive: false,
  );

  static List<String> split(String text) => [
    for (final part in text.split(_splitters))
      if (RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(part)) part.trim(),
  ];
}
