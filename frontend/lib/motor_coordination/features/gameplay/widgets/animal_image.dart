import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Displays the animal image/emoji placeholder for the current word.
class AnimalImage extends StatelessWidget {
  final String imagePlaceholder;
  final double size;

  const AnimalImage({
    super.key,
    required this.imagePlaceholder,
    this.size = 120,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size.r,
      height: size.r,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withAlpha((0.2 * 255).round()),
      ),
      child: Center(
        child: Text(
          imagePlaceholder,
          style: TextStyle(fontSize: (size * 0.55).sp),
        ),
      ),
    );
  }
}
