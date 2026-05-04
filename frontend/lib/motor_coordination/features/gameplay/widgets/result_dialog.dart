import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:frontend/motor_coordination/core/constants/app_colors.dart';
import 'package:frontend/motor_coordination/core/constants/app_text_styles.dart';
import 'package:frontend/motor_coordination/data/models/prediction_result.dart';
import 'package:frontend/motor_coordination/features/gameplay/widgets/game_buttons.dart';
import '../../../../dyslexia_app/services/app_translations.dart';

/// Shows the result summary for the current round.
class ResultDialog extends StatelessWidget {
  final List<PredictionResult> results;
  final bool allBlanksCorrect;
  final bool isLastWord;
  final VoidCallback onTryAgain;
  final VoidCallback onNext;

  const ResultDialog({
    super.key,
    required this.results,
    required this.allBlanksCorrect,
    required this.isLastWord,
    required this.onTryAgain,
    required this.onNext,
  });

  bool get _hasFlipped => results.any((result) => result.isFlipped);

  bool get _hasIncorrect => results.any((result) => result.isIncorrect);

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 40.h),
      child: Container(
        padding: EdgeInsets.all(24.r),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha((0.15 * 255).round()),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildTopIcon(),
            SizedBox(height: 16.h),
            _buildTitle(),
            SizedBox(height: 12.h),
            _buildRoundSummary(),
            SizedBox(height: 12.h),
            _buildStatusIcon(),
            SizedBox(height: 12.h),
            _buildShapeFeedback(),
            SizedBox(height: 16.h),
            _buildStarRating(),
            SizedBox(height: 24.h),
            _buildActionButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildTopIcon() {
    if (allBlanksCorrect) {
      return Column(
        children: [
          Text('🐼', style: TextStyle(fontSize: 48.sp)),
          Text('⭐', style: TextStyle(fontSize: 36.sp)),
        ],
      );
    }

    if (_hasIncorrect) {
      return Column(
        children: [
          Text('🐼', style: TextStyle(fontSize: 48.sp)),
          Text('💪', style: TextStyle(fontSize: 36.sp)),
        ],
      );
    }

    if (_hasFlipped) {
      return Column(
        children: [
          Text('🐼', style: TextStyle(fontSize: 48.sp)),
          Text('🔄', style: TextStyle(fontSize: 36.sp)),
        ],
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildTitle() {
    if (allBlanksCorrect) {
      return Text(
        AppTranslations.t('motor_well_done'),
        style: AppTextStyles.resultTitle,
      );
    }

    if (_hasIncorrect) {
      return Text(
        AppTranslations.t('motor_try_again_title'),
        style: AppTextStyles.resultTitle.copyWith(
          color: AppColors.errorRed,
        ),
      );
    }

    if (_hasFlipped) {
      return Text(
        AppTranslations.t('motor_almost'),
        style: AppTextStyles.resultTitle.copyWith(
          color: AppColors.warningOrange,
        ),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildRoundSummary() {
    return Column(
      children: [
        for (int index = 0; index < results.length; index++) ...[
          _ResultLine(
            label: results.length == 1 ? AppTranslations.t('motor_letter') : '${AppTranslations.t('motor_blank')} ${index + 1}',
            result: results[index],
          ),
          if (index < results.length - 1) SizedBox(height: 10.h),
        ],
      ],
    );
  }

  Widget _buildStatusIcon() {
    if (allBlanksCorrect) {
      return Icon(
        Icons.check_circle,
        color: AppColors.successGreen,
        size: 48.r,
      );
    }

    if (_hasIncorrect) {
      return Icon(
        Icons.cancel,
        color: AppColors.errorRed,
        size: 48.r,
      );
    }

    if (_hasFlipped) {
      return Icon(
        Icons.swap_horiz,
        color: AppColors.warningOrange,
        size: 48.r,
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildShapeFeedback() {
    if (allBlanksCorrect) {
      return Text(
        results.length == 1
            ? AppTranslations.t('motor_shape_good')
            : AppTranslations.t('motor_both_match'),
        style: AppTextStyles.resultBody,
        textAlign: TextAlign.center,
      );
    }

    if (_hasIncorrect) {
      return Text(
        AppTranslations.t('motor_some_no_match'),
        style: AppTextStyles.resultBody.copyWith(
          color: AppColors.errorRed,
        ),
        textAlign: TextAlign.center,
      );
    }

    if (_hasFlipped) {
      return Text(
        AppTranslations.t('motor_mirrored'),
        style: AppTextStyles.resultBody.copyWith(
          color: AppColors.warningOrange,
        ),
        textAlign: TextAlign.center,
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildStarRating() {
    final filledStars = allBlanksCorrect
        ? 5
        : _hasIncorrect
            ? 1
            : 3;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(5, (index) {
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: 2.w),
          child: Icon(
            Icons.star,
            color:
                index < filledStars ? AppColors.starYellow : AppColors.starGrey,
            size: 36.r,
          ),
        );
      }),
    );
  }

  Widget _buildActionButton() {
    if (allBlanksCorrect) {
      return GameButton(
        label: isLastWord ? AppTranslations.t('motor_finish') : AppTranslations.t('motor_next'),
        width: double.infinity,
        onPressed: onNext,
      );
    }

    return GameButton(
      label: AppTranslations.t('motor_try_again'),
      width: double.infinity,
      onPressed: onTryAgain,
    );
  }

  static Future<void> show({
    required BuildContext context,
    required List<PredictionResult> results,
    required bool allBlanksCorrect,
    required bool isLastWord,
    required VoidCallback onTryAgain,
    required VoidCallback onNext,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => ResultDialog(
        results: results,
        allBlanksCorrect: allBlanksCorrect,
        isLastWord: isLastWord,
        onTryAgain: () {
          Navigator.of(context).pop();
          onTryAgain();
        },
        onNext: () {
          Navigator.of(context).pop();
          onNext();
        },
      ),
    );
  }
}

class _ResultLine extends StatelessWidget {
  final String label;
  final PredictionResult result;

  const _ResultLine({
    required this.label,
    required this.result,
  });

  @override
  Widget build(BuildContext context) {
    final color = result.isCorrect
        ? AppColors.successGreen
        : result.isFlipped
            ? AppColors.warningOrange
            : AppColors.errorRed;
    final icon = result.isCorrect
        ? Icons.check_circle
        : result.isFlipped
            ? Icons.swap_horiz
            : Icons.cancel;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
        decoration: BoxDecoration(
        color: color.withAlpha((0.08 * 255).round()),
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22.r),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$label: expected ${result.expected}, drew ${result.predicted}',
                  style: AppTextStyles.resultBody.copyWith(
                    fontSize: 14.sp,
                    color: AppColors.textBlack,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  result.status,
                  style: AppTextStyles.resultBody.copyWith(
                    fontSize: 13.sp,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
