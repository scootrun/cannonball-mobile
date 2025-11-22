import 'package:authentication_repository/authentication_repository.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:scbr/screens/webview_screen.dart';
import 'package:scbr/blocs/authentication_bloc.dart';
import 'package:scbr/services/snackbar_service.dart';
import 'package:scbr/core/theme/app_colors.dart';
import 'package:scbr/core/theme/app_text_styles.dart';

class ScorecardsScreen extends StatefulWidget {
  const ScorecardsScreen({super.key});

  static Route route() {
    return MaterialPageRoute<void>(builder: (_) => const ScorecardsScreen());
  }

  @override
  State<StatefulWidget> createState() => _ScorecardsScreenState();
}

class _ScorecardsScreenState extends State<ScorecardsScreen> {
  Color getScorecardColor(String status) {
    return ScorecardColor().getScorecardColor(status);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.error,
        title: const Text(
          "Scorecard & Results",
          style: AppTextStyles.appBar,
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () async {
              final authBloc = context.read<AuthenticationBloc>();
              await HapticFeedback.heavyImpact();
              if (!mounted) return;
              authBloc.add(const AuthenticationRefreshRequested());
              if (!context.mounted) return;
              SnackBarService.showSuccess(context, 'Scorecard Updated');
            },
          ),
        ],
      ),
      body: BlocBuilder<AuthenticationBloc, AuthenticationState>(
        builder: (context, state) {
          if (state.user == null) {
            return const Center(child: CircularProgressIndicator());
          }

          return SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isTablet = constraints.maxWidth > 600;
                final contentWidth = isTablet ? 600.0 : constraints.maxWidth;
                final horizontalPadding = isTablet ? (constraints.maxWidth - contentWidth) / 2 : 8.0;

                return Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: horizontalPadding,
                    vertical: 2.0,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Scrollable list that fills available space
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2.0),
                          child: ListView.builder(
                            itemBuilder: (context, index) {
                              final scorecard = state.user!.scorecards[index];
                              return Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 0,
                                ),
                                child: ListTile(
                                  leading: _ScorecardIcon.getScorecardIcon(
                                    scorecard.status,
                                  ),
                                  visualDensity: VisualDensity.adaptivePlatformDensity,
                                  dense: true,
                                  contentPadding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                                  subtitle: Text(
                                    ScorecardStatusText.getStatusText(scorecard.status),
                                    style: TextStyle(
                                      color: getScorecardColor(scorecard.status),
                                      fontSize: 12,
                                      fontFamily: 'Effra',
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  title: Text(
                                    scorecard.location,
                                    style: TextStyle(
                                      color: getScorecardColor(scorecard.status),
                                      fontSize: 18,
                                      fontFamily: 'Effra',
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              );
                            },
                            itemCount: state.user!.scorecards.length,
                          ),
                        ),
                      ),

                      // Bottom action buttons
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ElevatedButton(
                            onPressed: () => Navigator.push(
                              context,
                              WebviewScreen.route(
                                state.user!.accessToken,
                                'Scorecard Details',
                                'scorecard',
                              ),
                            ),
                            style: _getSecondaryButtonStyle(),
                            child: const Text(
                              'Scorecard Details',
                              style: AppTextStyles.buttonSecondarySmall,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ElevatedButton(
                            onPressed: () => Navigator.push(
                              context,
                              WebviewScreen.route(
                                state.user!.accessToken,
                                'Results & Standings',
                                'results',
                              ),
                            ),
                            style: _getSecondaryButtonStyle(),
                            child: const Text(
                              'Results & Standings',
                              style: AppTextStyles.buttonSecondarySmall,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class RefreshScorecardButton extends StatefulWidget {
  const RefreshScorecardButton({
    super.key,
  });

  @override
  State<RefreshScorecardButton> createState() => _RefreshScorecardButtonState();
}

class _RefreshScorecardButtonState extends State<RefreshScorecardButton> {
  bool loading = false;

  Future<void> _handleRefresh() async {
    if (!mounted) return;

    final rep = context.read<AuthenticationRepository>();

    setState(() => loading = true);
    await HapticFeedback.heavyImpact();

    try {
      final success = await rep.refreshScorecard();

      // Early return if widget is disposed
      if (!mounted) return;

      await HapticFeedback.lightImpact();
      rep.add(AuthenticationStatus.refreshed);

      // Check mounted again before using context
      if (!mounted) return;

      if (success) {
        SnackBarService.showSuccess(context, 'Scorecards Updated');
      } else {
        SnackBarService.showError(context, 'Something went wrong, please try again later...');
      }
    } catch (e) {
      if (!mounted) return;
      SnackBarService.showError(context, 'Error: ${e.toString()}');
    } finally {
      // Final mounted check for setState
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return loading
        ? const Center(
            child: CircularProgressIndicator(
              color: Colors.white,
            ),
          )
        : ElevatedButton(
            onPressed: _handleRefresh,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.darkGrey,
              minimumSize: const Size.fromHeight(40),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Refresh / Reload Scorecard',
              style: AppTextStyles.buttonSecondarySmall,
            ),
          );
  }
}

class _ScorecardIcon {
  static const Map<String, Icon> _iconMap = {
    'accepted': Icon(
      CupertinoIcons.checkmark_square_fill,
      size: 35,
      color: AppColors.green,
    ),
    'disqualified': Icon(
      CupertinoIcons.xmark_square_fill,
      size: 35,
      color: AppColors.red,
    ),
    'under_review': Icon(
      CupertinoIcons.question_square,
      size: 35,
      color: AppColors.teal,
    ),
    'opened': Icon(
      CupertinoIcons.square,
      size: 35,
      color: Colors.white,
    ),
    'locked': Icon(
      CupertinoIcons.lock_shield,
      size: 35,
      color: AppColors.lightDarkGrey,
    ),
    'withdraw': Icon(
      CupertinoIcons.square_split_1x2_fill,
      size: 35,
      color: AppColors.red,
    ),
    'zero_points': Icon(
      CupertinoIcons.dot_square_fill,
      size: 35,
      color: AppColors.yellow,
    ),
    'minimum_points': Icon(
      CupertinoIcons.lessthan_square_fill,
      size: 35,
      color: AppColors.yellow,
    ),
    'did_not_finish': Icon(
      CupertinoIcons.exclamationmark_square_fill,
      size: 35,
      color: AppColors.red,
    ),
  };

  static const Icon _defaultIcon = Icon(
    CupertinoIcons.chevron_down_square_fill,
    size: 35,
    color: AppColors.lightDarkGrey,
  );

  static Icon getScorecardIcon(String status) {
    return _iconMap[status] ?? _defaultIcon;
  }
}

ButtonStyle _getSecondaryButtonStyle() {
  return FilledButton.styleFrom(
    backgroundColor: AppColors.white,
    minimumSize: const Size.fromHeight(40),
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: AppColors.primaryButtonText, width: 2),
      borderRadius: BorderRadius.circular(10),
    ),
  );
}

class ScorecardColor {
  static const Map<String, Color> _colorMap = {
    'accepted': AppColors.green,
    'disqualified': AppColors.red,
    'under_review': AppColors.success,
    'opened': Colors.black,
    'locked': AppColors.lightDarkGrey,
    'withdraw': AppColors.red,
    'zero_points': AppColors.red,
    'minimum_points': AppColors.red,
    'did_not_finish': AppColors.red,
    'sc_accepted': AppColors.green,
    'sc_under_review': AppColors.teal,
    'sc_rejected': AppColors.red,
    'sc_locked': AppColors.lightDarkGrey,
  };

  static const Color _defaultColor = Colors.blueAccent;

  Color getScorecardColor(String status) {
    return _colorMap[status] ?? _defaultColor;
  }
}

class ScorecardStatusText {
  static const Map<String, String> _textMap = {
    'accepted': 'Accepted',
    'disqualified': 'Disqualified',
    'under_review': 'Under Review',
    'rejected': 'Rejected - See Scorekeeper',
    'opened': 'Open',
    'locked': 'Locked',
    'withdraw': 'Withdrawn',
    'zero_points': 'Zero Points',
    'minimum_points': 'Minimum Points',
    'did_not_finish': 'Did Not Finish',
    'sc_accepted': 'Scorecard Accepted',
    'sc_under_review': 'Scorecard Under Review',
    'sc_rejected': 'Scorecard Rejected',
    'sc_locked': 'Scorecard Locked',
  };

  static const String _defaultText = 'Unknown Status';

  static String getStatusText(String status) {
    return _textMap[status] ?? _defaultText;
  }
}
