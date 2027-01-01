import 'package:flutter/foundation.dart';

import '../../../data/repositories/group_repository.dart';
import '../../../data/services/api_client.dart';
import '../../../domain/models/group.dart';
import '../../core/view_model.dart';

// 전화번호로 회원을 찾아 초대할 회원을 고른다. 그룹 만들기와 그룹원 초대가 같이 쓴다
class InviteePicker extends ViewModel {
  new({required this._groupRepository, this._groupId});

  final GroupRepository _groupRepository;

  // 있으면 서버가 그 그룹에 초대할 수 있는 회원인지도 알려 준다
  final int? _groupId;

  String _phone = '';

  String get phone => _phone;

  String _name = '';

  String get name => _name;

  void setPhone(String value) {
    _phone = value;
    notifyListeners();
  }

  void setName(String value) {
    _name = value;
    notifyListeners();
  }

  // -와 빈칸을 뺀 번호
  String get _number => _phone.replaceAll(RegExp(r'[-\s]'), '');

  // 번호 전체(10~11자리)이거나, 뒤 4자리와 이름이 있어야 찾는다
  bool get canSearch =>
      !_searching &&
      (RegExp(r'^\d{10,11}$').hasMatch(_number) ||
          RegExp(r'^\d{4}$').hasMatch(_number) && _name.trim().isNotEmpty);

  bool _searching = false;

  bool get searching => _searching;

  // 찾기 전과 찾지 못했을 때는 null. 찾았는데 없으면 빈 목록
  List<FoundUser>? _found;

  List<FoundUser>? get found => _found;

  String? _searchError;

  String? get searchError => _searchError;

  Future<void> search() async {
    if (!canSearch) return;

    _searching = true;
    _searchError = null;
    notifyListeners();

    try {
      final name = _name.trim();
      _found = await _groupRepository.searchUsers(
        phone: _number,
        name: name.isEmpty ? null : name,
        groupId: _groupId,
      );
    } catch (error) {
      debugPrint('회원 찾기 실패: $error');
      _found = null;
      _searchError = error is ApiException && error.statusCode == 429
          ? '잠시 뒤에 다시 찾아 주세요'
          : '회원을 찾지 못했어요. 다시 해 주세요';
    }

    _searching = false;
    notifyListeners();
  }

  // 고른 순서대로. 다시 찾아도 남는다
  final _selected = <FoundUser>[];

  List<FoundUser> get selected => List.unmodifiable(_selected);

  bool isSelected(FoundUser user) =>
      _selected.any((selected) => selected.id == user.id);

  void toggle(FoundUser user) {
    if (isSelected(user)) return remove(user);
    if (!user.invitable) return;

    _selected.add(user);
    notifyListeners();
  }

  void remove(FoundUser user) {
    _selected.removeWhere((selected) => selected.id == user.id);
    notifyListeners();
  }

  bool _agreed = false;

  bool get agreed => _agreed;

  void agree(bool value) {
    _agreed = value;
    notifyListeners();
  }
}
