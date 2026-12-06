import 'package:material_ui/material_ui.dart';

import '../../../data/services/api_client.dart';
import '../../core/tokens.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/secondary_button.dart';

// 리스트 이름 창. 새 리스트 만들기와 이름 바꾸기가 같이 쓴다. submit이 끝나면 true를 불러온다
Future<bool> showListNameDialog(
  BuildContext context, {
  required String title,
  required String action,
  String initial = '',
  required int maxLength,
  required Future<void> Function(String name) submit,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (_) => _ListNameDialog(
        title: title,
        action: action,
        initial: initial,
        maxLength: maxLength,
        submit: submit,
      ),
    ) ??
    false;

class _ListNameDialog extends StatefulWidget {
  const new({
    required this.title,
    required this.action,
    required this.initial,
    required this.maxLength,
    required this.submit,
  });

  final String title;
  final String action;
  final String initial;
  final int maxLength;
  final Future<void> Function(String name) submit;

  @override
  State<_ListNameDialog> createState() => _ListNameDialogState();
}

// 보내는 동안은 뒤로 가기·바깥 누르기·취소로 닫히지 않는다
class _ListNameDialogState extends State<_ListNameDialog> {
  late final _name = TextEditingController(text: widget.initial);
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  // 빈 이름은 보낼 수 없다. 글자 하나에 기호를 끝없이 붙인 이름은 15자 안이어도
  // 서버 제한(255자)을 넘어서 막는다
  bool get _canSubmit {
    final name = _name.text.trim();
    return name.isNotEmpty && name.runes.length <= 255;
  }

  Future<void> _submit() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      // 앞뒤 공백은 서버도 빼지만, 빈 이름 확인과 같은 기준으로 여기서 뺀다
      await widget.submit(_name.text.trim());
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        // 빈 이름과 글자 수는 창이 막으므로 422는 같은 이름임
        _error = error is ApiException && error.statusCode == 422
            ? '같은 이름의 리스트가 있어요'
            : '저장하지 못했어요. 다시 해 주세요.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.field),
      borderSide: BorderSide(color: AppColors.textPrimary, width: 1.5),
    );
    final errorBorder = border.copyWith(
      borderSide: BorderSide(color: AppColors.danger, width: 1.5),
    );

    return PopScope(
      canPop: !_submitting,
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
            spacing: 16,
            children: [
              Text(widget.title, style: AppText.section),
              TextField(
                controller: _name,
                autofocus: true,
                maxLength: widget.maxLength,
                // 고치면 앞 오류를 지우고, 만들기 버튼을 다시 그린다
                onChanged: (_) => setState(() => _error = null),
                decoration: InputDecoration(
                  hintText: '리스트 이름',
                  errorText: _error,
                  counterStyle: AppText.secondary.copyWith(
                    color: AppColors.textMuted,
                  ),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  enabledBorder: border,
                  focusedBorder: border,
                  errorBorder: errorBorder,
                  focusedErrorBorder: errorBorder,
                ),
              ),
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: SecondaryButton(
                      label: '취소',
                      // 보내는 동안은 PopScope가 막는다
                      onPressed: () => Navigator.maybePop(context, false),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: PrimaryButton(
                      label: widget.action,
                      loading: _submitting,
                      onPressed: _canSubmit ? _submit : null,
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
