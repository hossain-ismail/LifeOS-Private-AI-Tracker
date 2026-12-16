import '../../../settings/domain/settings_repository.dart';
import 'llm_engine.dart';
import 'model_catalog.dart';
import 'model_store.dart';

/// Gets the user's chosen model into memory when something needs it.
///
/// Features that can work without a model (Quick Add's rules) ask for it
/// quietly and carry on if there is none.
class ModelSession {
  ModelSession({
    required this.catalog,
    required this.store,
    required this.engine,
    required this.settings,
    this.selectedKey = 'ai_selected_model_id',
  });

  final ModelCatalog catalog;
  final ModelStore store;
  final LlmEngine engine;
  final SettingsRepository settings;
  final String selectedKey;

  Future<bool>? _loading;

  /// True when a model is ready to answer. Loads the chosen one if needed.
  /// Never throws: a model that will not load just means "no model".
  Future<bool> ensureLoaded() {
    if (engine.isLoaded) return Future.value(true);
    return _loading ??= _load().whenComplete(() => _loading = null);
  }

  Future<bool> _load() async {
    final id = await settings.get(selectedKey);
    if (id == null || id.isEmpty) return false;
    final entry = catalog.byId(id);
    if (entry == null) return false;
    final path = await store.pathOf(entry);
    if (path == null) return false;
    try {
      await engine.load(path);
      return engine.isLoaded;
    } on LlmEngineException {
      return false;
    }
  }
}
