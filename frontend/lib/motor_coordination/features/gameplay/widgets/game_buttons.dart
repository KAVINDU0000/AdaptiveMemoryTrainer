import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:frontend/motor_coordination/core/constants/app_colors.dart';
import 'package:frontend/motor_coordination/core/constants/app_text_styles.dart';
import '../../../../dyslexia_app/services/app_translations.dart';

/// Reusable yellow game button used for "Start Game", "Next", "Try Again".
class GameButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final double? width;
  final Color? color;

  const GameButton({
    super.key,
    required this.label,
    this.onPressed,
    this.width,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: 58.h,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color ?? AppColors.buttonYellow,
          foregroundColor: AppColors.textBlack,
          elevation: 4,
          shadowColor: (color ?? AppColors.buttonYellow).withAlpha((0.5 * 255).round()),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18.r),
          ),
        ),
        child: Text(
          label,
          style: AppTextStyles.buttonText,
        ),
      ),
    );
  }
}

/// Row of Try Again + Next buttons displayed during drawing/result phases.
class GameButtonRow extends StatelessWidget {
  final VoidCallback? onTryAgain;
  final VoidCallback? onNext;
  final bool showTryAgain;

  const GameButtonRow({
    super.key,
    this.onTryAgain,
    this.onNext,
    this.showTryAgain = true,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 24.w),
      child: Row(
        children: [
          if (showTryAgain) ...[
            Expanded(
              child: GameButton(
                label: AppTranslations.t('motor_try_again'),
                onPressed: onTryAgain,
              ),
            ),
            SizedBox(width: 16.w),
          ],
          Expanded(
            child: GameButton(
              label: AppTranslations.t('motor_next'),
              onPressed: onNext,
            ),
          ),
        ],
      ),
    );
  }
}
