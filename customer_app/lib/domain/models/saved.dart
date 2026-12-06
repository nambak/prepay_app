import 'store.dart';

// 저장 리스트
class SavedList {
  const new({
    required this.id,
    required this.name,
    required this.isDefault,
    required this.storeCount,
  });

  final int id;
  final String name;
  final bool isDefault; // 기본 리스트. 이름은 바꿀 수 있고 지울 수는 없다
  final int storeCount; // 담은 가게 수
}

// 저장한 가게
class SavedStore {
  const new({
    required this.store,
    required this.listIds,
    required this.savedAt,
  });

  final StoreSummary store;
  final Set<int> listIds; // 담긴 리스트. 하나 이상
  final DateTime savedAt; // 처음 저장한 시각
}

// 서버가 정한 상한
class SavedLimits {
  const new({required this.nameLength, required this.listCount});

  final int nameLength; // 리스트 이름 글자 수
  final int listCount; // 리스트 개수(기본 리스트 포함)
}
