import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class AppTextStyles {
  AppTextStyles._();

  static TextStyle get heading => TextStyle(
        fontSize: 34.sp,
        fontWeight: FontWeight.w900,
        color: const Color(0xFF1A1A1A),
        letterSpacing: 0.5,
      );

  static TextStyle get subHeading => TextStyle(
        fontSize: 24.sp,
        fontWeight: FontWeight.w700,
        color: const Color(0xFF1A1A1A),
      );

  static TextStyle get letterDisplay => TextStyle(
        fontSize: 48.sp,
        fontWeight: FontWeight.w900,
        color: const Color(0xFF1A1A1A),
        letterSpacing: 16.w,
      );

  static TextStyle get buttonText => TextStyle(
        fontSize: 22.sp,
        fontWeight: FontWeight.w800,
        color: const Color(0xFF1A1A1A),
      );

  static TextStyle get resultTitle => TextStyle(
        fontSize: 26.sp,
        fontWeight: FontWeight.w800,
        color: const Color(0xFF1A1A1A),
      );

  static TextStyle get resultBody => TextStyle(
        fontSize: 20.sp,
        fontWeight: FontWeight.w600,
        color: const Color(0xFF2D2D2D),
      );
}
