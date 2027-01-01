import 'package:flutter/foundation.dart';

import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/group_repository.dart';
import '../../../domain/models/group.dart';
import '../../core/view_model.dart';
import 'invitee_picker.dart';

enum CreateStep { name, relation, invite, done }

// 그룹 만들기. 이름과 색 → 관계 → 그룹원 초대 → 완료를 한 화면에서 단계로 넘긴다
class GroupCreateViewModel extends ViewModel {
  new({required this._groupRepository, required this._authRepository});

  final GroupRepository _groupRepository;
  final AuthRepository _authRepository;

  // 초대할 회원 찾기와 고르기, 동의
  late final picker = InviteePicker(groupRepository: _groupRepository)
    ..addListener(notifyListeners);

  @override
  void dispose() {
    picker.dispose();
    super.dispose();
  }

  // 미리보기와 완료 화면에 보여 줄 내 이름. 못 불러오면 null로 둔다
  String? _myName;

  String? get myName => _myName;

  Future<void> loadMyName() async {
    try {
      _myName = await _authRepository.getName();
      notifyListeners();
    } catch (error) {
      debugPrint('내 이름 불러오기 실패: $error');
    }
  }

  CreateStep _step = CreateStep.name;

  CreateStep get step => _step;

  void next() {
    if (!canNext) return;
    _step = CreateStep.values[_step.index + 1];
    notifyListeners();
  }

  // 앞 단계가 있으면 옮기고 true. 1단계와 완료에서는 false라 화면을 닫는다
  bool back() {
    if (_step != CreateStep.relation && _step != CreateStep.invite) {
      return false;
    }
    _step = CreateStep.values[_step.index - 1];
    _error = null;
    notifyListeners();
    return true;
  }

  String _name = '';

  String get name => _name;

  void setName(String value) {
    _name = value;
    notifyListeners();
  }

  GroupColor _color = GroupColor.lavender;

  GroupColor get color => _color;

  void setColor(GroupColor value) {
    _color = value;
    notifyListeners();
  }

  GroupRelation? _relation;

  GroupRelation? get relation => _relation;

  void setRelation(GroupRelation value) {
    _relation = value;
    notifyListeners();
  }

  // 직접 입력한 관계 이름. 직접 입력을 골랐을 때만 쓴다
  String _relationLabel = '';

  String get relationLabel => _relationLabel;

  void setRelationLabel(String value) {
    _relationLabel = value;
    notifyListeners();
  }

  bool get canNext => switch (_step) {
    CreateStep.name => _name.trim().isNotEmpty,
    CreateStep.relation =>
      _relation != null &&
          (_relation != GroupRelation.custom ||
              _relationLabel.trim().isNotEmpty),
    CreateStep.invite || CreateStep.done => false,
  };

  bool get canCreate => picker.agreed;

  bool _submitting = false;

  bool get submitting => _submitting;

  String? _error;

  String? get error => _error;

  Group? _created;

  Group? get created => _created;

  // 만들면서 초대한 회원. 보내는 동안 고른 회원을 바꿔도 보낸 대로 남는다
  List<FoundUser> _invited = const [];

  List<FoundUser> get invited => _invited;

  Future<void> create() async {
    // 버튼이 막히기 전에 한 번 더 눌러도 한 번만 보낸다
    if (_submitting || !canCreate) return;

    _submitting = true;
    _error = null;
    notifyListeners();

    final invitees = picker.selected;
    try {
      _created = await _groupRepository.createGroup(
        GroupDraft(
          name: _name.trim(),
          color: _color,
          relation: _relation!,
          relationLabel: _relationLabel.trim(),
          inviteeIds: [for (final user in invitees) user.id],
        ),
      );
      _invited = invitees;
      _step = CreateStep.done;
    } catch (error) {
      debugPrint('그룹 만들기 실패: $error');
      _error = '그룹을 만들지 못했어요. 다시 해 주세요';
    }

    _submitting = false;
    notifyListeners();
  }
}
