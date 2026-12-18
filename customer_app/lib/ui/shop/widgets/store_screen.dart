import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/saved_repository.dart';
import '../../../routing/routes.dart';
import '../../core/format.dart';
import '../../core/tokens.dart';
import '../../core/widgets/load_error.dart';
import '../../core/widgets/primary_button.dart';
import '../../saved/widgets/bookmark_button.dart';
import '../view_models/store_view_model.dart';
import 'charge_product_list.dart';
import 'charge_sheet.dart';
import 'store_contact.dart';
import 'store_hero.dart';
import 'store_info.dart';

// 가게 상세
class StoreScreen extends StatefulWidget {
  const new({
    super.key,
    required this.viewModel,
    required this.savedRepository,
    this.openCharge = false,
  });

  final StoreViewModel viewModel;
  final SavedRepository savedRepository;
  final bool openCharge; // 가게를 불러오면 충전 상품 선택을 바로 띄울지.

  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen> {
  StoreViewModel get viewModel => widget.viewModel;

  // 충전 상품 선택을 바로 띄울 차례인지. 한 번 띄우면 다시 띄우지 않는다
  late bool _chargePending = widget.openCharge;

  // 대표 사진 자리가 앱바 밑으로 다 들어가면 앱바가 흰색이 되고 가게 이름이 나온다
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    viewModel.addListener(_openChargeWhenLoaded);
    // 화면을 열기 전에 다 불러왔으면 첫 프레임을 그린 뒤 띄운다
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _openChargeWhenLoaded();
    });
  }

  @override
  void dispose() {
    viewModel.removeListener(_openChargeWhenLoaded);
    _scroll.dispose();
    super.dispose();
  }

  // 불러오기에 실패하면 기다렸다가, 다시 불러와서 성공하면 띄운다
  void _openChargeWhenLoaded() {
    final store = viewModel.store;
    if (!_chargePending || store == null) return;

    _chargePending = false;
    if (store.chargeProducts.isNotEmpty) _openChargeSheet();
  }

  // 충전 상품 선택에서 결제하기를 누르면 충전 결제로 간다
  Future<void> _openChargeSheet() async {
    final checkout = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => ChargeSheet(viewModel),
    );

    if (checkout == true && mounted) {
      context.push(Routes.charge(viewModel.storeId), extra: viewModel.order);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      // 대표 사진 자리가 화면 맨 위까지 올라가고, 뒤로 버튼은 그 위에 떠 있다.
      extendBodyBehindAppBar: true,
      // 화면을 내릴 때마다 앱바만 다시 그린다. 화면을 돌려 상태 표시줄 높이가 바뀌어도 다시 맞춘다
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(kToolbarHeight),
        child: ListenableBuilder(
          listenable: _scroll,
          builder: (context, _) {
            final appBarBottom =
                MediaQuery.paddingOf(context).top + kToolbarHeight;
            final collapsed =
                _scroll.hasClients &&
                _scroll.offset > StoreHero.height - appBarBottom;
            return AppBar(
              backgroundColor: collapsed
                  ? AppColors.surface
                  : Colors.transparent,
              scrolledUnderElevation: 0,
              // 배경이 투명하면 상태 표시줄 글자가 흰색이 돼서, 밝은 대표 사진 자리 위에서 보이게 어둡게 둔다
              systemOverlayStyle: SystemUiOverlayStyle.dark,
              centerTitle: true,
              title: collapsed
                  ? Text(viewModel.store?.name ?? '', style: AppText.cardTitle)
                  : null,
              // 대표 사진 자리 위에서는 흰 동그라미에 담는다
              leading: BackButton(
                style: collapsed
                    ? null
                    : IconButton.styleFrom(backgroundColor: AppColors.surface),
              ),
            );
          },
        ),
      ),
      body: ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) {
          final store = widget.viewModel.store;
          if (store == null) {
            return widget.viewModel.failed
                ? LoadError('가게를 불러오지 못했어요.', onRetry: widget.viewModel.load)
                : Center(child: CircularProgressIndicator());
          }
          return ListView(
            controller: _scroll,
            padding: EdgeInsets.only(
              bottom: MediaQuery.paddingOf(context).bottom + 24,
            ),
            children: [
              StoreHero(store.kind),
              StoreInfo(store),
              StoreContact(address: store.address, phone: store.phone),
              SizedBox(height: 12),
              Container(height: 8, color: AppColors.bgPage),
              ChargeProductList(
                store.chargeProducts,
                quantityOf: widget.viewModel.quantityOf,
                onQuantityChanged: widget.viewModel.setQuantity,
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) {
          final store = widget.viewModel.store;
          if (store == null) return SizedBox.shrink();

          // 충전하기에는 받는 포인트(P)를, 결제하기에는 내는 돈(원)을 보여 준다.
          final amount = widget.viewModel.order.amount;
          return DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpace.gutter,
                  12,
                  AppSpace.gutter,
                  12,
                ),
                child: Row(
                  spacing: 8,
                  children: [
                    Material(
                      color: AppColors.bgField,
                      borderRadius: BorderRadius.circular(AppRadius.button),
                      clipBehavior: Clip.antiAlias,
                      child: BookmarkButton(
                        store.summary,
                        savedRepository: widget.savedRepository,
                        size: AppSize.button,
                      ),
                    ),
                    // 충전 상품이 없는 가게는 북마크만 둔다
                    if (store.chargeProducts.isNotEmpty)
                      Expanded(
                        child: PrimaryButton(
                          label: amount > 0
                              ? '${formatNumber(amount)}P 충전하기'
                              : '충전 상품을 골라 주세요',
                          onPressed: amount > 0 ? _openChargeSheet : null,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
