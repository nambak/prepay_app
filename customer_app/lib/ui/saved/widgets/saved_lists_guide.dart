import 'package:material_ui/material_ui.dart';

import '../../core/tokens.dart';
import '../../core/widgets/app_card.dart';

// 저장 리스트 관리 아래 안내. 리스트에 가게를 담는 방법과 알아두면 좋은 점
class SavedListsGuide extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [_HowToSave(), _Notes()],
    );
  }
}

// 리스트에 가게를 담는 방법
class _HowToSave extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: 24),
      child: AppCard(
        radius: AppRadius.card,
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Text('리스트에 가게를 담으려면', style: AppText.inputBold),
            _Step('1', '가게의 저장 버튼을 길게 눌러요', '가게찾기, 가게 상세, 저장한 가게 어디서든 돼요'),
            _Step('2', '담을 리스트를 골라요', '한 가게를 여러 리스트에 담을 수 있어요'),
          ],
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const new(this.number, this.title, this.description);

  final String number;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 12,
      children: [
        // 순서는 줄 순서로 알 수 있어서 읽지 않는다
        ExcludeSemantics(
          child: Container(
            constraints: BoxConstraints(minWidth: 32, minHeight: 32),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.bgField,
              shape: BoxShape.circle,
            ),
            child: Text(
              number,
              style: AppText.label.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Text(title, style: AppText.bodyMedium),
              Text(
                description,
                style: AppText.secondary.copyWith(color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// 알아두면 좋아요
class _Notes extends StatelessWidget {
  const new();

  static const _notes = [
    '기본 리스트는 이름만 바꿀 수 있고 지울 수 없어요.',
    '리스트를 지우면 그 리스트에만 담긴 가게는 기본 리스트에 남아요.',
  ];

  @override
  Widget build(BuildContext context) {
    final noteStyle = AppText.secondary.copyWith(
      color: AppColors.textMuted,
      height: 1.5,
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(AppSpace.gutter, 20, AppSpace.gutter, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Text(
            '알아두면 좋아요',
            style: AppText.secondary.copyWith(
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
          for (final note in _notes)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Text('•', style: noteStyle),
                Expanded(child: Text(note, style: noteStyle)),
              ],
            ),
        ],
      ),
    );
  }
}
