/// Cuts a document into short passages, so a search can show the part that
/// matters instead of the whole text.
///
/// Paragraphs (lines) are kept together when they fit. A paragraph that is too
/// long is cut at sentence ends (. ? ! ।), and a sentence that is still too long
/// is cut at a space. Nothing is dropped and nothing is rewritten: joining the
/// passages gives back every word of the text.
class DocumentChunker {
  const DocumentChunker({this.maxLength = 400});

  /// The most characters one passage may have.
  final int maxLength;

  List<String> split(String text) {
    final result = <String>[];
    final current = StringBuffer();

    void flush() {
      final s = current.toString().trim();
      if (s.isNotEmpty) result.add(s);
      current.clear();
    }

    for (final paragraph in text.split(RegExp(r'\r?\n'))) {
      final p = paragraph.trim();
      if (p.isEmpty) {
        flush();
        continue;
      }
      for (final piece in _pieces(p)) {
        if (current.isNotEmpty &&
            current.length + 1 + piece.length > maxLength) {
          flush();
        }
        if (current.isNotEmpty) current.write(' ');
        current.write(piece);
      }
      // A new line starts a new passage when the current one is already long.
      if (current.length >= maxLength ~/ 2) flush();
    }
    flush();
    return result;
  }

  /// [paragraph] as pieces no longer than [maxLength].
  List<String> _pieces(String paragraph) {
    if (paragraph.length <= maxLength) return [paragraph];
    final out = <String>[];
    final sentences = RegExp(r'[^.?!।]+[.?!।]*\s*')
        .allMatches(paragraph)
        .map((m) => m[0]!.trim())
        .where((s) => s.isNotEmpty);
    for (final s in sentences) {
      var rest = s;
      while (rest.length > maxLength) {
        var cut = rest.lastIndexOf(' ', maxLength);
        if (cut <= 0) cut = maxLength;
        out.add(rest.substring(0, cut).trim());
        rest = rest.substring(cut).trim();
      }
      if (rest.isNotEmpty) out.add(rest);
    }
    return out;
  }
}
