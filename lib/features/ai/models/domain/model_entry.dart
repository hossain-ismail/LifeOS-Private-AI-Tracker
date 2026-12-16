/// One downloadable AI model (a single quantized GGUF file).
class ModelEntry {
  const ModelEntry({
    required this.id,
    required this.name,
    required this.quantization,
    required this.sizeBytes,
    required this.sha256,
    required this.url,
    required this.license,
    required this.minRamBytes,
    required this.isDefault,
  });

  final String id;
  final String name;

  /// For example "Q4_K_M". Only 4-bit and 8-bit files are allowed.
  final String quantization;

  /// Exact size of the file in bytes.
  final int sizeBytes;

  /// Lower-case hex SHA-256 of the whole file.
  final String sha256;
  final String url;
  final String license;

  /// Total phone RAM we ask for before offering this model.
  final int minRamBytes;

  /// The model recommended when the phone can run it.
  final bool isDefault;

  /// File name used on the phone.
  String get fileName => '$id.gguf';
}
