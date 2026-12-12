import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:kyouen_flutter/src/data/repository/stage_repository.dart';
import 'package:kyouen_flutter/src/data/repository/web_title_repository.dart';
import 'package:kyouen_flutter/src/features/create_stage/create_stage_page.dart';
import 'package:kyouen_flutter/src/features/stage/stage_page.dart';
import 'package:kyouen_flutter/src/features/stage/stage_service.dart';
import 'package:kyouen_flutter/src/features/title/total_stage_count_provider.dart';
import 'package:kyouen_flutter/src/features/title/views/account_button.dart';
import 'package:kyouen_flutter/src/features/title/views/my_app_bar.dart';
import 'package:kyouen_flutter/src/features/title/views/my_drawer.dart';
import 'package:kyouen_flutter/src/localization/app_localizations.dart';
import 'package:kyouen_flutter/src/widgets/common/background_widget.dart';
import 'package:kyouen_flutter/src/widgets/common/stage_select_dialog.dart';
import 'package:kyouen_flutter/src/widgets/theme/app_theme.dart';

class WebTitlePage extends ConsumerWidget {
  const WebTitlePage({super.key});

  // route name is the same as TitlePage

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BackgroundWidget(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        drawer: const MyDrawer(),
        appBar: const MyAppBar(),
        body: SingleChildScrollView(
          child: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 800),
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                children: [
                  const SizedBox(height: 48),

                  // Main Title
                  Text(
                    AppLocalizations.of(context)!.kyouenTitle,
                    style: const TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 6,
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Subtitle
                  Text(
                    AppLocalizations.of(context)!.kyouenDescription,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16, color: Colors.white54),
                  ),

                  const SizedBox(height: 32),

                  // Stage Count Display
                  Center(child: _WebStageCountDisplay()),

                  const SizedBox(height: 40),

                  // Navigation Links
                  _buildNavigationSection(context, ref),

                  const SizedBox(height: 48),

                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 20,
                    runSpacing: 20,
                    children: [
                      // Latest Registrations Section
                      _buildLatestRegistrationsSection(context),

                      // Activity Section
                      _buildActivitySection(context),
                    ],
                  ),

                  const SizedBox(height: 48),

                  // Footer
                  _buildFooter(),

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavigationSection(BuildContext context, WidgetRef ref) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton(
            onPressed: () {
              Navigator.restorablePushNamed(context, StagePage.routeName);
            },
            child: Text(AppLocalizations.of(context)!.start),
          ),

          const SizedBox(height: 12),

          FilledButton(
            onPressed: () async {
              final stageNo = await showStageSelectDialog(context);
              if (stageNo == null) {
                return;
              }
              await ref
                  .read(currentStageNoProvider.notifier)
                  .setStageNo(stageNo);
              if (context.mounted) {
                await Navigator.pushNamed(context, StagePage.routeName);
              }
            },
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.12),
              foregroundColor: Colors.white,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(12)),
              ),
            ),
            child: Text(AppLocalizations.of(context)!.selectStage),
          ),

          const SizedBox(height: 12),

          FilledButton(
            onPressed: () {
              Navigator.restorablePushNamed(
                context,
                CreateStagePage.routeName,
              );
            },
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.12),
              foregroundColor: Colors.white,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(12)),
              ),
            ),
            child: Text(
              AppLocalizations.of(context)!.createStage,
              semanticsIdentifier: 'open-stage-editor',
            ),
          ),

          const SizedBox(height: 12),

          // Account Button (changes based on auth state)
          AccountButton(
            height: 52,
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.12),
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(52),
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(12)),
              ),
              textStyle: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLatestRegistrationsSection(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 280),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppLocalizations.of(context)!.latestRegistrations,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 16),
          _RecentStagesDisplay(),
        ],
      ),
    );
  }

  Widget _buildActivitySection(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 280),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppLocalizations.of(context)!.activity,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 16),
          _ActivitiesDisplay(),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return const Center(
      child: Text(
        'Copyright 2013-2024 noboru All Rights Reserved.',
        style: TextStyle(fontSize: 12, color: Colors.white38),
      ),
    );
  }
}

String _formatDate(String registDate) {
  try {
    final utc = DateTime.parse(registDate);
    final local = utc.toLocal();
    return DateFormat('yyyy/MM/dd HH:mm').format(local);
  } on FormatException {
    return registDate;
  }
}

class _RecentStagesDisplay extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final recentStagesAsync = ref.watch(recentStagesProvider);

    return recentStagesAsync.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: AppTheme.accentColor),
      ),
      error: (error, trace) {
        return Text(
          l10n.errorOccurred,
          style: const TextStyle(fontSize: 14, color: Color(0xFFE53935)),
        );
      },
      data: (stages) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: stages
            .take(5)
            .map(
              (stage) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    TextButton(
                      onPressed: () async {
                        await ref
                            .read(currentStageNoProvider.notifier)
                            .setStageNo(stage.stageNo);
                        if (context.mounted) {
                          await Navigator.pushNamed(
                            context,
                            StagePage.routeName,
                          );
                        }
                      },
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        '${stage.stageNo}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.accentColor,
                          decoration: TextDecoration.underline,
                          decorationColor: AppTheme.accentColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${stage.creator} - ${_formatDate(stage.registDate)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white54,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _ActivitiesDisplay extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final activitiesAsync = ref.watch(activitiesProvider);

    return activitiesAsync.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: AppTheme.accentColor),
      ),
      error: (error, _) {
        return Text(
          l10n.errorOccurred,
          style: const TextStyle(fontSize: 14, color: Color(0xFFE53935)),
        );
      },
      data: (activities) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: activities
            .take(5)
            .map(
              (activity) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.network(
                        activity.image,
                        width: 32,
                        height: 32,
                        errorBuilder: (context, error, stackTrace) => Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(
                              alpha: 0.15,
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(
                            Icons.person,
                            size: 16,
                            color: Colors.white54,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            activity.screenName,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            l10n.stagesClearedCount(
                              activity.clearedStages.length,
                            ),
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.white54,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _WebStageCountDisplay extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final clearedAsync = ref.watch(clearedStageCountProvider);
    final totalAsync = ref.watch(totalStageCountProvider);

    final totalCount = totalAsync.asData?.value ?? 0;

    return clearedAsync.when(
      loading: () => Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Text(
          l10n.loadingStageInfo,
          style: const TextStyle(fontSize: 14, color: Colors.white54),
        ),
      ),
      error: (_, _) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFFE53935).withValues(alpha: 0.4),
          ),
        ),
        child: Text(
          l10n.stageInfoError,
          style: const TextStyle(fontSize: 14, color: Color(0xFFE53935)),
        ),
      ),
      data: (clearedCount) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: AppTheme.accentColor.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppTheme.accentColor.withValues(alpha: 0.4),
          ),
        ),
        child: Text(
          l10n.clearedStagesCount(clearedCount, totalCount),
          style: const TextStyle(
            fontSize: 14,
            color: AppTheme.accentColor,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
