import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_state.dart';

/// 本地收藏与足迹：不依赖网络，存 SharedPreferences（JSON 字符串）。
class StorageEntry {
  const StorageEntry({
    required this.fullName,
    required this.kind,
    required this.time,
    this.description,
  });

  final String fullName;
  final String kind; // repo / user
  final DateTime time;
  final String? description;

  String get loginOrOwner => fullName.split('/').first;
  String get name => fullName.contains('/') ? fullName.split('/').last : fullName;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'fullName': fullName,
        'kind': kind,
        'time': time.toIso8601String(),
        if (description != null) 'description': description,
      };

  factory StorageEntry.fromJson(Map<String, dynamic> json) => StorageEntry(
        fullName: '${json['fullName'] ?? ''}',
        kind: '${json['kind'] ?? 'repo'}',
        time: DateTime.tryParse('${json['time'] ?? ''}') ?? DateTime.now(),
        description: json['description'] as String?,
      );
}

class _EntryListController extends Notifier<List<StorageEntry>> {
  _EntryListController(this._key, this._limit);

  final String _key;
  final int _limit;

  SharedPreferences get _prefs => ref.read(prefsProvider);

  @override
  List<StorageEntry> build() {
    final String? raw = _prefs.getString(_key);
    if (raw == null || raw.isEmpty) return const <StorageEntry>[];
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map<String, dynamic>>()
            .map(StorageEntry.fromJson)
            .toList(growable: false);
      }
    } on FormatException {
      return const <StorageEntry>[];
    }
    return const <StorageEntry>[];
  }

  Future<void> _persist(List<StorageEntry> items) async {
    state = items;
    await _prefs.setString(
      _key,
      jsonEncode(items.map((StorageEntry e) => e.toJson()).toList()),
    );
  }

  Future<void> toggle(StorageEntry entry) async {
    final bool exists =
        state.any((StorageEntry e) => e.fullName == entry.fullName);
    if (exists) {
      await _persist(state
          .where((StorageEntry e) => e.fullName != entry.fullName)
          .toList(growable: false));
    } else {
      await _persist(
          <StorageEntry>[entry, ...state].take(_limit).toList(growable: false));
    }
  }

  Future<void> record(StorageEntry entry) async {
    final List<StorageEntry> next = <StorageEntry>[
      entry,
      ...state.where((StorageEntry e) => e.fullName != entry.fullName),
    ].take(_limit).toList(growable: false);
    await _persist(next);
  }

  Future<void> clear() async => _persist(const <StorageEntry>[]);

  Future<void> remove(String fullName) async {
    await _persist(
      state.where((StorageEntry e) => e.fullName != fullName).toList(growable: false),
    );
  }

  Future<void> removeMany(Iterable<String> fullNames) async {
    final Set<String> drop = fullNames.toSet();
    await _persist(
      state.where((StorageEntry e) => !drop.contains(e.fullName)).toList(growable: false),
    );
  }
}

final bookmarkProvider =
    NotifierProvider<_EntryListController, List<StorageEntry>>(
        () => _EntryListController('openhub.bookmarks', 200));

final traceProvider = NotifierProvider<_EntryListController, List<StorageEntry>>(
    () => _EntryListController('openhub.traces', 60));
