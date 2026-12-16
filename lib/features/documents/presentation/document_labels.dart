import '../../../app/translations/app_string.dart';
import '../../../app/translations/strings.dart';
import '../domain/document.dart';

AppString documentTypeLabel(DocumentType t) => switch (t) {
  DocumentType.prescription => Strings.documentTypePrescription,
  DocumentType.report => Strings.documentTypeReport,
  DocumentType.note => Strings.documentTypeNote,
};

AppString documentProblemText(DocumentProblem p) => switch (p) {
  DocumentProblem.titleEmpty => Strings.documentErrTitleEmpty,
  DocumentProblem.titleTooLong => Strings.documentErrTitleLong,
  DocumentProblem.bodyEmpty => Strings.documentErrBodyEmpty,
  DocumentProblem.bodyTooLong => Strings.documentErrBodyLong,
};

/// The message for [p], with its limit filled in.
String documentProblemMessage(DocumentProblem p, String Function(int) digits) {
  final max = switch (p) {
    DocumentProblem.titleTooLong => DocumentLimits.maxTitle,
    DocumentProblem.bodyTooLong => DocumentLimits.maxBody,
    _ => 0,
  };
  return documentProblemText(p).withParams({'max': digits(max)});
}
