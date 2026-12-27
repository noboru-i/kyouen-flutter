import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kyouen/kyouen.dart';
import 'package:kyouen_flutter/src/data/analytics/analytics_service.dart';
import 'package:kyouen_flutter/src/data/api/api_client.dart';
import 'package:kyouen_flutter/src/data/api/entity/stage_response.dart';
import 'package:kyouen_flutter/src/data/local/database.dart';
import 'package:kyouen_flutter/src/data/local/entity/tume_kyouen.dart';
import 'package:kyouen_flutter/src/data/local/last_stage_service.dart';
import 'package:kyouen_flutter/src/data/repository/stage_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'stage_service.g.dart';

/// ディープリンク/URLパラメーターから読み取った初期ステージ番号。
/// アプリ起動時に ProviderScope.overrides で上書きされる。
final initialDeepLinkStageNoProvider = Provider<int?>((ref) => null);

class StageNotFoundException implements Exception {
  const StageNotFoundException(this.stageNo);
  final int stageNo;

  @override
  String toString() => 'StageNotFoundException(stageNo: $stageNo)';
}

enum StoneState {
  none('0'), // 空
  black('1'), // 配置可能
  white('2')
  ; // 石配置済み

  const StoneState(this.value);

  final String value;

  static StoneState fromString(String value) {
    switch (value) {
      case '0':
        return StoneState.none;
      case '1':
        return StoneState.black;
      case '2':
        return StoneState.white;
      default:
        throw ArgumentError('Invalid stone state: $value');
    }
  }
}

@riverpod
Future<StageResponse> fetchStage(Ref ref, {required int stageNo}) async {
  // Capture dependencies synchronously before any async gap.
  final apiClient = ref.watch(apiClientProvider);
  final dao = await ref.watch(tumeKyouenDaoProvider.future);

  final localStage = await dao.findStage(stageNo);
  if (localStage != null) {
    // 過去のバグにより、6x6 ステージが 81 文字（9x9 サイズ）で保存された不正データが
    // 一部端末の SQLite キャッシュに残っている。DB 上のデータはマイグレーション済みだが、
    // マイグレーション前にキャッシュ済みの端末向けにここで切り詰める。
    // 不正データは末尾が '0'（空マス）で埋まっていることを前提とする。
    final expectedLength = localStage.size * localStage.size;
    final stage = localStage.stage.length > expectedLength
        ? localStage.stage.substring(0, expectedLength)
        : localStage.stage;
    return StageResponse(
      stageNo: localStage.stageNo,
      size: localStage.size,
      stage: stage,
      creator: localStage.creator,
      registDate: '', // This field isn't stored in SQLite
    );
  }

  // Fetch the containing page from API and cache all stages in the page.
  final page = ((stageNo - 1) / 10).floor() + 1;
  final response = await apiClient.getStages(
    startStageNo: ((page - 1) * 10) + 1,
  );
  final apiStages = response.body ?? [];

  StageResponse? apiStage;
  for (final s in apiStages) {
    if (s.stageNo == stageNo) {
      apiStage = s;
      break;
    }
  }
  if (apiStage == null) {
    throw StageNotFoundException(stageNo);
  }

  final tumeKyouens = apiStages
      .map(
        (s) => TumeKyouen(
          stageNo: s.stageNo,
          size: s.size,
          stage: s.stage,
          creator: s.creator,
          clearFlag: TumeKyouen.notCleared,
          clearDate: 0,
        ),
      )
      .toList();
  await dao.insertOrUpdateStages(tumeKyouens);

  // Reflect server-side clear status for stages the user has already cleared.
  final clearDateByStageNo = <int, int>{};
  for (final s in apiStages) {
    if (s.clearDate != null) {
      clearDateByStageNo[s.stageNo] = DateTime.parse(
        s.clearDate!,
      ).millisecondsSinceEpoch;
    }
  }
  if (clearDateByStageNo.isNotEmpty) {
    await dao.updateClearStatuses(clearDateByStageNo);
    if (ref.mounted) {
      ref
        ..invalidate(clearedStageNumbersProvider)
        ..invalidate(clearedStageCountProvider);
    }
  }

  return apiStage;
}

@riverpod
LastStageService lastStageService(Ref ref) {
  return LastStageService();
}

@riverpod
class CurrentStageNo extends _$CurrentStageNo {
  @override
  Future<int> build() async {
    final deepLinkStageNo = ref.read(initialDeepLinkStageNoProvider);
    if (deepLinkStageNo != null) {
      return deepLinkStageNo;
    }
    final lastStageService = ref.read(lastStageServiceProvider);
    final lastStageNo = await lastStageService.getLastStageNo();
    return lastStageNo ?? 1;
  }

  Future<void> _saveCurrentStageNo(int stageNo) async {
    final lastStageService = ref.read(lastStageServiceProvider);
    await lastStageService.saveLastStageNo(stageNo);
  }

  Future<bool> next() async {
    final currentState = state;
    if (currentState is! AsyncData<int>) {
      return false;
    }
    final newValue = currentState.value + 1;

    final repository = await ref.read(stageRepositoryProvider.future);
    if (!await repository.stageExists(newValue)) {
      return false;
    }

    // stageExists may have fetched a new page from the API and updated clear
    // statuses in SQLite. Invalidate so the UI reflects the latest DB state.
    ref
      ..invalidate(clearedStageNumbersProvider)
      ..invalidate(clearedStageCountProvider);

    state = AsyncData(newValue);
    await _saveCurrentStageNo(newValue);
    return true;
  }

  Future<bool> prev() async {
    final currentState = state;
    if (currentState is! AsyncData<int> || currentState.value <= 1) {
      return false;
    }
    final newValue = currentState.value - 1;

    final repository = await ref.read(stageRepositoryProvider.future);
    if (!await repository.stageExists(newValue)) {
      return false;
    }

    ref
      ..invalidate(clearedStageNumbersProvider)
      ..invalidate(clearedStageCountProvider);

    state = AsyncData(newValue);
    await _saveCurrentStageNo(newValue);
    return true;
  }

  Future<bool> nextUncleared() async {
    final currentState = state;
    if (currentState is! AsyncData<int>) {
      return false;
    }
    final currentStageNo = currentState.value;

    final repository = await ref.read(stageRepositoryProvider.future);
    final clearedStages = await ref.read(clearedStageNumbersProvider.future);
    final maxLoadedStageNo = await repository.getMaxStageNo();

    final found = [
      for (var n = currentStageNo + 1; n <= maxLoadedStageNo; n++)
        if (!clearedStages.contains(n)) n,
    ];
    final targetStageNo = found.isNotEmpty ? found.first : maxLoadedStageNo + 1;

    if (!await repository.stageExists(targetStageNo)) {
      return false;
    }

    ref
      ..invalidate(clearedStageNumbersProvider)
      ..invalidate(clearedStageCountProvider);

    state = AsyncData(targetStageNo);
    await _saveCurrentStageNo(targetStageNo);
    return true;
  }

  Future<bool> prevUncleared() async {
    final currentState = state;
    if (currentState is! AsyncData<int> || currentState.value <= 1) {
      return false;
    }
    final currentStageNo = currentState.value;

    final clearedStages = await ref.read(clearedStageNumbersProvider.future);

    var targetStageNo = currentStageNo - 1;
    for (var n = currentStageNo - 1; n >= 1; n--) {
      if (!clearedStages.contains(n)) {
        targetStageNo = n;
        break;
      }
    }

    final repository = await ref.read(stageRepositoryProvider.future);
    if (!await repository.stageExists(targetStageNo)) {
      return false;
    }

    ref
      ..invalidate(clearedStageNumbersProvider)
      ..invalidate(clearedStageCountProvider);

    state = AsyncData(targetStageNo);
    await _saveCurrentStageNo(targetStageNo);
    return true;
  }

  Future<void> setStageNo(int stageNo) async {
    if (stageNo > 0) {
      state = AsyncData(stageNo);
      await _saveCurrentStageNo(stageNo);
    }
  }
}

@riverpod
class CurrentStage extends _$CurrentStage {
  late DateTime _stageStartAt;
  int _tapCount = 0;
  bool _usedHint = false;

  @override
  Future<StageResponse> build() async {
    _stageStartAt = DateTime.now();
    _tapCount = 0;
    _usedHint = false;

    ref.listen<AsyncValue<int>>(currentStageNoProvider, (previous, next) {
      if (next.hasValue) {
        unawaited(
          ref
              .read(analyticsServiceProvider)
              .logStageStart(stageNo: next.value!, source: 'unknown'),
        );
      }
    });

    final currentStageNoAsync = ref.watch(currentStageNoProvider);
    final currentStageNo = currentStageNoAsync.when(
      data: (stageNo) => stageNo,
      loading: () => 1,
      error: (_, _) => 1,
    );

    return await ref.watch(fetchStageProvider(stageNo: currentStageNo).future);
  }

  void toggleSelect(int index) {
    final currentStage = state.asData!.value;
    final stage = currentStage.stage;
    final stageAsList = stage.split('');
    final currentState = StoneState.fromString(stageAsList[index]);
    if (currentState == StoneState.none) {
      return;
    }
    _tapCount++;
    final newState = currentState == StoneState.black
        ? StoneState.white
        : StoneState.black;
    stageAsList[index] = newState.value;
    state = AsyncData(currentStage.copyWith(stage: stageAsList.join()));
  }

  void markHintUsed() => _usedHint = true;

  void reset() {
    final currentStageNo = ref.read(currentStageNoProvider).asData?.value;
    if (currentStageNo != null) {
      unawaited(
        ref
            .read(analyticsServiceProvider)
            .logStageReset(stageNo: currentStageNo),
      );
    }
    final currentStage = state.asData!.value;
    final stage = currentStage.stage;
    final stageAsList = stage.split('');
    for (var i = 0; i < stageAsList.length; i++) {
      final currentState = StoneState.fromString(stageAsList[i]);
      if (currentState == StoneState.white) {
        stageAsList[i] = StoneState.black.value;
      }
    }
    state = AsyncData(currentStage.copyWith(stage: stageAsList.join()));
  }

  bool isKyouen() {
    final kyouenStage = Kyouen(stonesFromString(state.asData!.value.stage));

    return kyouenStage.hasKyouen() != null;
  }

  KyouenData? getKyouenData() {
    final kyouenStage = Kyouen(stonesFromString(state.asData!.value.stage));
    return kyouenStage.hasKyouen();
  }

  int? pickRandomUnselectedSolutionIndex() {
    final stage = state.asData!.value.stage;
    final size = sqrt(stage.length).toInt();

    final candidates = <(KyouenPoint, int)>[];
    for (var x = 0; x < size; x++) {
      for (var y = 0; y < size; y++) {
        final index = x + y * size;
        if (StoneState.fromString(stage[index]) != StoneState.none) {
          candidates.add((KyouenPoint(x.toDouble(), y.toDouble()), index));
        }
      }
    }

    final kyouenData = Kyouen(candidates.map((e) => e.$1).toList()).hasKyouen();
    if (kyouenData == null) {
      return null;
    }

    final solutionPoints = kyouenData.points;
    final unselected = candidates.where((entry) {
      final (point, idx) = entry;
      final inSolution = solutionPoints.any(
        (sp) => sp.x == point.x && sp.y == point.y,
      );
      final isBlack = StoneState.fromString(stage[idx]) == StoneState.black;
      return inSolution && isBlack;
    }).toList();

    if (unselected.isEmpty) {
      return null;
    }
    final random = Random();
    return unselected[random.nextInt(unselected.length)].$2;
  }

  Future<void> markCurrentStageCleared() async {
    final currentStageNoAsync = ref.read(currentStageNoProvider);
    final currentStageNo = currentStageNoAsync.when(
      data: (stageNo) => stageNo,
      loading: () => 1,
      error: (_, _) => 1,
    );

    final currentStageData = state.asData!.value;
    final durationMs = DateTime.now().difference(_stageStartAt).inMilliseconds;

    final stageRepository = await ref.read(stageRepositoryProvider.future);
    await stageRepository.clearStage(currentStageNo, currentStageData.stage);

    unawaited(
      ref
          .read(analyticsServiceProvider)
          .logStageClear(
            stageNo: currentStageNo,
            boardSize: currentStageData.size,
            durationMs: durationMs,
            usedHint: _usedHint,
            tapsCount: _tapCount,
          ),
    );

    final clearedCount = await stageRepository.getClearedCount();
    unawaited(
      ref
          .read(analyticsServiceProvider)
          .setUserContext(clearedCount: clearedCount),
    );

    ref
      ..invalidate(clearedStageNumbersProvider)
      ..invalidate(clearedStageCountProvider);
  }
}

List<KyouenPoint> stonesFromString(String stage) {
  final size = sqrt(stage.length).toInt();
  final stoneArray = <KyouenPoint>[];
  for (var x = 0; x < size; x++) {
    for (var y = 0; y < size; y++) {
      final index = x + y * size;
      final char = stage.substring(index, index + 1);
      final stoneState = StoneState.fromString(char);
      if (stoneState == StoneState.white) {
        stoneArray.add(KyouenPoint(x.toDouble(), y.toDouble()));
      }
    }
  }
  return stoneArray;
}
