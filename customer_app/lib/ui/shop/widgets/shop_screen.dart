import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/saved_repository.dart';
import '../../core/tokens.dart';
import '../../core/widgets/app_tab_bar.dart';
import '../../core/widgets/load_error.dart';
import '../../core/widgets/tab_header.dart';
import '../view_models/shop_view_model.dart';
import 'shop_filter_bar.dart';
import 'store_list.dart';

// 가게찾기
class ShopScreen extends StatelessWidget {
  const new({
    super.key,
    required this.viewModel,
    required this.savedRepository,
  });

  final ShopViewModel viewModel;
  final SavedRepository savedRepository;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: AppTabBar(current: AppTab.shop),
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TabHeader('가게찾기'),
            Expanded(
              child: ListenableBuilder(
                listenable: viewModel,
                builder: (context, _) {
                  final stores = viewModel.stores;
                  if (stores == null) {
                    return viewModel.failed
                        ? LoadError('가게를 불러오지 못했어요', onRetry: viewModel.load)
                        : Center(child: CircularProgressIndicator());
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ShopFilterBar(
                        section: viewModel.section,
                        onSectionChanged: viewModel.selectSection,
                      ),
                      Expanded(
                        child: stores.isEmpty
                            ? Center(
                                child: Text(
                                  viewModel.filtering
                                      ? '조건에 맞는 가게가 없어요'
                                      : '아직 가게가 없어요',
                                  style: AppText.body.copyWith(
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              )
                            : ListView(
                                padding: EdgeInsets.only(top: 8, bottom: 24),
                                children: [
                                  StoreList(
                                    stores,
                                    savedRepository: savedRepository,
                                  ),
                                ],
                              ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
