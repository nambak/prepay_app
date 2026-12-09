import 'package:material_ui/material_ui.dart';

import '../tokens.dart';
import 'app_tab_bar.dart';
import 'tab_header.dart';

// 아직 만들지 않은 탭 화면. 그 탭의 화면을 만들면 router.dart에서 실제 화면으로 바꾼다.
class ComingSoonScreen extends StatelessWidget {
  const new({super.key, required this.tab});

  final AppTab tab;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: AppTabBar(current: tab),
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TabHeader(tab.label),
            Expanded(
              child: Center(
                child: Text(
                  '준비 중이에요',
                  style: AppText.body.copyWith(color: AppColors.textMuted),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
