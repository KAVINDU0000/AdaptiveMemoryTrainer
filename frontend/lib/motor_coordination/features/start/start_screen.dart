import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import 'package:frontend/motor_coordination/core/constants/app_colors.dart';
import 'package:frontend/motor_coordination/core/constants/app_text_styles.dart';

class StartScreen extends StatelessWidget {
  const StartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.backgroundLight,
              AppColors.backgroundMint,
            ],
          ),
        ),
        child: Stack(
          children: [
            // Organic blob shapes in background
            Positioned(
              top: -50.h,
              right: -30.w,
              child: _BlobShape(
                size: 200.r,
                color: AppColors.backgroundAccent.withOpacity(0.4),
              ),
            ),
            Positioned(
              bottom: -40.h,
              left: -40.w,
              child: _BlobShape(
                size: 180.r,
                color: AppColors.backgroundAccent.withOpacity(0.3),
              ),
            ),
            // Main content
            SafeArea(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Spacer(flex: 2),
                    // Panda placeholder
                    Container(
                      width: 200.r,
                      height: 200.r,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(0.3),
                      ),
                      child: Center(
                        child: Text(
                          '🐼',
                          style: TextStyle(fontSize: 100.sp),
                        ),
                      ),
                    ),
                    SizedBox(height: 32.h),
                    // Title
                    Text(
                      "Let\u2019s write",
                      style: AppTextStyles.heading,
                    ),
                    const Spacer(flex: 2),
                    // Start Game button
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 60.w),
                      child: SizedBox(
                        width: double.infinity,
                        height: 64.h,
                        child: ElevatedButton(
                          onPressed: () => context.go('/gameplay'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.buttonYellow,
                            foregroundColor: AppColors.textBlack,
                            elevation: 4,
                            shadowColor: AppColors.buttonYellowDark,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20.r),
                            ),
                          ),
                          child: Text(
                            'Start Game',
                            style: AppTextStyles.buttonText,
                          ),
                        ),
                      ),
                    ),
                    const Spacer(flex: 1),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Custom blob shape for decorative background
class _BlobShape extends StatelessWidget {
  final double size;
  final Color color;

  const _BlobShape({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(size * 0.6),
          topRight: Radius.circular(size * 0.4),
          bottomLeft: Radius.circular(size * 0.4),
          bottomRight: Radius.circular(size * 0.7),
        ),
      ),
    );
  }
}
