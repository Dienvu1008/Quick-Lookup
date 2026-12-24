import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/platform/desktop.dart';
import '../../core/providers.dart';
import '../../core/sdk/lookup_gateway.dart';
import '../../core/sdk/outcome.dart';
import '../../core/sdk/views.dart';

enum PopupPhase {
  /// No popup on screen.
  idle,
  loading,

  /// Candidates found; [PopupState.entry] follows.
  ready,

  /// Nothing was selected and the clipboard held no text.
  nothingSelected,
  noEntry,

  /// The dictionary is not open (still preparing, or none installed).
  unavailable,
}

final class PopupState {
  const PopupState({
    this.phase = PopupPhase.idle,
    this.request,
    this.lookup,
    this.selected = 0,
    this.entry,
  });

  final PopupPhase phase;
  final PopupRequest? request;
  final LookupView? lookup;
  final int selected;

  /// The selected candidate's entry (definitions and translations).
  final EntryView? entry;

  CandidateView? get candidate {
    final c = lookup?.candidates;
    return c == null || c.isEmpty ? null : c[selected.clamp(0, c.length - 1)];
  }

  PopupState copyWith({
    PopupPhase? phase,
    LookupView? lookup,
    int? selected,
    EntryView? entry,
    bool clearEntry = false,
  }) => PopupState(
    phase: phase ?? this.phase,
    request: request,
    lookup: lookup ?? this.lookup,
    selected: selected ?? this.selected,
    entry: clearEntry ? null : entry ?? this.entry,
  );
}

/// Turns a hotkey lookup into popup content: the best candidates of the
/// selected text in any installed language (`lookupText`), then the entry
/// of the chosen one.
class PopupController extends Notifier<PopupState> {
  @override
  PopupState build() => const PopupState();

  int _seq = 0;

  /// Timing of the last lookup, for the runner's timing log.
  String timing = '';

  /// Started when a request arrives.
  final shown = Stopwatch();
  int _backgroundMs = 0;

  Future<LookupGateway?> _gateway() async {
    try {
      return switch (await ref.read(gatewayProvider.future)) {
        Ready(:final value) => value,
        _ => null,
      };
    } on Object {
      return null;
    }
  }

  /// [record] false keeps the lookup out of the history (soak test).
  Future<void> show(PopupRequest r, {bool record = true}) async {
    final seq = _seq = r.seq;
    shown
      ..reset()
      ..start();
    state = PopupState(phase: PopupPhase.loading, request: r);
    if (r.text.trim().isEmpty) {
      state = PopupState(phase: PopupPhase.nothingSelected, request: r);
      return;
    }
    final watch = Stopwatch()..start();
    final g = await _gateway();
    final gatewayMs = watch.elapsedMilliseconds;
    if (seq != _seq) return;
    if (g == null) {
      state = PopupState(phase: PopupPhase.unavailable, request: r);
      return;
    }
    final found = await g.lookupText(r.text);
    final delivery = r.sentAtMicros == 0
        ? -1
        : (DateTime.now().microsecondsSinceEpoch - r.sentAtMicros) ~/ 1000 -
              watch.elapsedMilliseconds;
    timing =
        'delivery $delivery ms, gateway $gatewayMs ms, '
        'lookupText ${watch.elapsedMilliseconds - gatewayMs} ms, '
        'previous background $_backgroundMs ms';
    if (seq != _seq) return;
    switch (found) {
      case Ready(:final value):
        state = PopupState(phase: PopupPhase.ready, request: r, lookup: value);
        // Paint the headword first. The SDK's SQLite reads run on this
        // isolate, so loading the entry now would hold back that frame
        // (about 200 ms for "run", 112 senses).
        await SchedulerBinding.instance.endOfFrame;
        if (seq != _seq) return;
        final bg = Stopwatch()..start();
        await _loadEntry(g, seq);
        final c = value.candidates.first;
        if (record) {
          await g.userData.recordLookup(
            lexemeId: c.lexemeId,
            query: value.query,
            language: value.language,
            sentence: r.text,
            kind: 'selection',
          );
        }
        _backgroundMs = bg.elapsedMilliseconds;
      case _:
        state = PopupState(phase: PopupPhase.noEntry, request: r);
    }
  }

  Future<void> select(int index) async {
    if (state.lookup == null) return;
    state = state.copyWith(selected: index, clearEntry: true);
    final g = await _gateway();
    if (g != null) await _loadEntry(g, _seq);
  }

  Future<void> _loadEntry(LookupGateway g, int seq) async {
    final c = state.candidate;
    if (c == null) return;
    // Definitions and translations only; examples belong to the full entry.
    final e = await g.entry(c.lexemeId, detailed: 0);
    if (seq != _seq || state.candidate?.lexemeId != c.lexemeId) return;
    if (e case Ready(:final value)) state = state.copyWith(entry: value);
  }

  void clear() {
    _seq++;
    state = const PopupState();
  }
}

final popupProvider = NotifierProvider<PopupController, PopupState>(
  PopupController.new,
);
