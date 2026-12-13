import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:kk_thotix_m3aak/common/basewidget/custom_app_bar_widget.dart';
import 'package:kk_thotix_m3aak/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:kk_thotix_m3aak/common/glass/glass_widgets.dart';
import 'package:kk_thotix_m3aak/features/zone/controllers/zone_controller.dart';
import 'package:kk_thotix_m3aak/features/zone/domain/models/zone_model.dart';
import 'package:kk_thotix_m3aak/features/zone/widgets/zone_cart_conflict_dialog.dart';
import 'package:kk_thotix_m3aak/helper/route_healper.dart';
import 'package:kk_thotix_m3aak/localization/controllers/localization_controller.dart';
import 'package:kk_thotix_m3aak/localization/language_constrants.dart';
import 'package:kk_thotix_m3aak/theme/app_palette.dart';
import 'package:kk_thotix_m3aak/utill/custom_themes.dart';
import 'package:kk_thotix_m3aak/utill/dimensions.dart';
import 'package:kk_thotix_m3aak/utill/images.dart';
import 'package:provider/provider.dart';

class SelectZoneScreen extends StatefulWidget {
  final bool isInitialSelection;

  const SelectZoneScreen({
    super.key,
    this.isInitialSelection = false,
  });

  @override
  State<SelectZoneScreen> createState() => _SelectZoneScreenState();
}

class _SelectZoneScreenState extends State<SelectZoneScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedGov = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ZoneController zoneController =
          Provider.of<ZoneController>(context, listen: false);
      zoneController.fetchZones(force: zoneController.zones.isEmpty);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _isArabic(BuildContext context) {
    try {
      return Provider.of<LocalizationController>(context, listen: false)
              .locale
              .languageCode ==
          'ar';
    } catch (_) {
      return Directionality.of(context) == TextDirection.rtl;
    }
  }

  Future<void> _onSelectZone(ZoneModel zone) async {
    final ZoneController zoneController =
        Provider.of<ZoneController>(context, listen: false);
    final bool isArabic = _isArabic(context);

    // If user is switching away from an existing zone, enforce cart conflict guard.
    ZoneSelectionResult result = await zoneController.selectZone(
      zone,
      context: context,
    );

    if (!mounted) return;

    if (result.requiresCartClearConfirmation) {
      final bool? confirmed = await showZoneCartConflictDialog(
        context,
        targetZone: result.targetZone ?? zone,
        currentZone: zoneController.selectedZone,
        incompatibleItemsCount: result.incompatibleItemsCount,
        incompatibleItems: result.incompatibleItems,
      );
      if (!mounted || confirmed != true) return;

      result = await zoneController.selectZone(
        zone,
        clearCartIfIncompatible: true,
        context: context,
      );
      if (!mounted) return;
    }

    if (result.success) {
      final ZoneModel finalZone = result.targetZone ?? zone;
      final String prefix = getTranslated('zone_switched_to', context) ??
          (isArabic ? 'تم تغيير منطقة التوصيل إلى' : 'Delivery zone switched to');
      showCustomSnackBar(
        '$prefix ${finalZone.localizedName(isArabic)}',
        context,
        isError: false,
      );

      if (widget.isInitialSelection) {
        RouterHelper.getDashboardRoute(
          action: RouteAction.pushNamedAndRemoveUntil,
        );
      } else if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop(true);
      } else {
        RouterHelper.getDashboardRoute(
          action: RouteAction.pushNamedAndRemoveUntil,
        );
      }
    } else if (result.errorMessage != null && result.errorMessage!.isNotEmpty) {
      showCustomSnackBar(result.errorMessage, context, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isArabic = _isArabic(context);
    final Color ink = Theme.of(context).textTheme.bodyLarge?.color ??
        AppPalette.lightInk;
    final Color hint = Theme.of(context).hintColor;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: widget.isInitialSelection
          ? null
          : CustomAppBar(
              title: getTranslated('delivery_zone', context) ??
                  (isArabic ? 'منطقة التوصيل' : 'Delivery Zone'),
            ),
      body: PharmacyBackground(
        child: SafeArea(
          child: Consumer<ZoneController>(
            builder: (BuildContext context, ZoneController zoneController, _) {
              final String otherLabel = getTranslated('other_areas', context) ??
                  (isArabic ? 'مناطق أخرى' : 'Other Areas');
              final Map<String, List<ZoneModel>> allGrouped =
                  zoneController.groupedZones(
                isArabic: isArabic,
                query: '',
                otherLabel: otherLabel,
              );
              if (_selectedGov.isNotEmpty &&
                  !allGrouped.containsKey(_selectedGov)) {
                _selectedGov = '';
              }
              final Map<String, List<ZoneModel>> rawGrouped =
                  zoneController.groupedZones(
                isArabic: isArabic,
                query: _searchQuery,
                otherLabel: otherLabel,
              );
              final Map<String, List<ZoneModel>> grouped = _selectedGov.isEmpty
                  ? rawGrouped
                  : <String, List<ZoneModel>>{
                      if (rawGrouped.containsKey(_selectedGov))
                        _selectedGov: rawGrouped[_selectedGov]!,
                    };

              return RefreshIndicator(
                onRefresh: () => zoneController.fetchZones(force: true),
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  slivers: <Widget>[
                    // Initial onboarding-style brand header
                    if (widget.isInitialSelection)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                          child: Column(
                            children: <Widget>[
                              FadeSlideIn(
                                child: Container(
                                  width: 72,
                                  height: 72,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(22),
                                    boxShadow: AppPalette.softShadow(context),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(22),
                                    child: Image.asset(
                                      Images.pharmacyIcon,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                getTranslated('select_delivery_zone', context) ??
                                    (isArabic
                                        ? 'اختر منطقة التوصيل'
                                        : 'Select Delivery Zone'),
                                textAlign: TextAlign.center,
                                style: textBold.copyWith(
                                  fontSize: Dimensions.fontSizeOverLarge,
                                  color: ink,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                getTranslated(
                                        'select_delivery_zone_subtitle',
                                        context) ??
                                    (isArabic
                                        ? 'اختر منطقتك لعرض الصيدليات والأدوية المتوفرة والتوصيل السريع'
                                        : 'Choose your area to browse available pharmacies, medicines & fast delivery'),
                                textAlign: TextAlign.center,
                                style: textRegular.copyWith(
                                  fontSize: Dimensions.fontSizeDefault,
                                  color: hint,
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                    // Prominent GPS Auto-Detect Hero Card
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                        child: _GpsDetectCard(
                          zoneController: zoneController,
                          isArabic: isArabic,
                          onSelectZone: _onSelectZone,
                        ),
                      ),
                    ),

                    // Instant Search Box
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                        child: GlassContainer(
                          blur: false,
                          radius: 18,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          child: TextField(
                            controller: _searchController,
                            onChanged: (String v) =>
                                setState(() => _searchQuery = v),
                            decoration: InputDecoration(
                              border: InputBorder.none,
                              prefixIcon: Icon(
                                Icons.search_rounded,
                                color: AppPalette.brandInk(context),
                              ),
                              suffixIcon: _searchQuery.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.close_rounded,
                                          size: 18),
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() => _searchQuery = '');
                                      },
                                    )
                                  : null,
                              hintText:
                                  getTranslated('search_zone_hint', context) ??
                                      (isArabic
                                          ? 'ابحث عن المنطقة أو المحافظة...'
                                          : 'Search zone or governorate...'),
                              hintStyle: textRegular.copyWith(
                                color: hint,
                                fontSize: Dimensions.fontSizeDefault,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Governorate Quick-Filter Chips
                    if (allGrouped.length > 1)
                      SliverToBoxAdapter(
                        child: SizedBox(
                          height: 44,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                            children: <Widget>[
                              _GovFilterChip(
                                label: getTranslated(
                                        'all_governorates', context) ??
                                    (isArabic ? 'كل المناطق' : 'All Areas'),
                                count: zoneController.activeZones.length,
                                selected: _selectedGov.isEmpty,
                                onTap: () =>
                                    setState(() => _selectedGov = ''),
                              ),
                              for (final MapEntry<String, List<ZoneModel>> entry
                                  in allGrouped.entries) ...<Widget>[
                                const SizedBox(width: 8),
                                _GovFilterChip(
                                  label: entry.key,
                                  count: entry.value.length,
                                  selected: _selectedGov == entry.key,
                                  onTap: () =>
                                      setState(() => _selectedGov = entry.key),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),

                    // Loading / Error / Empty / Grouped Zone Cards
                    if (zoneController.isLoadingZones &&
                        zoneController.zones.isEmpty)
                      const SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (grouped.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Icon(
                                  Icons.location_searching_rounded,
                                  size: 48,
                                  color: hint.withValues(alpha: .55),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  zoneController.zones.isEmpty
                                      ? (getTranslated(
                                              'no_zones_available', context) ??
                                          (isArabic
                                              ? 'لا توجد مناطق متاحة حالياً'
                                              : 'No zones available right now'))
                                      : (getTranslated(
                                              'no_zones_found', context) ??
                                          (isArabic
                                              ? 'لم يتم العثور على مناطق مطابقة'
                                              : 'No matching zones found')),
                                  textAlign: TextAlign.center,
                                  style: textMedium.copyWith(
                                    color: hint,
                                    fontSize: Dimensions.fontSizeDefault,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                ElevatedButton.icon(
                                  onPressed: () =>
                                      zoneController.fetchZones(force: true),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppPalette.primary,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  icon: const Icon(Icons.refresh_rounded,
                                      size: 18),
                                  label: Text(
                                    getTranslated('retry', context) ??
                                        (isArabic ? 'إعادة المحاولة' : 'Retry'),
                                  ),
                                ),
                                if (widget.isInitialSelection &&
                                    zoneController.zones.isEmpty) ...<Widget>[
                                  const SizedBox(height: 10),
                                  TextButton(
                                    onPressed: () =>
                                        RouterHelper.getDashboardRoute(
                                      action: RouteAction.pushReplacement,
                                    ),
                                    child: Text(
                                      isArabic
                                          ? 'المتابعة مؤقتاً بالمنطقة الافتراضية'
                                          : 'Continue with default zone for now',
                                      style: textMedium.copyWith(
                                        color: AppPalette.primary,
                                        fontSize: Dimensions.fontSizeSmall,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (BuildContext context, int groupIdx) {
                              final String governorate =
                                  grouped.keys.elementAt(groupIdx);
                              final List<ZoneModel> groupZones =
                                  grouped[governorate]!;
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                        4, 10, 4, 8),
                                    child: Row(
                                      children: <Widget>[
                                        Container(
                                          width: 4,
                                          height: 16,
                                          margin:
                                              const EdgeInsetsDirectional.only(
                                            end: 8,
                                          ),
                                          decoration: BoxDecoration(
                                            gradient: AppPalette.brandGradient,
                                            borderRadius:
                                                BorderRadius.circular(4),
                                          ),
                                        ),
                                        Expanded(
                                          child: Text(
                                            governorate,
                                            style: textBold.copyWith(
                                              fontSize:
                                                  Dimensions.fontSizeLarge,
                                              color: ink,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppPalette.tint(context),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            '${groupZones.length}',
                                            style: textBold.copyWith(
                                              fontSize:
                                                  Dimensions.fontSizeExtraSmall,
                                              color:
                                                  AppPalette.brandInk(context),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  for (final ZoneModel zone in groupZones)
                                    Padding(
                                      padding:
                                          const EdgeInsets.only(bottom: 10),
                                      child: _ZoneListCard(
                                        zone: zone,
                                        isArabic: isArabic,
                                        isSelected:
                                            zoneController.selectedZone?.id ==
                                                zone.id,
                                        disabled: zoneController.isSelecting,
                                        onTap: () => _onSelectZone(zone),
                                      ),
                                    ),
                                ],
                              );
                            },
                            childCount: grouped.length,
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _GpsDetectCard extends StatelessWidget {
  final ZoneController zoneController;
  final bool isArabic;
  final ValueChanged<ZoneModel> onSelectZone;

  const _GpsDetectCard({
    required this.zoneController,
    required this.isArabic,
    required this.onSelectZone,
  });

  @override
  Widget build(BuildContext context) {
    final GpsDetectStatus status = zoneController.gpsStatus;
    final ZoneDetectResponse? detectResp = zoneController.lastDetectResponse;
    final Color ink = Theme.of(context).textTheme.bodyLarge?.color ??
        AppPalette.lightInk;
    final Color hint = Theme.of(context).hintColor;

    return Column(
      children: <Widget>[
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: AppPalette.brandGradient,
            borderRadius: BorderRadius.circular(24),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: AppPalette.primaryDeep.withValues(alpha: .28),
                blurRadius: 22,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .16),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.gps_fixed_rounded,
                      color: AppPalette.secondary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          getTranslated('detect_my_location_gps', context) ??
                              (isArabic
                                  ? 'تحديد موقعي تلقائياً (GPS)'
                                  : 'Detect My Location (GPS)'),
                          style: textBold.copyWith(
                            color: Colors.white,
                            fontSize: Dimensions.fontSizeLarge,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          getTranslated('gps_detect_subtitle', context) ??
                              (isArabic
                                  ? 'نحدد أقرب فرع وصيدليات منطقتك تلقائياً'
                                  : 'Find your nearest branch & pharmacies automatically'),
                          style: textRegular.copyWith(
                            color: Colors.white.withValues(alpha: .82),
                            fontSize: Dimensions.fontSizeSmall,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: zoneController.isDetecting ||
                          zoneController.isSelecting
                      ? null
                      : () => zoneController.detectZoneByGps(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppPalette.primaryDeep,
                    disabledBackgroundColor:
                        Colors.white.withValues(alpha: .85),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 13,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: zoneController.isDetecting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: AppPalette.primary,
                          ),
                        )
                      : const Icon(Icons.my_location_rounded, size: 20),
                  label: Text(
                    zoneController.isDetecting
                        ? (getTranslated('detecting_your_location', context) ??
                            (isArabic
                                ? 'جارٍ تحديد موقعك...'
                                : 'Detecting your location...'))
                        : (getTranslated('detect_my_location_gps', context) ??
                            (isArabic
                                ? 'تحديد موقعي تلقائياً (GPS)'
                                : 'Detect My Location (GPS)')),
                    style: textBold.copyWith(
                      fontSize: Dimensions.fontSizeDefault,
                      color: AppPalette.primaryDeep,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Covered Result Card
        if (status == GpsDetectStatus.covered && detectResp?.zone != null) ...<Widget>[
          const SizedBox(height: 12),
          _DetectedZoneResultCard(
            zone: detectResp!.zone!,
            isArabic: isArabic,
            disabled: zoneController.isSelecting,
            onContinue: () => onSelectZone(detectResp.zone!),
          ),
        ],

        // Uncovered Area Card + Nearest Available Zones
        if (status == GpsDetectStatus.uncovered && detectResp != null) ...<Widget>[
          const SizedBox(height: 12),
          GlassContainer(
            blur: false,
            radius: 22,
            padding: const EdgeInsets.all(16),
            borderColor: AppPalette.warning.withValues(alpha: .45),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppPalette.warning.withValues(alpha: .16),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.location_off_rounded,
                        color: AppPalette.warning,
                        size: 21,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            getTranslated('area_not_covered_yet', context) ??
                                (isArabic
                                    ? 'منطقتك غير مغطاة حالياً'
                                    : 'Your area is not covered yet'),
                            style: textBold.copyWith(
                              fontSize: Dimensions.fontSizeDefault,
                              color: ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            getTranslated(
                                    'area_not_covered_subtitle', context) ??
                                (isArabic
                                    ? 'يمكنك اختيار أقرب منطقة متاحة للتصفح والطلب'
                                    : 'You can browse and order from the nearest available zone below'),
                            style: textRegular.copyWith(
                              fontSize: Dimensions.fontSizeSmall,
                              color: hint,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (detectResp.nearestZones.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 12),
                  Text(
                    getTranslated('nearest_available_zones', context) ??
                        (isArabic
                            ? 'أقرب المناطق المتاحة'
                            : 'Nearest Available Zones'),
                    style: textBold.copyWith(
                      fontSize: Dimensions.fontSizeSmall,
                      color: AppPalette.brandInk(context),
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final ZoneModel near in detectResp.nearestZones)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: InkWell(
                        onTap: zoneController.isSelecting
                            ? null
                            : () => onSelectZone(near),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppPalette.tint(context),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: <Widget>[
                              const Icon(
                                Icons.near_me_rounded,
                                size: 18,
                                color: AppPalette.primary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      near.localizedName(isArabic),
                                      style: textBold.copyWith(
                                        fontSize: Dimensions.fontSizeDefault,
                                        color: ink,
                                      ),
                                    ),
                                    if (near.distanceKm != null)
                                      Text(
                                        '${near.distanceKm!.toStringAsFixed(1)} ${getTranslated('km_away', context) ?? (isArabic ? 'كم' : 'km')}',
                                        style: textRegular.copyWith(
                                          fontSize:
                                              Dimensions.fontSizeExtraSmall,
                                          color: hint,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              Text(
                                getTranslated('browse_this_zone', context) ??
                                    (isArabic ? 'تصفح' : 'Browse'),
                                style: textBold.copyWith(
                                  fontSize: Dimensions.fontSizeSmall,
                                  color: AppPalette.brandInk(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],

        // GPS Service Disabled / Permission Denied notice
        if (status == GpsDetectStatus.serviceDisabled ||
            status == GpsDetectStatus.permissionDenied ||
            status == GpsDetectStatus.permissionDeniedForever) ...<Widget>[
          const SizedBox(height: 10),
          GlassContainer(
            blur: false,
            radius: 18,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: <Widget>[
                const Icon(
                  Icons.info_outline_rounded,
                  color: AppPalette.warning,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    status == GpsDetectStatus.serviceDisabled
                        ? (getTranslated('gps_disabled_message', context) ??
                            (isArabic
                                ? 'خدمة الموقع (GPS) غير مفعلة. يمكنك تفعيلها أو اختيار منطقتك يدوياً.'
                                : 'Location service (GPS) is disabled. Enable it or select manually.'))
                        : (getTranslated(
                                'gps_permission_denied_message', context) ??
                            (isArabic
                                ? 'لم يتم السماح بالوصول للموقع. يمكنك اختيار منطقتك يدوياً من القائمة.'
                                : 'Location permission denied. Select your zone manually below.')),
                    style: textRegular.copyWith(
                      fontSize: Dimensions.fontSizeSmall,
                      color: ink,
                    ),
                  ),
                ),
                if (status == GpsDetectStatus.serviceDisabled ||
                    status == GpsDetectStatus.permissionDeniedForever)
                  TextButton(
                    onPressed: () {
                      if (status == GpsDetectStatus.serviceDisabled) {
                        Geolocator.openLocationSettings();
                      } else {
                        Geolocator.openAppSettings();
                      }
                    },
                    child: Text(
                      getTranslated('open_settings', context) ??
                          (isArabic ? 'الإعدادات' : 'Settings'),
                      style: textBold.copyWith(
                        fontSize: Dimensions.fontSizeSmall,
                        color: AppPalette.brandInk(context),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _DetectedZoneResultCard extends StatelessWidget {
  final ZoneModel zone;
  final bool isArabic;
  final bool disabled;
  final VoidCallback onContinue;

  const _DetectedZoneResultCard({
    required this.zone,
    required this.isArabic,
    required this.disabled,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    final Color ink = Theme.of(context).textTheme.bodyLarge?.color ??
        AppPalette.lightInk;
    final Color hint = Theme.of(context).hintColor;
    final String gov = zone.localizedGovernorate(isArabic);
    final String? phone = zone.contact?.effectivePhone;
    final String? hours = zone.localizedWorkingHours(isArabic);

    return GlassContainer(
      blur: false,
      radius: 22,
      padding: const EdgeInsets.all(16),
      borderColor: AppPalette.success.withValues(alpha: .45),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppPalette.success.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 15,
                      color: AppPalette.success,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      getTranslated('zone_detected_successfully', context) ??
                          (isArabic
                              ? 'تم تحديد منطقتك بنجاح'
                              : 'Your zone was detected'),
                      style: textBold.copyWith(
                        fontSize: Dimensions.fontSizeExtraSmall,
                        color: AppPalette.success,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            zone.localizedName(isArabic),
            style: textBold.copyWith(
              fontSize: Dimensions.fontSizeExtraLarge,
              color: ink,
            ),
          ),
          if (gov.isNotEmpty) ...<Widget>[
            const SizedBox(height: 2),
            Text(
              gov,
              style: textMedium.copyWith(
                fontSize: Dimensions.fontSizeSmall,
                color: hint,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: <Widget>[
              _MetaChip(
                icon: Icons.local_pharmacy_rounded,
                color: AppPalette.success,
                text: zone.localizedPharmaciesLabel(isArabic),
                tinted: true,
              ),
              if (phone != null && phone.isNotEmpty)
                _MetaChip(
                  icon: Icons.call_rounded,
                  color: AppPalette.primary,
                  text: phone,
                  forceLtr: true,
                ),
              if (hours != null && hours.isNotEmpty)
                _MetaChip(
                  icon: Icons.schedule_rounded,
                  color: AppPalette.info,
                  text: hours,
                ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: disabled ? null : onContinue,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppPalette.success,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
              child: Text(
                getTranslated('continue_with_zone', context) ??
                    (isArabic ? 'متابعة بهذه المنطقة' : 'Continue with this zone'),
                style: textBold.copyWith(
                  color: Colors.white,
                  fontSize: Dimensions.fontSizeDefault,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ZoneListCard extends StatelessWidget {
  final ZoneModel zone;
  final bool isArabic;
  final bool isSelected;
  final bool disabled;
  final VoidCallback onTap;

  const _ZoneListCard({
    required this.zone,
    required this.isArabic,
    required this.isSelected,
    required this.disabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color ink = Theme.of(context).textTheme.bodyLarge?.color ??
        AppPalette.lightInk;
    final Color hint = Theme.of(context).hintColor;
    final String gov = zone.localizedGovernorate(isArabic);
    final String? hours = zone.localizedWorkingHours(isArabic);
    final String? phone = zone.contact?.effectivePhone;

    return PressableScale(
      onTap: disabled ? null : onTap,
      child: GlassContainer(
        blur: false,
        radius: 20,
        padding: const EdgeInsets.all(14),
        borderColor: isSelected ? AppPalette.primary : null,
        color: isSelected
            ? AppPalette.primary
                .withValues(alpha: AppPalette.isDark(context) ? .25 : .08)
            : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    gradient: isSelected ? AppPalette.brandGradient : null,
                    color: isSelected ? null : AppPalette.tint(context),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Icon(
                    isSelected
                        ? Icons.location_on_rounded
                        : Icons.location_city_rounded,
                    size: 23,
                    color: isSelected
                        ? AppPalette.secondary
                        : AppPalette.brandInk(context),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        zone.localizedName(isArabic),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textBold.copyWith(
                          fontSize: Dimensions.fontSizeLarge - 1,
                          color: ink,
                        ),
                      ),
                      if (gov.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 2),
                        Text(
                          gov,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textMedium.copyWith(
                            fontSize: Dimensions.fontSizeExtraSmall + 1,
                            color: hint,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (isSelected)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      gradient: AppPalette.brandGradient,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 13,
                          color: AppPalette.secondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          getTranslated('current_zone', context) ??
                              (isArabic ? 'منطقتك' : 'Current'),
                          style: textBold.copyWith(
                            fontSize: 10.5,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: hint.withValues(alpha: .40),
                        width: 1.8,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Divider(
              height: 1,
              color: AppPalette.glassBorder(context).withValues(alpha: .75),
            ),
            const SizedBox(height: 9),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: <Widget>[
                _MetaChip(
                  icon: Icons.local_pharmacy_rounded,
                  color: AppPalette.success,
                  text: zone.localizedPharmaciesLabel(isArabic),
                  tinted: true,
                ),
                if (hours != null && hours.isNotEmpty)
                  _MetaChip(
                    icon: Icons.schedule_rounded,
                    color: hint,
                    text: hours,
                  ),
                if (phone != null && phone.isNotEmpty)
                  _MetaChip(
                    icon: Icons.call_rounded,
                    color: AppPalette.brandInk(context),
                    text: phone,
                    forceLtr: true,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _GovFilterChip extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  const _GovFilterChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          gradient: selected ? AppPalette.brandGradient : null,
          color: selected ? null : Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? AppPalette.primary
                : AppPalette.glassBorder(context),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              label,
              style: textBold.copyWith(
                fontSize: Dimensions.fontSizeSmall,
                color: selected ? Colors.white : AppPalette.brandInk(context),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: selected
                    ? Colors.white.withValues(alpha: .22)
                    : AppPalette.primary.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: textBold.copyWith(
                  fontSize: 10.5,
                  color:
                      selected ? Colors.white : AppPalette.brandInk(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;
  final bool forceLtr;
  final bool tinted;

  const _MetaChip({
    required this.icon,
    required this.color,
    required this.text,
    this.forceLtr = false,
    this.tinted = false,
  });

  @override
  Widget build(BuildContext context) {
    final Widget label = Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: (tinted ? textBold : textMedium).copyWith(
        fontSize: Dimensions.fontSizeExtraSmall + 0.5,
        color: tinted ? color : Theme.of(context).hintColor,
      ),
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: tinted
            ? color.withValues(alpha: .12)
            : AppPalette.tint(context),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: forceLtr
                ? Directionality(textDirection: TextDirection.ltr, child: label)
                : label,
          ),
        ],
      ),
    );
  }
}
