import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../domain/device_info_repository.dart';
import '../../domain/models/native_call_result.dart';

class InspectorState {
  const InspectorState({this.results = const {}, this.running = const {}, this.history = const []});

  /// Latest result per operation id.
  final Map<String, NativeCallResult<Object?>> results;
  final Set<String> running;

  /// Most recent calls first.
  final List<NativeCallResult<Object?>> history;

  InspectorState copyWith({
    Map<String, NativeCallResult<Object?>>? results,
    Set<String>? running,
    List<NativeCallResult<Object?>>? history,
  }) =>
      InspectorState(
        results: results ?? this.results,
        running: running ?? this.running,
        history: history ?? this.history,
      );
}

class InspectorController extends Notifier<InspectorState> {
  static const historyLimit = 50;

  @override
  InspectorState build() => const InspectorState();

  List<NativeOperation> get operations => ref.read(deviceInfoRepositoryProvider).operations;

  Future<void> run(NativeOperation operation) async {
    state = state.copyWith(running: {...state.running, operation.id});
    final pending = operation.run();
    // Synchronous operations complete here, before any await.
    final result = pending is Future<NativeCallResult<Object?>> ? await pending : pending;
    if (!ref.mounted) return;
    state = state.copyWith(
      results: {...state.results, operation.id: result},
      running: {...state.running}..remove(operation.id),
      history: [result, ...state.history].take(historyLimit).toList(),
    );
  }

  Future<void> runAll() async {
    for (final operation in operations) {
      await run(operation);
      if (!ref.mounted) return;
    }
  }

  void clear() => state = const InspectorState();
}

final inspectorProvider =
    NotifierProvider<InspectorController, InspectorState>(InspectorController.new);
