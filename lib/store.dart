import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'games.dart';
import 'logic.dart';
import 'models.dart';

/// Guarda tudo no aparelho. Salva a cada toque: fechar o app ou trocar de
/// tela nunca perde o placar.
class Store extends ChangeNotifier {
  static const _kSessions = 'sessions_v1';
  static const _kKeepAwake = 'keep_awake';
  static const _kHaptics = 'haptics';
  static const _kFaceToFace = 'face_to_face';
  static const _kLastNames = 'last_names';
  static const maxUndo = 100;

  SharedPreferences? _prefs;
  final List<Session> sessions = [];
  bool keepAwake = true;
  bool haptics = true;
  bool faceToFace = true;
  List<String> lastNames = [];

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    _prefs = p;
    keepAwake = p.getBool(_kKeepAwake) ?? true;
    haptics = p.getBool(_kHaptics) ?? true;
    faceToFace = p.getBool(_kFaceToFace) ?? true;
    lastNames = p.getStringList(_kLastNames) ?? [];
    sessions.clear();
    final raw = p.getString(_kSessions);
    if (raw != null) {
      try {
        final list = jsonDecode(raw) as List;
        for (final e in list) {
          try {
            sessions.add(Session.fromJson(Map<String, dynamic>.from(e as Map)));
          } catch (_) {
            // ignora uma partida corrompida sem perder as outras
          }
        }
      } catch (_) {}
    }
    _sort();
    notifyListeners();
  }

  void _sort() => sessions.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

  Future<void> _save() async {
    final p = _prefs;
    if (p == null) return;
    await p.setString(_kSessions, jsonEncode(sessions.map((s) => s.toJson()).toList()));
  }

  Future<void> setKeepAwake(bool v) async {
    keepAwake = v;
    await _prefs?.setBool(_kKeepAwake, v);
    notifyListeners();
  }

  Future<void> setHaptics(bool v) async {
    haptics = v;
    await _prefs?.setBool(_kHaptics, v);
    notifyListeners();
  }

  Future<void> setFaceToFace(bool v) async {
    faceToFace = v;
    await _prefs?.setBool(_kFaceToFace, v);
    notifyListeners();
  }

  void tap() {
    if (haptics) HapticFeedback.lightImpact();
  }

  void bigTap() {
    if (haptics) HapticFeedback.mediumImpact();
  }

  String _newId() {
    final r = Random();
    return '${DateTime.now().microsecondsSinceEpoch}-${r.nextInt(1 << 30)}';
  }

  Session create(GameDef g, List<String> players, int? target, int start) {
    final now = DateTime.now();
    final s = Session(
      id: _newId(),
      gameId: g.id,
      createdAt: now,
      updatedAt: now,
      players: players,
      target: target,
      start: start,
      state: initialState(g, players.length, start),
    );
    sessions.insert(0, s);
    if (!g.teams) {
      lastNames = players;
      _prefs?.setStringList(_kLastNames, players);
    }
    _save();
    notifyListeners();
    return s;
  }

  /// Aplica uma mudança guardando o estado anterior para o "desfazer".
  void update(Session s, Map<String, dynamic> newState, {String? logLine}) {
    s.undo.add(jsonEncode(s.state));
    if (s.undo.length > maxUndo) s.undo.removeAt(0);
    s.state = newState;
    if (logLine != null) {
      s.log.add('${_hhmm(DateTime.now())}  $logLine');
      if (s.log.length > 500) s.log.removeAt(0);
    }
    s.updatedAt = DateTime.now();
    _sort();
    _save();
    notifyListeners();
  }

  bool undo(Session s) {
    if (s.undo.isEmpty) return false;
    s.state = Map<String, dynamic>.from(jsonDecode(s.undo.removeLast()) as Map);
    s.log.add('${_hhmm(DateTime.now())}  Desfeito');
    final o = outcomeFor(s);
    if (o != null && o.over) {
      s.finished = true;
      s.result = winnersText(s, o.winners);
    } else {
      s.finished = false;
      s.result = null;
    }
    s.updatedAt = DateTime.now();
    _save();
    notifyListeners();
    return true;
  }

  void finish(Session s, String result) {
    if (s.finished && s.result == result) return;
    // partida terminada guarda só os últimos passos de desfazer (arquivo menor)
    if (s.undo.length > 20) s.undo = s.undo.sublist(s.undo.length - 20);
    s.finished = true;
    s.result = result;
    s.log.add('${_hhmm(DateTime.now())}  Fim: $result');
    s.updatedAt = DateTime.now();
    _save();
    notifyListeners();
  }

  void reopen(Session s) {
    if (!s.finished) return;
    s.log.add('${_hhmm(DateTime.now())}  Partida reaberta');
    s.finished = false;
    s.result = null;
    _save();
    notifyListeners();
  }

  void rename(Session s, List<String> names) {
    s.players = names;
    s.updatedAt = DateTime.now();
    _save();
    notifyListeners();
  }

  void restart(Session s) {
    final g = gameById(s.gameId);
    update(s, initialState(g, s.players.length, s.start), logLine: 'Placar zerado');
    reopen(s);
  }

  void delete(Session s) {
    sessions.removeWhere((e) => e.id == s.id);
    _save();
    notifyListeners();
  }

  void deleteFinished() {
    sessions.removeWhere((e) => e.finished);
    _save();
    notifyListeners();
  }

  static String _hhmm(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}
