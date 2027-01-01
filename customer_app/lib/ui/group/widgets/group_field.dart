import 'package:material_ui/material_ui.dart';

import '../../core/tokens.dart';

// 그룹 화면 입력창의 모양. 회색 바탕이고, 입력 중에는 잉크 테두리가 생긴다
InputDecoration groupFieldDecoration({String? hintText, String? helperText}) {
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadius.field),
    borderSide: BorderSide.none,
  );
  final muted = AppText.secondary.copyWith(color: AppColors.textMuted);

  return InputDecoration(
    hintText: hintText,
    hintStyle: AppText.input.copyWith(color: AppColors.iconMuted),
    helperText: helperText,
    helperStyle: muted,
    helperMaxLines: 3,
    counterStyle: muted,
    filled: true,
    fillColor: AppColors.bgField,
    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    border: border,
    enabledBorder: border,
    disabledBorder: border,
    focusedBorder: border.copyWith(
      borderSide: BorderSide(color: AppColors.textPrimary, width: 1.5),
    ),
  );
}
