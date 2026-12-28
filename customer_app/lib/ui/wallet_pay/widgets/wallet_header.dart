// '즐겨찾는 가게 | 그룹' 제목줄과 QR 버튼
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../routing/routes.dart';
import '../../core/icons.dart';

import '../../core/tokens.dart';

class WalletHeader extends StatelessWidget {
  const new({super.key, required this.groups});

  // 그룹 목록이면 true. 내 가게면 false
  final bool groups;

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
              _Title(
                '즐겨찾는 가게',
                selected: !groups,
                onTap: () => context.go(Routes.wallet),
              ),
              _Title(
                '그룹',
                selected: groups,
                onTap: () => context.go(Routes.groups),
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

// 제목 하나. 지금 화면이면 진하게 보이고 누를 수 없다
class _Title extends StatelessWidget {
  const new(this.label, {required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      child: InkWell(
        onTap: selected ? null : onTap,
        // 누르는 영역이 제목줄 높이만큼 되게 세로로 채운다
        child: Center(
          widthFactor: 1,
          child: Text(
            label,
            style: selected
                ? AppText.title
                : AppText.title.copyWith(color: AppColors.iconMuted),
          ),
        ),
      ),
    );
  }
}
