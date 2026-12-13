import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import 'api/api.dart';

/// Records saved without a network wait here until they can be sent (AC-27, ADR-012). Each one
/// carries its `client_record_id`, so sending it twice never creates two records.
class Outbox {
  Outbox([this._file]);

  final Future<File?> Function()? _file;
  List<Json>? _items;

  Future<List<Json>> _load() async {
    final cached = _items;
    if (cached != null) return cached;
    final file = await _file?.call();
    var items = <Json>[];
    if (file != null && file.existsSync()) {
      try {
        items = [
          for (final item in jsonDecode(await file.readAsString()) as List)
            item as Json,
        ];
      } on FormatException {
        // A damaged file loses only the queue, never the app.
      }
    }
    return _items = items;
  }

  Future<void> _save(List<Json> items) async {
    _items = items;
    await (await _file?.call())?.writeAsString(jsonEncode(items), flush: true);
  }

  Future<int> get length async => (await _load()).length;

  /// Queues the body of a record, as [ApiClient.prepareRecord] made it.
  Future<void> add(Json body) async {
    final items = await _load();
    if (items.any(
      (item) => item['client_record_id'] == body['client_record_id'],
    )) {
      return;
    }
    await _save([...items, body]);
  }

  /// Sends what is waiting, oldest first, and returns how many were saved. A network failure
  /// stops it for later; a record the API refuses for good is dropped so it cannot block the rest.
  Future<int> flush(ApiClient api) async {
    var sent = 0;
    for (final body in [...await _load()]) {
      try {
        await api.sendRecord(body);
      } on ApiException catch (error) {
        final retry =
            error.status == 0 || error.status >= 500 || error.status == 401;
        if (retry) break;
      }
      await _save([...await _load()]..remove(body));
      sent++;
    }
    return sent;
  }
}

Future<File?> _defaultFile() async {
  try {
    final dir = await getApplicationSupportDirectory();
    return File('${dir.path}/outbox.json');
  } on MissingPluginException {
    return null; // no native side: the queue lives only in memory
  }
}

final outboxProvider = Provider<Outbox>((ref) => Outbox(_defaultFile));
