// '즐겨찾는 가게 | 그룹' 제목줄과 QR 버튼
import 'package:material_ui/material_ui.dart';

import '../../core/icons.dart';

import '../../core/tokens.dart';

class WalletHeader extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(AppSpace.gutter, 8, 8, 0),
      // 화면 제목이라 하단 탭바처럼 글자를 1.3배까지만 키운다
      // 더 키우면 '즐겨찾는 가게 그룹'이 한 줄에 들어가지 않는다
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: SizedBox(
          height: AppSize.appBar,
          child: Row(
            spacing: 10,
            children: [
              Semantics(
                selected: true,
                child: Text('즐겨찾는 가게', style: AppText.title),
              ),
              InkWell(
                onTap: () {}, // TODO: 그룹
                child: Text(
                  '그룹',
                  style: AppText.title.copyWith(color: AppColors.iconMuted),
                ),
              ),
              Spacer(),
              IconButton(
                onPressed: () {}, // TODO: QR
                tooltip: 'QR로 쓰기',
                icon: SvgIcon(AppIcons.qr, color: AppColors.textPrimary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
