import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../core/api/api.dart';
import '../../l10n/app_localizations.dart';

/// The units the API accepts for the records of an area.
List<String> unitsFor(String? areaSlug) => switch (areaSlug) {
  'studies' || 'exercise' || 'sleep' => const ['min', 'h'],
  'nutrition' => const ['kcal', 'times'],
  _ => const ['min', 'h', 'times'],
};

/// The area defines the type of its records.
String typeLabel(AppLocalizations l10n, String areaSlug) => switch (areaSlug) {
  'studies' => l10n.typeStudy,
  'exercise' => l10n.typeWorkout,
  'sleep' => l10n.typeSleep,
  'nutrition' => l10n.typeMeal,
  _ => l10n.typeActivity,
};

/// A record while the user edits it: a proposal, a manual entry or a correction.
class RecordDraft {
  RecordDraft({
    this.areaId,
    this.unit,
    this.start,
    this._end,
    this._originalValue,
    this._originalState,
    this.sourceSpan,
    this.payload,
  }) : _originalStart = start,
       _originalAreaId = areaId,
       value = TextEditingController(
         text: _originalValue == null ? '' : _plain(_originalValue),
       );

  RecordDraft.proposed(ProposedEvent event)
    : this(
        areaId: event.areaId,
        unit: event.unit,
        // An unknown moment defaults to now; the user can change it.
        start: event.occurredStart ?? DateTime.now(),
        end: event.occurredEnd,
        originalValue: event.value,
        originalState: event.knowledgeState,
        sourceSpan: event.sourceSpan,
      );

  final TextEditingController value;
  String? areaId;
  String? unit;
  DateTime? start;
  final String? sourceSpan;
  final Json? payload;

  final String? _originalAreaId;
  final DateTime? _originalStart;
  final DateTime? _end;
  final double? _originalValue;
  final String? _originalState;

  /// Sent again when a save is retried, so it is not saved twice.
  final String clientRecordId = _uuid();

  double? get _amount =>
      double.tryParse(value.text.trim().replaceAll(',', '.'));

  /// An empty amount is unknown; anything else has to be a quantity.
  bool get isValid {
    if (areaId == null) return false;
    if (value.text.trim().isEmpty) return true;
    final amount = _amount;
    return amount != null && amount >= 0 && amount.isFinite && unit != null;
  }

  NewRecord toRecord({
    required String source,
    String? provenance,
    String? sttEngine,
    bool isNew = true,
  }) {
    final amount = _amount;
    final untouched = amount == _originalValue;
    return NewRecord(
      areaId: areaId!,
      source: source,
      value: amount,
      unit: amount == null ? null : unit,
      knowledgeState: untouched && _originalState != null
          ? _originalState
          : (amount == null ? 'unknown' : 'confirmed'),
      occurredStart: start,
      occurredEnd: untouched && start == _originalStart ? _end : null,
      clientRecordId: isNew ? clientRecordId : null,
      provenance: provenance,
      sttEngine: sttEngine,
      sourceSpan: sourceSpan,
      // The details belong to the record type, which the area defines.
      payload: areaId == _originalAreaId ? payload : null,
    );
  }

  void dispose() => value.dispose();

  static String _plain(double number) => number == number.roundToDouble()
      ? number.round().toString()
      : number.toString();

  static String _uuid() {
    final random = Random.secure();
    final bytes = [for (var i = 0; i < 16; i++) random.nextInt(256)];
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = [
      for (final byte in bytes) byte.toRadixString(16).padLeft(2, '0'),
    ].join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
        '${hex.substring(20)}';
  }
}
