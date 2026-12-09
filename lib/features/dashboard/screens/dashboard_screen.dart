import 'package:flutter/material.dart';
import 'package:kk_thotix_m3aak/common/glass/glass_widgets.dart';
import 'package:kk_thotix_m3aak/features/auth/controllers/auth_controller.dart';
import 'package:kk_thotix_m3aak/features/cart/controllers/cart_controller.dart';
import 'package:kk_thotix_m3aak/features/cart/screens/cart_screen.dart';
import 'package:kk_thotix_m3aak/features/category/screens/category_screen.dart';
import 'package:kk_thotix_m3aak/features/chat/controllers/chat_controller.dart';
import 'package:kk_thotix_m3aak/features/dashboard/models/navigation_model.dart';
import 'package:kk_thotix_m3aak/features/dashboard/widgets/app_exit_card_widget.dart';
import 'package:kk_thotix_m3aak/features/dashboard/widgets/dashboard_menu_widget.dart';
import 'package:kk_thotix_m3aak/features/deal/controllers/flash_deal_controller.dart';
import 'package:kk_thotix_m3aak/features/home/screens/aster_theme_home_screen.dart';
import 'package:kk_thotix_m3aak/features/home/screens/fashion_theme_home_screen.dart';
import 'package:kk_thotix_m3aak/features/home/screens/home_screens.dart';
import 'package:kk_thotix_m3aak/features/more/screens/more_screen_view.dart';
import 'package:kk_thotix_m3aak/features/order/screens/order_screen.dart';
import 'package:kk_thotix_m3aak/features/restock/controllers/restock_controller.dart';
import 'package:kk_thotix_m3aak/features/splash/controllers/splash_controller.dart';
import 'package:kk_thotix_m3aak/features/wishlist/controllers/wishlist_controller.dart';
import 'package:kk_thotix_m3aak/helper/network_info.dart';
import 'package:kk_thotix_m3aak/main.dart';
import 'package:kk_thotix_m3aak/theme/app_palette.dart';
import 'package:kk_thotix_m3aak/utill/images.dart';
import 'package:provider/provider.dart';

class DashBoardScreen extends StatefulWidget {
  final int? pageIndex;
  const DashBoardScreen({super.key, required this.pageIndex});
  @override
  DashBoardScreenState createState() => DashBoardScreenState();
}

class DashBoardScreenState extends State<DashBoardScreen> {
  int _pageIndex = 0;
  late List<NavigationModel> _screens;
  late List<bool> _initializedTabs;
  final GlobalKey<ScaffoldMessengerState> _scaffoldKey = GlobalKey();
  final PageStorageBucket bucket = PageStorageBucket();

  bool singleVendor = false;

  @override
  void initState() {
    super.initState();

    final SplashController splashController =
        Provider.of<SplashController>(context, listen: false);
    final bool isLoggedIn =
        Provider.of<AuthController>(context, listen: false).isLoggedIn();

    Provider.of<FlashDealController>(context, listen: false)
        .getFlashDealList(true, true);

    if (isLoggedIn) {
      Provider.of<CartController>(context, listen: false).mergeGuestCart();
      Provider.of<WishListController>(context, listen: false).getWishList();
    }

    singleVendor = splashController.configModel?.businessMode == "single";

    if (widget.pageIndex != null) {
      _pageIndex = widget.pageIndex!;
    }

    final String? activeTheme = splashController.configModel?.activeTheme;
    if (activeTheme == "default") {
      HomePage.loadData(false);
    } else if (activeTheme == "theme_aster") {
      AsterThemeHomeScreen.loadData(false);
    } else {
      FashionThemeHomePage.loadData(false);
    }

    _screens = [
      NavigationModel(
        name: 'home',
        icon: Images.homeImage,
        screen: (activeTheme == "default")
            ? const HomePage()
            : (activeTheme == "theme_aster")
                ? const AsterThemeHomeScreen()
                : const FashionThemeHomePage(),
      ),
      NavigationModel(
        name: 'CATEGORY',
        icon: Images.category,
        screen: const CategoryScreen(showBackButton: false),
      ),
      NavigationModel(
        name: 'cart',
        icon: Images.cartArrowDownImage,
        screen: const CartScreen(showBackButton: false, fromDashboard: true),
        showCartIcon: true,
      ),
      NavigationModel(
        name: 'orders',
        icon: Images.shoppingImage,
        screen: const OrderScreen(isBacButtonExist: false, fromDashboard: true),
      ),
      NavigationModel(
        name: 'more',
        icon: Images.moreImage,
        screen: const MoreScreen(),
      ),
    ];

    if (_pageIndex < 0 || _pageIndex >= _screens.length) {
      debugPrint(
        'Invalid pageIndex: $_pageIndex, screens length: ${_screens.length}',
      );
      _pageIndex = 0;
    }

    _initializedTabs = List<bool>.generate(
      _screens.length,
      (int i) => i == _pageIndex,
    );

    NetworkInfo.checkConnectivity(context);

    // Defer non-Home background calls so above-the-fold Home content loads first.
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (!mounted) return;
      splashController.getBusinessPagesList('default');
      splashController.getBusinessPagesList('pages');
      if (isLoggedIn) {
        Provider.of<ChatController>(context, listen: false)
            .getChatList(1, reload: false, userType: 0);
        Provider.of<ChatController>(context, listen: false)
            .getChatList(1, reload: false, userType: 1);
        Provider.of<RestockController>(context, listen: false)
            .getRestockProductList(1, getAll: true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final int safeIndex =
        (_pageIndex >= 0 && _pageIndex < _screens.length) ? _pageIndex : 0;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (_pageIndex != 0) {
          _setPage(0);
          return;
        } else {
          await Future.delayed(const Duration(milliseconds: 150));
          if (context.mounted) {
            if (!Navigator.of(context).canPop()) {
              showModalBottomSheet(
                backgroundColor: Colors.transparent,
                context: Get.context!,
                builder: (_) => const AppExitCard(),
              );
            }
          }
        }
      },
      child: Scaffold(
        key: _scaffoldKey,
        extendBody: true,
        body: PageStorage(
          bucket: bucket,
          child: IndexedStack(
            index: safeIndex,
            children: List<Widget>.generate(_screens.length, (int i) {
              if (!_initializedTabs[i]) {
                return const SizedBox.shrink();
              }
              return _screens[i].screen;
            }),
          ),
        ),
        bottomNavigationBar: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          child: GlassContainer(
            blur: false,
            height: 74,
            radius: 28,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            color: AppPalette.isDark(context)
                ? const Color(0xF20E2328)
                : Colors.white.withValues(alpha: .95),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: _getBottomWidget(singleVendor),
            ),
          ),
        ),
      ),
    );
  }

  void _setPage(int pageIndex) {
    if (pageIndex < 0 || pageIndex >= _screens.length) return;
    setState(() {
      _pageIndex = pageIndex;
      _initializedTabs[pageIndex] = true;
    });
  }

  List<Widget> _getBottomWidget(bool isSingleVendor) {
    final List<Widget> list = [];
    for (int index = 0; index < _screens.length; index++) {
      list.add(
        Expanded(
          child: CustomMenuWidget(
            isSelected: _pageIndex == index,
            name: _screens[index].name,
            icon: _screens[index].icon,
            showCartCount: _screens[index].showCartIcon ?? false,
            onTap: () => _setPage(index),
          ),
        ),
      );
    }
    return list;
  }
}
