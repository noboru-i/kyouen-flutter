import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kyouen_flutter/src/features/create_stage/create_stage_service.dart';
import 'package:kyouen_flutter/src/features/create_stage/widgets/create_stage_board.dart';
import 'package:kyouen_flutter/src/localization/app_localizations.dart';
import 'package:kyouen_flutter/src/widgets/common/background_widget.dart';
import 'package:kyouen_flutter/src/widgets/theme/app_theme.dart';

class CreateStagePage extends ConsumerStatefulWidget {
  const CreateStagePage({super.key});

  static const routeName = '/create-stage';

  @override
  ConsumerState<CreateStagePage> createState() => _CreateStagePageState();
}

class _CreateStagePageState extends ConsumerState<CreateStagePage> {
  final _creatorController = TextEditingController();
  bool _controllerInitialized = false;

  @override
  void dispose() {
    _creatorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stateAsync = ref.watch(createStageProvider);

    return BackgroundWidget(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(AppLocalizations.of(context)!.createStage),
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
        ),
        body: stateAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: Text(
              AppLocalizations.of(context)!.errorWithMessage(e.toString()),
            ),
          ),
          data: (state) {
            if (!_controllerInitialized) {
              _creatorController.text = state.creator;
              _controllerInitialized = true;
            }

            return Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 500),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, animation) {
                      return SizeTransition(
                        sizeFactor: animation,
                        alignment: AlignmentDirectional.topStart,
                        child: FadeTransition(opacity: animation, child: child),
                      );
                    },
                    child: state.kyouen != null
                        ? Padding(
                            key: const ValueKey('kyouen-form'),
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _KyouenForm(
                              controller: _creatorController,
                              isSubmitting: state.isSubmitting,
                              hasSubmitted: state.hasSubmitted,
                              onCreatorChanged: (name) => ref
                                  .read(createStageProvider.notifier)
                                  .setCreator(name),
                              onSubmit: () => _submit(context),
                            ),
                          )
                        : const SizedBox.shrink(
                            key: ValueKey('kyouen-form-empty'),
                          ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _CreateStageToolbar(
                          selectedSize: state.size,
                          hasStones: state.placedIndexes.isNotEmpty,
                          canUndo: state.placedIndexes.isNotEmpty,
                          onUndo: () =>
                              ref.read(createStageProvider.notifier).undo(),
                          onReset: () =>
                              ref.read(createStageProvider.notifier).reset(),
                        ),
                        const SizedBox(height: 12),
                        Expanded(
                          child: CreateStageBoard(
                            stage: state.stage,
                            size: state.size,
                            kyouen: state.kyouen,
                            onTap: state.kyouen == null
                                ? (index) => ref
                                      .read(createStageProvider.notifier)
                                      .tapCell(index)
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _submit(BuildContext context) async {
    try {
      await ref.read(createStageProvider.notifier).submit();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.submitSuccess)),
        );
      }
    } on Exception catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.submitFailed(e.toString()),
            ),
          ),
        );
      }
    }
  }
}

class _CreateStageToolbar extends StatelessWidget {
  const _CreateStageToolbar({
    required this.selectedSize,
    required this.hasStones,
    required this.canUndo,
    required this.onUndo,
    required this.onReset,
  });

  final int selectedSize;
  final bool hasStones;
  final bool canUndo;
  final VoidCallback onUndo;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final sizeSelector = _SizeSelector(
      selectedSize: selectedSize,
      hasStones: hasStones,
    );
    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        OutlinedButton(
          onPressed: canUndo ? onUndo : null,
          style: _buttonStyle(),
          child: Text(
            AppLocalizations.of(context)!.undo,
            semanticsIdentifier: 'stage-editor-undo',
          ),
        ),
        const SizedBox(width: 8),
        OutlinedButton(
          onPressed: onReset,
          style: _buttonStyle(),
          child: Text(AppLocalizations.of(context)!.reset),
        ),
      ],
    );

    return SizedBox(
      height: 40,
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: sizeSelector,
            ),
          ),
          actions,
        ],
      ),
    );
  }

  ButtonStyle _buttonStyle() {
    return OutlinedButton.styleFrom(
      foregroundColor: Colors.white,
      disabledForegroundColor: Colors.white38,
      side: const BorderSide(color: Colors.white38),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}

class _SizeSelector extends ConsumerWidget {
  const _SizeSelector({required this.selectedSize, required this.hasStones});

  final int selectedSize;
  final bool hasStones;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SegmentedButton<int>(
      selected: {selectedSize},
      segments: const [
        ButtonSegment(value: 6, label: Text('6×6')),
        ButtonSegment(value: 9, label: Text('9×9')),
      ],
      onSelectionChanged: hasStones
          ? null
          : (selection) {
              ref.read(createStageProvider.notifier).setSize(selection.first);
            },
      style: ButtonStyle(
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Colors.white;
          }
          return Colors.white54;
        }),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}

class _KyouenForm extends StatelessWidget {
  const _KyouenForm({
    required this.controller,
    required this.isSubmitting,
    required this.hasSubmitted,
    required this.onCreatorChanged,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final bool isSubmitting;
  final bool hasSubmitted;
  final void Function(String) onCreatorChanged;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            AppLocalizations.of(context)!.kyouenFormed,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppTheme.accentColor,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: controller,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: AppLocalizations.of(context)!.nameLabel,
              labelStyle: const TextStyle(color: Colors.white54),
              enabledBorder: OutlineInputBorder(
                borderSide: const BorderSide(color: Colors.white38),
                borderRadius: BorderRadius.circular(8),
              ),
              focusedBorder: OutlineInputBorder(
                borderSide: const BorderSide(color: AppTheme.accentColor),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onChanged: onCreatorChanged,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: (isSubmitting || hasSubmitted) ? null : onSubmit,
            child: isSubmitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    hasSubmitted
                        ? AppLocalizations.of(context)!.submitted
                        : AppLocalizations.of(context)!.submit,
                  ),
          ),
        ],
      ),
    );
  }
}
