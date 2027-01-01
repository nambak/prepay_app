import '../../../data/repositories/group_repository.dart';
import '../../../domain/models/group.dart';
import '../../core/load_view_model.dart';

// 그룹 상세. 그룹 하나를 불러온다
class GroupViewModel extends LoadViewModel<Group> {
  new({required this._groupRepository, required this._groupId});

  final GroupRepository _groupRepository;
  final int _groupId;

  Group? get group => data;

  @override
  Future<Group> fetch() => _groupRepository.getGroup(_groupId);
}
