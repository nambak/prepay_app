import 'package:material_ui/material_ui.dart';

import '../tokens.dart';
import 'primary_button.dart';
import 'secondary_button.dart';

// 확인 창. 내용 아래에 취소와 주 버튼을 두고, busy인 동안은 뒤로 가기·바깥 누르기·취소로 닫히지 않는다
// 취소하면 false를 불러온다
class AppDialog extends StatelessWidget {
  const new({
    super.key,
    required this.children,
    required this.action,
    required this.onAction,
    this.busy = false,
  });

  final List<Widget> children; // 버튼 위 내용. 버튼과의 간격도 여기에 넣는다
  final String action; // 주 버튼 글자
  final VoidCallback? onAction; // null이면 주 버튼을 누를 수 없다
  final bool busy; // 주 버튼이 도는 동안

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !busy,
      child: Dialog(
        backgroundColor: AppColors.surface,
        insetPadding: EdgeInsets.symmetric(horizontal: 40),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.cardLg),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 28, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 글자를 키우거나 키보드가 올라와 내용이 길면 내용만 스크롤하고 버튼은 보이게 둔다
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: children,
                  ),
                ),
              ),
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: SecondaryButton(
                      label: '취소',
                      // busy인 동안은 PopScope가 막는다
                      onPressed: () => Navigator.maybePop(context, false),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: PrimaryButton(
                      label: action,
                      loading: busy,
                      onPressed: onAction,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
