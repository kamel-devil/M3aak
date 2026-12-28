import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kk_thotix_m3aak/common/basewidget/title_row_widget.dart';
import 'package:kk_thotix_m3aak/common/basewidget/whatsapp_support_button_widget.dart';
import 'package:kk_thotix_m3aak/features/auth/controllers/auth_controller.dart';
import 'package:kk_thotix_m3aak/features/banner/controllers/banner_controller.dart';
import 'package:kk_thotix_m3aak/features/banner/widgets/banners_widget.dart';
import 'package:kk_thotix_m3aak/features/banner/widgets/single_banner_widget.dart';
import 'package:kk_thotix_m3aak/features/brand/controllers/brand_controller.dart';
import 'package:kk_thotix_m3aak/features/brand/widgets/home_brands_section.dart';
import 'package:kk_thotix_m3aak/features/cart/controllers/cart_controller.dart';
import 'package:kk_thotix_m3aak/features/category/controllers/category_controller.dart';
import 'package:kk_thotix_m3aak/features/category/widgets/category_list_widget.dart';
import 'package:kk_thotix_m3aak/features/clearance_sale/widgets/clearance_sale_list_widget.dart';
import 'package:kk_thotix_m3aak/features/deal/controllers/featured_deal_controller.dart';
import 'package:kk_thotix_m3aak/features/deal/controllers/flash_deal_controller.dart';
import 'package:kk_thotix_m3aak/features/deal/widgets/featured_deal_list_widget.dart';
import 'package:kk_thotix_m3aak/features/deal/widgets/flash_deals_list_widget.dart';
import 'package:kk_thotix_m3aak/features/home/shimmers/flash_deal_shimmer.dart';
import 'package:kk_thotix_m3aak/features/home/shimmers/order_again_shimmer.dart';
import 'package:kk_thotix_m3aak/features/home/widgets/announcement_widget.dart';
import 'package:kk_thotix_m3aak/features/home/widgets/aster_theme/find_what_you_need_shimmer.dart';
import 'package:kk_thotix_m3aak/features/home/widgets/aster_theme/find_what_you_need_widget.dart';
import 'package:kk_thotix_m3aak/features/home/widgets/aster_theme/home_v2_components.dart';
import 'package:kk_thotix_m3aak/features/home/widgets/aster_theme/more_store_list_view_widget.dart';
import 'package:kk_thotix_m3aak/features/home/widgets/aster_theme/order_again_list_view_widget.dart';
import 'package:kk_thotix_m3aak/features/home/widgets/featured_product_widget.dart';
import 'package:kk_thotix_m3aak/features/home/widgets/just_for_you/just_for_you_widget.dart';
import 'package:kk_thotix_m3aak/features/home/widgets/product_list_widget.dart';
import 'package:kk_thotix_m3aak/features/home/widgets/product_type_popup_menu_widget.dart';
import 'package:kk_thotix_m3aak/features/home/widgets/search_home_page_widget.dart';
import 'package:kk_thotix_m3aak/features/notification/controllers/notification_controller.dart';
import 'package:kk_thotix_m3aak/features/order/controllers/order_controller.dart';
import 'package:kk_thotix_m3aak/features/pharmacy/controllers/partner_pharmacy_controller.dart';
import 'package:kk_thotix_m3aak/features/pharmacy/widgets/partner_pharmacies_home_section.dart';
import 'package:kk_thotix_m3aak/features/product/controllers/product_controller.dart';
import 'package:kk_thotix_m3aak/features/product/controllers/seller_product_controller.dart';
import 'package:kk_thotix_m3aak/features/category/domain/models/find_what_you_need.dart';
import 'package:kk_thotix_m3aak/features/product/domain/models/product_model.dart';
import 'package:kk_thotix_m3aak/features/product/enums/product_type.dart';
import 'package:kk_thotix_m3aak/features/product/widgets/home_category_product_widget.dart';
import 'package:kk_thotix_m3aak/features/product/widgets/latest_product_list_widget.dart';
import 'package:kk_thotix_m3aak/features/product/widgets/recommended_product_widget.dart';
import 'package:kk_thotix_m3aak/features/profile/controllers/profile_contrroller.dart';
import 'package:kk_thotix_m3aak/features/search_product/controllers/search_product_controller.dart';
import 'package:kk_thotix_m3aak/features/shop/controllers/shop_controller.dart';
import 'package:kk_thotix_m3aak/features/shop/widgets/more_store_list_view.dart';
import 'package:kk_thotix_m3aak/features/splash/controllers/splash_controller.dart';
import 'package:kk_thotix_m3aak/features/zone/controllers/zone_controller.dart';
import 'package:kk_thotix_m3aak/features/zone/widgets/zone_picker_bottom_sheet.dart';
import 'package:kk_thotix_m3aak/helper/route_healper.dart';
import 'package:kk_thotix_m3aak/features/prescription/widgets/home_prescription_banner.dart';
import 'package:kk_thotix_m3aak/localization/controllers/localization_controller.dart';
import 'package:kk_thotix_m3aak/localization/language_constrants.dart';
import 'package:kk_thotix_m3aak/main.dart';
import 'package:kk_thotix_m3aak/theme/controllers/theme_controller.dart';
import 'package:kk_thotix_m3aak/common/glass/glass_widgets.dart';
import 'package:kk_thotix_m3aak/theme/app_palette.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:kk_thotix_m3aak/utill/custom_themes.dart';
import 'package:kk_thotix_m3aak/utill/dimensions.dart';
import 'package:provider/provider.dart';

import '../../banner/widgets/footer_banner_slider_widget.dart';

class AsterThemeHomeScreen extends StatefulWidget {
  const AsterThemeHomeScreen({super.key});

  @override
  State<AsterThemeHomeScreen> createState() => _AsterThemeHomeScreenState();

  static Future<void> loadData(bool reload) async {
    final BuildContext? ctx = Get.context;
    if (ctx == null) return;

    final shopController = Provider.of<ShopController>(ctx, listen: false);
    final categoryController =
        Provider.of<CategoryController>(ctx, listen: false);
    final bannerController = Provider.of<BannerController>(ctx, listen: false);
    final productController =
        Provider.of<ProductController>(ctx, listen: false);
    final brandController = Provider.of<BrandController>(ctx, listen: false);
    final featuredDealController =
        Provider.of<FeaturedDealController>(ctx, listen: false);
    final notificationController =
        Provider.of<NotificationController>(ctx, listen: false);
    final cartController = Provider.of<CartController>(ctx, listen: false);
    final profileController =
        Provider.of<ProfileController>(ctx, listen: false);
    final sellerProductController =
        Provider.of<SellerProductController>(ctx, listen: false);
    final orderController = Provider.of<OrderController>(ctx, listen: false);
    final partnerPharmacyController =
        Provider.of<PartnerPharmacyController>(ctx, listen: false);
    final splashController = Provider.of<SplashController>(ctx, listen: false);
    final bool isLoggedIn =
        Provider.of<AuthController>(ctx, listen: false).isLoggedIn();

    // On pull-to-refresh, check /api/v1/config first so any backend DB switch
    // or catalog refresh clears Drift SQLite cache before wave 1 fetches data.
    if (reload) {
      await splashController.initConfig(ctx, null, null);
    }

    final BuildContext? activeCtx = Get.context;
    if (activeCtx == null || !activeCtx.mounted) return;

    // Wave 1: Above-the-fold critical Home data (6 concurrent requests max).
    final List<Future<dynamic>> wave1 = <Future<dynamic>>[
      bannerController.getBannerList(),
      categoryController.getCategoryList(reload),
      brandController.getBrandList(offset: 1, isUpdate: reload),
      cartController.getCartData(activeCtx, reload: reload),
      shopController.getAllSellerList(offset: 1, isUpdate: reload),
      if (isLoggedIn && (profileController.userInfoModel == null || reload))
        profileController.getUserInfo(activeCtx),
    ];

    Future<void> runWave2() async {
      final List<Future<dynamic>> wave2 = <Future<dynamic>>[
        productController.getLatestProductList(1, isUpdate: reload),
        productController.getSelectedProductModel(1, isUpdate: reload),
        productController.getFeaturedProductModel(1, isUpdate: reload),
        featuredDealController.getFeaturedDealList(),
        productController.getRecommendedProduct(),
        productController.findWhatYouNeed(),
        productController.getJustForYouProduct(1, isUpdate: reload),
        productController.getClearanceAllProductList(1, isUpdate: reload),
        productController.getHomeCategoryProductList(reload),
        shopController.getTopSellerList(offset: 1, isUpdate: reload),
        shopController.getMoreStore(),
        partnerPharmacyController.getPharmacies(force: reload),
        if (notificationController.notificationModel == null ||
            (notificationController.notificationModel?.notification?.isEmpty ??
                true) ||
            reload)
          notificationController.getNotificationList(1),
        if (isLoggedIn) sellerProductController.getShopAgainFromRecentStore(),
        if (isLoggedIn &&
            (orderController.orderModel == null ||
                (orderController.orderModel?.orders?.isEmpty ?? true) ||
                reload))
          orderController.getOrderList(1, 'delivered', type: 'reorder'),
      ];
      await Future.wait(wave2);
    }

    if (reload) {
      await Future.wait(wave1);
      await runWave2();
    } else {
      await Future.wait(wave1);
      Future.delayed(const Duration(milliseconds: 300), () {
        if (Get.context != null) {
          runWave2();
        }
      });
    }
  }
}

class _AsterThemeHomeScreenState extends State<AsterThemeHomeScreen> {
  final ScrollController _scrollController = ScrollController();
  static const bool _homeV2Enabled =
      bool.fromEnvironment('HOME_V2', defaultValue: true);

  Widget _wrapSection(
      {required Widget child,
      EdgeInsetsGeometry? margin,
      EdgeInsetsGeometry? padding}) {
    if (!_homeV2Enabled) {
      return child;
    }
    return HomeV2SectionCard(
      margin: margin ??
          const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
      padding: padding ?? const EdgeInsets.all(12),
      child: child,
    );
  }

  Future<void> _scanBarcode() async {
    final code = await context.push<String>(RouterHelper.barcodeScanScreen);

    if (!mounted || code == null || code.isEmpty) {
      return;
    }

    RouterHelper.getSearchRoute(action: RouteAction.push);
    await Future.delayed(const Duration(milliseconds: 300));

    if (mounted) {
      Provider.of<SearchProductController>(context, listen: false)
          .searchProductByBarcode(code);
    }
  }

  Future<void> _contactPharmacist() async {
    String rawPhone = '';
    try {
      rawPhone = Provider.of<ZoneController>(context, listen: false)
              .activeContactWhatsApp ??
          '';
    } catch (_) {}
    if (rawPhone.isEmpty) {
      rawPhone = Provider.of<SplashController>(context, listen: false)
              .configModel
              ?.companyPhone ??
          '';
    }
    final String waDigits =
        WhatsAppSupportButton.formatPhoneForWhatsApp(rawPhone);
    if (waDigits.isEmpty) {
      RouterHelper.getSearchRoute(action: RouteAction.push);
      return;
    }
    await launchUrl(
      Uri.parse('https://wa.me/$waDigits'),
      mode: LaunchMode.externalApplication,
    );
  }

  String _greetingText(BuildContext context) {
    final hour = DateTime.now().hour;

    if (hour < 12) {
      return getTranslated('good_morning', context) ?? 'Good morning';
    }
    if (hour < 17) {
      return getTranslated('good_afternoon', context) ?? 'Good afternoon';
    }
    return getTranslated('good_evening', context) ?? 'Good evening';
  }

  String _displayName(BuildContext context) {
    final profile =
        Provider.of<ProfileController>(context, listen: false).userInfoModel;
    final first = profile?.fName?.trim();
    final name = profile?.name?.trim();

    if (first != null && first.isNotEmpty) {
      return first;
    }
    if (name != null && name.isNotEmpty) {
      return name.split(' ').first;
    }

    return getTranslated('there', context) ?? 'there';
  }


  bool singleVendor = false;
  @override
  void initState() {
    super.initState();

    singleVendor = Provider.of<SplashController>(context, listen: false)
            .configModel!
            .businessMode ==
        "single";

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      try {
        final ZoneController zoneController =
            Provider.of<ZoneController>(context, listen: false);
        if (zoneController.zones.isEmpty) {
          zoneController.fetchZones();
        }
      } catch (_) {}
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            await AsterThemeHomeScreen.loadData(true);
          },
          child: CustomScrollView(controller: _scrollController, slivers: [
            SliverAppBar(
              floating: true,
              snap: true,
              elevation: 0,
              centerTitle: false,
              automaticallyImplyLeading: false,
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              titleSpacing: Dimensions.paddingSizeDefault,
              toolbarHeight: 94,
              flexibleSpace: const HomeV2FrostedStrip(),
              title: Consumer2<ProfileController, ZoneController>(
                builder: (context, _, zoneController, __) {
                  final bool isArabic = Provider.of<LocalizationController>(
                        context,
                        listen: false,
                      ).locale.languageCode ==
                      'ar';
                  final String zoneLabel =
                      zoneController.selectedZone?.localizedName(isArabic) ??
                          getTranslated('select_delivery_zone', context) ??
                          (isArabic ? 'اختر المنطقة' : 'Select zone');
                  return FadeSlideIn(
                    offset: const Offset(0, -12),
                    child: HomeV2Header(
                      greeting: _greetingText(context),
                      name: _displayName(context),
                      zoneName: zoneLabel,
                      onZoneTap: () => showZonePickerBottomSheet(context),
                      onNotificationTap: () => RouterHelper.getNotificationRoute(
                          action: RouteAction.push),
                      onCartTap: () =>
                          RouterHelper.getCartScreenRoute(action: RouteAction.push),
                    ),
                  );
                },
              ),
            ),

            SliverToBoxAdapter(
              child: Provider.of<SplashController>(context, listen: false)
                          .configModel
                          ?.announcement
                          ?.status ==
                      '1'
                  ? Consumer<SplashController>(
                      builder: (context, announcement, _) {
                        return (announcement.configModel?.announcement
                                        ?.announcement !=
                                    null &&
                                announcement.onOff)
                            ? AnnouncementWidget(
                                announcement:
                                    announcement.configModel!.announcement)
                            : const SizedBox();
                      },
                    )
                  : const SizedBox(),
            ),

            // Search Button
            SliverPersistentHeader(
              pinned: true,
              delegate: SliverDelegate(
                height: _homeV2Enabled ? 76 : 70,
                child: _homeV2Enabled
                    ? HomeV2FrostedStrip(
                        child: HomeV2StickySearchBar(
                          onSearchTap: () => RouterHelper.getSearchRoute(
                              action: RouteAction.push),
                          onScanTap: _scanBarcode,
                        ),
                      )
                    : InkWell(
                        onTap: () => RouterHelper.getSearchRoute(
                            action: RouteAction.push),
                        child: const Hero(
                            tag: 'search',
                            child: Material(child: SearchHomePageWidget())),
                      ),
              ),
            ),

            SliverToBoxAdapter(
              child: const Padding(
                padding: EdgeInsets.only(top: 4),
                child: BannersWidget(),
              ),
            ),
            SliverToBoxAdapter(
                child: SizedBox(
                    height:
                        _homeV2Enabled ? 16 : Dimensions.paddingSizeDefault)),

            SliverToBoxAdapter(
              child: FadeSlideIn(
                index: 1,
                child: HomeV2HealthHero(
                  onTap: () =>
                      RouterHelper.getSearchRoute(action: RouteAction.push),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 16)),

            SliverToBoxAdapter(
              child: HomeV2QuickActions(actions: [
                HomeV2QuickAction(
                  icon: Icons.category_rounded,
                  label: getTranslated('medicines', context) ?? 'Products',
                  color: AppPalette.primary,
                  onTap: () => RouterHelper.getCategoryScreenRoute(),
                ),
                HomeV2QuickAction(
                  icon: Icons.qr_code_scanner_rounded,
                  label: getTranslated('scan', context) ?? 'Scan',
                  color: AppPalette.secondary,
                  onTap: _scanBarcode,
                ),
                HomeV2QuickAction(
                  icon: Icons.local_shipping_rounded,
                  label: getTranslated('my_orders', context) ?? 'My orders',
                  color: AppPalette.warning,
                  onTap: () =>
                      RouterHelper.getOrderScreenRoute(action: RouteAction.push),
                ),
                HomeV2QuickAction(
                  iconWidget: const WhatsAppLogo(size: 28),
                  label: getTranslated('whatsapp', context) ?? 'WhatsApp',
                  color: const Color(0xFF25D366),
                  onTap: _contactPharmacist,
                ),
              ]),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 16)),
            SliverToBoxAdapter(
              child: FadeSlideIn(index: 2, child: const HomePrescriptionBanner()),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 16)),


            SliverToBoxAdapter(
              child: _wrapSection(
                child: const CategoryListWidget(isHomePage: true),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
            SliverToBoxAdapter(
                child: SizedBox(
                    height:
                        _homeV2Enabled ? 16 : Dimensions.paddingSizeDefault)),

            SliverToBoxAdapter(
              child: Consumer<BrandController>(
                builder: (context, brandController, _) =>
                    (brandController.brandModel?.brands?.isEmpty ?? true)
                        ? const SizedBox.shrink()
                        : _wrapSection(
                            child: const HomeBrandsSection(),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
              ),
            ),
            SliverToBoxAdapter(
                child: SizedBox(
                    height:
                        _homeV2Enabled ? 16 : Dimensions.paddingSizeDefault)),

            SliverToBoxAdapter(
              child: Selector<FlashDealController, (bool, bool)>(
                selector: (_, megaDeal) => (
                  megaDeal.flashDeal != null,
                  megaDeal.flashDealList.isNotEmpty,
                ),
                builder: (context, flashState, child) {
                  final (bool hasDeal, bool hasProducts) = flashState;
                  if (!hasDeal) {
                    return const FlashDealShimmer();
                  }
                  if (!hasProducts) {
                    return const SizedBox.shrink();
                  }
                  return _wrapSection(
                    child: Column(children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: Dimensions.paddingSizeDefault),
                        child: Selector<FlashDealController, Duration?>(
                          selector: (_, megaDeal) => megaDeal.duration,
                          builder: (context, duration, _) => TitleRowWidget(
                            title: getTranslated('flash_deal', context),
                            eventDuration: duration,
                            onTap: () {
                              RouterHelper.getFlashDealScreenViewRoute();
                            },
                            isFlash: true,
                          ),
                        ),
                      ),
                      const SizedBox(height: Dimensions.paddingSizeSmall),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: Dimensions.paddingSizeDefault),
                        child: Text(
                          getTranslated(
                                  'hurry_up_the_offer_is_limited_grab_while_it_lasts',
                                  context) ??
                              '',
                          textAlign: TextAlign.center,
                          style: textRegular.copyWith(
                            color: Provider.of<ThemeController>(context,
                                        listen: false)
                                    .darkTheme
                                ? Theme.of(context).hintColor
                                : Theme.of(context).primaryColor,
                            fontSize: Dimensions.fontSizeDefault,
                          ),
                        ),
                      ),
                      const SizedBox(height: Dimensions.paddingSizeDefault),
                      const Padding(
                        padding: EdgeInsets.only(
                            bottom: Dimensions.paddingSizeDefault),
                        child: FlashDealsListWidget(),
                      ),
                    ]),
                  );
                },
              ),
            ),

            SliverToBoxAdapter(
              child: Selector<ProductController, FindWhatYouNeedModel?>(
                  selector: (_, productController) =>
                      productController.findWhatYouNeedModel,
                  builder: (context, findWhatYouNeedModel, _) {
                return findWhatYouNeedModel != null
                    ? (findWhatYouNeedModel.findWhatYouNeed != null &&
                            findWhatYouNeedModel.findWhatYouNeed!.isNotEmpty)
                        ? FadeSlideIn(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 16),
                                  TitleRowWidget(
                                      title: getTranslated(
                                          'find_what_you_need', context)),
                                  const SizedBox(
                                      height: Dimensions.paddingSizeSmall),
                                  const FindWhatYouNeedView(),
                                ]),
                          )
                        : const SizedBox()
                    : const FindWhatYouNeedShimmer();
              }),
            ),

            SliverToBoxAdapter(
              child: (Provider.of<AuthController>(context, listen: false)
                      .isLoggedIn())
                  ? Consumer<OrderController>(
                      builder: (context, orderProvider, _) {
                      return orderProvider.deliveredOrderModel != null
                          ? (orderProvider.deliveredOrderModel!.orders !=
                                      null &&
                                  orderProvider
                                      .deliveredOrderModel!.orders!.isNotEmpty)
                              ? const Padding(
                                  padding: EdgeInsets.symmetric(
                                      horizontal:
                                          Dimensions.paddingSizeDefault),
                                  child: OrderAgainView(),
                                )
                              : Consumer<BannerController>(
                                  builder: (context, bannerProvider, child) {
                                  return bannerProvider.sideBarBanner != null
                                      ? Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: Dimensions
                                                  .paddingSizeDefault),
                                          child: SingleBannersWidget(
                                              bannerModel:
                                                  bannerProvider.sideBarBanner,
                                              height: MediaQuery.of(context)
                                                      .size
                                                      .width *
                                                  1.2),
                                        )
                                      : const SizedBox();
                                })
                          : const OrderAgainShimmerShimmer();
                    })
                  : Consumer<BannerController>(
                      builder: (context, bannerProvider, child) {
                      return bannerProvider.sideBarBanner != null
                          ? Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: Dimensions.paddingSizeDefault),
                              child: SingleBannersWidget(
                                  bannerModel: bannerProvider.sideBarBanner,
                                  height:
                                      MediaQuery.of(context).size.width * 1.2),
                            )
                          : const SizedBox();
                    }),
            ),
            SliverToBoxAdapter(
                child: SizedBox(
                    height:
                        _homeV2Enabled ? 16 : Dimensions.paddingSizeDefault)),

            SliverToBoxAdapter(
              child: Consumer<FeaturedDealController>(
                builder: (context, featuredDealProvider, child) {
                  return featuredDealProvider.featuredDealProductList != null
                      ? featuredDealProvider.featuredDealProductList!.isNotEmpty
                          ? FadeSlideIn(child:                               Padding(
                                  padding: const EdgeInsets.only(
                                      bottom: Dimensions.paddingSizeDefault),
                                  child: Column(children: [
                                    Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                            0,
                                            Dimensions.paddingSizeDefault,
                                            0,
                                            Dimensions.paddingSizeDefault),
                                        child: TitleRowWidget(
                                            title:
                                                '${getTranslated('featured_deals', context)}',
                                            onTap: () {
                                              RouterHelper
                                                  .getFeaturedDealScreenViewRoute();
                                            })),
                                    const FeaturedDealsListWidget()
                                  ])))
                          : const SizedBox.shrink()
                      : const FindWhatYouNeedShimmer();
                },
              ),
            ),

            SliverToBoxAdapter(
              child: const ClearanceListWidget(),
            ),
            SliverToBoxAdapter(
                child: SizedBox(
                    height:
                        _homeV2Enabled ? 16 : Dimensions.paddingSizeDefault)),

            SliverToBoxAdapter(
              child: const FooterBannerSliderWidget(),
            ),
            SliverToBoxAdapter(
                child: SizedBox(
                    height:
                        _homeV2Enabled ? 16 : Dimensions.paddingSizeDefault)),

            SliverToBoxAdapter(
              child: const FeaturedProductWidget(),
            ),
            SliverToBoxAdapter(
                child: SizedBox(
                    height:
                        _homeV2Enabled ? 16 : Dimensions.paddingSizeDefault)),

            SliverToBoxAdapter(
              child: Consumer<BannerController>(
                  builder: (context, bannerProvider, child) {
                return bannerProvider.topSideBarBannerBottom != null
                    ? Padding(
                        padding: const EdgeInsets.only(
                            bottom: Dimensions.paddingSizeDefault,
                            left: Dimensions.bannerPadding,
                            right: Dimensions.bannerPadding),
                        child: SingleBannersWidget(
                            bannerModel: bannerProvider.topSideBarBannerBottom,
                            height: MediaQuery.of(context).size.width * 1.2))
                    : const SizedBox();
              }),
            ),
            SliverToBoxAdapter(
                child: SizedBox(
                    height:
                        _homeV2Enabled ? 16 : Dimensions.paddingSizeDefault)),

            SliverToBoxAdapter(
                child: Padding(
                    padding:
                        EdgeInsets.only(bottom: Dimensions.paddingSizeDefault),
                    child: RecommendedProductWidget(fromAsterTheme: true))),

            SliverToBoxAdapter(child: const LatestProductListWidget()),
            SliverToBoxAdapter(
                child: const SizedBox(height: Dimensions.paddingSizeDefault)),

            SliverToBoxAdapter(
              child: Consumer<BannerController>(
                  builder: (context, bannerProvider, child) {
                return bannerProvider.footerBannerList != null &&
                        bannerProvider.footerBannerList!.isNotEmpty
                    ? Padding(
                        padding: const EdgeInsets.only(
                            bottom: Dimensions.paddingSizeDefault,
                            left: Dimensions.paddingSizeDefault,
                            right: Dimensions.paddingSizeDefault),
                        child: SingleBannersWidget(
                            bannerModel: bannerProvider.footerBannerList![0],
                            height: MediaQuery.of(context).size.width * 0.5))
                    : const SizedBox();
              }),
            ),
            SliverToBoxAdapter(
                child: const SizedBox(height: Dimensions.paddingSizeDefault)),

            SliverToBoxAdapter(
              child: Selector<ProductController, ProductModel?>(
                selector: (ctx, productController) =>
                    productController.justForYouProductModel,
                builder: (context, justForYouProductModel, _) {
                  return (justForYouProductModel?.products?.isNotEmpty ?? false)
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TitleRowWidget(
                              title: getTranslated('just_for_you', context),
                              onTap: () {
                                RouterHelper.getViewAllProductScreenRoute(
                                    productType: ProductType.justForYou,
                                    action: RouteAction.push);
                              },
                            ),
                            const SizedBox(height: Dimensions.paddingSizeSmall),
                            JustForYouView(
                                productList: justForYouProductModel?.products),
                          ],
                        )
                      : const SizedBox();
                },
              ),
            ),
            SliverToBoxAdapter(
                child: const SizedBox(height: Dimensions.paddingSizeDefault)),

            const SliverToBoxAdapter(
              child: PartnerPharmaciesHomeSection(),
            ),

            SliverToBoxAdapter(
              child: Consumer<ShopController>(
                  builder: (context, moreStoreProvider, _) {
                return moreStoreProvider.moreStoreList.isNotEmpty
                    ? Column(children: [
                        TitleRowWidget(
                          title: getTranslated('more_store', context),
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => MoreStoreViewListView(
                                      title: getTranslated(
                                          'more_store', context)))),
                        ),
                        const SizedBox(height: Dimensions.paddingSizeSmall),
                        const MoreStoreView(isHome: true),
                        const SizedBox(height: Dimensions.paddingSizeDefault),
                      ])
                    : const SizedBox();
              }),
            ),
            SliverToBoxAdapter(
                child: const SizedBox(height: Dimensions.paddingSizeDefault)),

            const HomeCategoryProductWidget(isHomePage: true),
            SliverToBoxAdapter(
                child: const SizedBox(height: Dimensions.paddingSizeDefault)),

            SliverToBoxAdapter(
              child: Consumer<BannerController>(
                  builder: (context, footerBannerProvider, child) {
                return footerBannerProvider.mainSectionBanner != null
                    ? SingleBannersWidget(
                        bannerModel: footerBannerProvider.mainSectionBanner,
                        height: MediaQuery.of(context).size.width / 4,
                      )
                    : const SizedBox();
              }),
            ),

            SliverPersistentHeader(
                pinned: true,
                delegate: SliverDelegate(
                  height: _homeV2Enabled ? 64 : 70,
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: Container(
                      margin: _homeV2Enabled
                          ? const EdgeInsets.symmetric(
                              horizontal: Dimensions.paddingSizeDefault)
                          : EdgeInsets.zero,
                      decoration: _homeV2Enabled
                          ? BoxDecoration(
                              color: Theme.of(context).cardColor,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                  color: AppPalette.glassBorder(context)),
                              boxShadow: AppPalette.softShadow(context),
                            )
                          : null,
                      child: const ProductPopupFilterWidget(),
                    ),
                  ),
                )),

            HomeProductListWidget(scrollController: _scrollController),
            if (_homeV2Enabled)
              const SliverToBoxAdapter(child: HomeV2SectionGap(size: 110)),
          ]),
        ),
      ),
    );
  }
}

class SliverDelegate extends SliverPersistentHeaderDelegate {
  Widget child;
  double height;
  SliverDelegate({required this.child, this.height = 70});

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return child;
  }

  @override
  double get maxExtent => height;

  @override
  double get minExtent => height;

  @override
  bool shouldRebuild(SliverDelegate oldDelegate) {
    return oldDelegate.maxExtent != height ||
        oldDelegate.minExtent != height ||
        child != oldDelegate.child;
  }
}
