/// What kind of paper a document is. Only a label for the user; search treats
/// them all the same.
enum DocumentType { prescription, report, note }

/// A text document the user keeps in the app (typed, pasted or copied from a
/// report). Stored only on the phone, inside the encrypted database.
class Document {
  const Document({
    required this.id,
    required this.title,
    required this.type,
    required this.body,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final DocumentType type;
  final String body;
  final DateTime createdAt;
  final DateTime updatedAt;
}

/// What the user typed on the form.
class DocumentDraft {
  const DocumentDraft({
    required this.title,
    required this.type,
    required this.body,
  });

  final String title;
  final DocumentType type;
  final String body;
}

/// One passage that matched a search, with the document it came from.
class DocumentHit {
  const DocumentHit({
    required this.documentId,
    required this.title,
    required this.type,
    required this.passage,
  });

  final String documentId;
  final String title;
  final DocumentType type;

  /// The user's own words, copied from the document. Never rewritten.
  final String passage;
}

/// Limits, so one document cannot make searching slow or the database huge.
class DocumentLimits {
  const DocumentLimits._();
  static const int maxTitle = 80;
  static const int maxBody = 20000;
}

enum DocumentProblem { titleEmpty, titleTooLong, bodyEmpty, bodyTooLong }

/// The problem with [draft], or null when it can be saved.
DocumentProblem? checkDocument(DocumentDraft draft) {
  final title = draft.title.trim();
  final body = draft.body.trim();
  if (title.isEmpty) return DocumentProblem.titleEmpty;
  if (title.length > DocumentLimits.maxTitle) {
    return DocumentProblem.titleTooLong;
  }
  if (body.isEmpty) return DocumentProblem.bodyEmpty;
  if (body.length > DocumentLimits.maxBody) return DocumentProblem.bodyTooLong;
  return null;
}
