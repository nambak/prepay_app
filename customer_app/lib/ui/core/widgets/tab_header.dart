import 'package:material_ui/material_ui.dart';

import '../tokens.dart';

// 탭 화면의 제목줄. 오른쪽에 버튼을 하나 둘 수 있다
class TabHeader extends StatelessWidget {
  const new(this.title, {super.key, this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(AppSpace.gutter, 8, 8, 0),
      // 화면 제목이라 하단 탭바처럼 글자를 1.3배까지만 키운다
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: SizedBox(
          height: AppSize.appBar,
          child: Row(
            children: [
              Expanded(child: Text(title, style: AppText.title)),
              ?action,
            ],
          ),
        ),
      ),
    );
  }
}
