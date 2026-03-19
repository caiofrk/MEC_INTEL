// providers.dart — Application State (Provider pattern)

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import '../services/api_service.dart';

// ─── Settings Provider ────────────────────────────────────────────────────────

class SettingsProvider extends ChangeNotifier {
  static const _urlKey = 'backend_url';
  static const _defaultUrl = 'http://127.0.0.1:8000';

  String _backendUrl = _defaultUrl;
  String get backendUrl => _backendUrl;

  final ApiService api;

  SettingsProvider({required this.api});

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _backendUrl = prefs.getString(_urlKey) ?? _defaultUrl;
    api.updateBaseUrl(_backendUrl);
    notifyListeners();
  }

  Future<void> setBackendUrl(String url) async {
    _backendUrl = url;
    api.updateBaseUrl(url);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_urlKey, url);
    notifyListeners();
  }
}

// ─── Library Provider ─────────────────────────────────────────────────────────

enum LibraryState { idle, loading, error }

class LibraryProvider extends ChangeNotifier {
  final ApiService api;
  LibraryProvider({required this.api});

  List<ManualMeta> _manuals = [];
  LibraryStats? _stats;
  LibraryState _state = LibraryState.idle;
  String? _error;

  List<ManualMeta> get manuals => _manuals;
  LibraryStats? get stats => _stats;
  LibraryState get state => _state;
  String? get error => _error;
  bool get isBlankSlate => _manuals.isEmpty && _state == LibraryState.idle;

  Future<void> refresh() async {
    _state = LibraryState.loading;
    _error = null;
    notifyListeners();
    try {
      _manuals = await api.listManuals();
      _stats = await api.getStats();
      _state = LibraryState.idle;
    } catch (e) {
      _error = _parseError(e);
      _state = LibraryState.error;
    }
    notifyListeners();
  }

  Future<bool> deleteManual(String id) async {
    try {
      await api.deleteManual(id);
      _manuals.removeWhere((m) => m.id == id);
      notifyListeners();
      await refresh();
      return true;
    } catch (e) {
      _error = _parseError(e);
      notifyListeners();
      return false;
    }
  }
}

// ─── Ingest Provider ──────────────────────────────────────────────────────────

enum IngestState { idle, uploading, done, error }

class IngestProvider extends ChangeNotifier {
  final ApiService api;
  final LibraryProvider library;
  IngestProvider({required this.api, required this.library});

  IngestState _state = IngestState.idle;
  String? _error;
  IngestResponse? _result;
  double _progress = 0.0;

  IngestState get state => _state;
  String? get error => _error;
  IngestResponse? get result => _result;
  double get progress => _progress;

  Future<void> uploadFile(String filePath, String fileName) async {
    _state = IngestState.uploading;
    _progress = 0.0;
    _error = null;
    _result = null;
    notifyListeners();

    try {
      _result = await api.uploadManual(
        filePath,
        fileName,
        onProgress: (sent, total) {
          if (total > 0) {
            _progress = sent / total;
            notifyListeners();
          }
        },
      );
      _state = IngestState.done;
      await library.refresh();
    } catch (e) {
      _error = _parseError(e);
      _state = IngestState.error;
    }
    notifyListeners();
  }

  void reset() {
    _state = IngestState.idle;
    _error = null;
    _result = null;
    _progress = 0.0;
    notifyListeners();
  }
}

// ─── Query Provider ───────────────────────────────────────────────────────────

enum QueryState { idle, loading, done, error }

class QueryProvider extends ChangeNotifier {
  final ApiService api;
  QueryProvider({required this.api});

  QueryState _state = QueryState.idle;
  QueryResponse? _response;
  String? _error;
  String? _scopedManualId;
  String? _scopedManualTitle;

  QueryState get state => _state;
  QueryResponse? get response => _response;
  String? get error => _error;
  String? get scopedManualId => _scopedManualId;
  String? get scopedManualTitle => _scopedManualTitle;

  void setScopeManual(String? id, String? title) {
    _scopedManualId = id;
    _scopedManualTitle = title;
    notifyListeners();
  }

  Future<void> ask(String question) async {
    _state = QueryState.loading;
    _error = null;
    notifyListeners();
    try {
      _response = await api.query(question, manualId: _scopedManualId);
      _state = QueryState.done;
    } catch (e) {
      _error = _parseError(e);
      _state = QueryState.error;
    }
    notifyListeners();
  }

  void clear() {
    _state = QueryState.idle;
    _response = null;
    _error = null;
    notifyListeners();
  }
}

// ─── Helpers ──────────────────────────────────────────────────────────────────

String _parseError(Object e) {
  if (e.toString().contains('Connection refused')) {
    return 'Cannot reach backend. Is the server running at the configured URL?';
  }
  return e.toString();
}
