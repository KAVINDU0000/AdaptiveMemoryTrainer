import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:frontend/motor_coordination/core/constants/app_text_styles.dart';

/// Displays the word with letters spaced out, showing blanks as underscores.
class WordDisplay extends StatelessWidget {
  final String word;
  final bool showBlanks;
  final List<int> blankIndices;
  final int filledUpToBlankIndex;

  const WordDisplay({
    super.key,
    required this.word,
    this.showBlanks = false,
    this.blankIndices = const [],
    this.filledUpToBlankIndex = -1,
  });

  @override
  Widget build(BuildContext context) {
    final letters = word.split('');

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(letters.length, (index) {
            String displayChar = letters[index];
            bool isBlank = false;

            if (showBlanks && blankIndices.contains(index)) {
              final blankListIndex = blankIndices.indexOf(index);
              if (blankListIndex > filledUpToBlankIndex) {
                displayChar = '_';
                isBlank = true;
              }
            }

            return Padding(
              padding: EdgeInsets.symmetric(horizontal: 8.w),
              child: Text(
                displayChar,
                style: AppTextStyles.letterDisplay.copyWith(
                  color: isBlank
                      ? const Color(0xFF666666)
                      : const Color(0xFF1A1A1A),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
