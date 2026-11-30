import 'package:material_ui/material_ui.dart';

import '../../core/tokens.dart';

class StoreTabs extends StatelessWidget {
  const new({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: AppSpace.gutter),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      // 글자를 키우면 한 줄에 다 들어가지 않아서 밀어 본다
      // 높이는 최솟값이라 큰 글자에서 늘어난다
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          spacing: 20,
          children: [
            Semantics(
              selected: true,
              child: Container(
                constraints: BoxConstraints(minHeight: AppSize.touchTarget),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: AppColors.textPrimary, width: 2),
                  ),
                ),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: '이용 중인 가게 '),
                      TextSpan(
                        text: '$count',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  style: AppText.inputBold,
                ),
              ),
            ),
            InkWell(
              onTap: () {}, // TODO: 이전 가게
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: AppSize.touchTarget),
                child: Center(
                  child: Text(
                    '이전 가게',
                    style: AppText.inputMedium.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
