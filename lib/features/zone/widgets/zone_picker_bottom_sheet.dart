import 'package:flutter/material.dart';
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
import 'package:provider/provider.dart';

/// Opens the fast delivery-zone switcher bottom sheet.
Future<bool?> showZonePickerBottomSheet(BuildContext context) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const ZonePickerBottomSheet(),
  );
}

class ZonePickerBottomSheet extends StatefulWidget {
  const ZonePickerBottomSheet({super.key});

  @override
  State<ZonePickerBottomSheet> createState() => _ZonePickerBottomSheetState();
}

class _ZonePickerBottomSheetState extends State<ZonePickerBottomSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String _selectedGov = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ZoneController zoneController =
          Provider.of<ZoneController>(context, listen: false);
      if (zoneController.zones.isEmpty) {
        zoneController.fetchZones();
      }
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

  Future<void> _handleSelectZone(ZoneModel zone) async {
    final ZoneController zoneController =
        Provider.of<ZoneController>(context, listen: false);
    final bool isArabic = _isArabic(context);

    if (zoneController.selectedZone?.id == zone.id) {
      if (mounted) Navigator.of(context).pop(false);
      return;
    }

    ZoneSelectionResult result =
        await zoneController.selectZone(zone, context: context);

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
      final String switchedPrefix =
          getTranslated('zone_switched_to', context) ??
              (isArabic ? 'تم تغيير منطقة التوصيل إلى' : 'Switched to');
      showCustomSnackBar(
        '$switchedPrefix ${(result.targetZone ?? zone).localizedName(isArabic)}',
        context,
        isError: false,
      );
      Navigator.of(context).pop(true);
    } else if (result.errorMessage != null && result.errorMessage!.isNotEmpty) {
      showCustomSnackBar(result.errorMessage, context, isError: true);
    }
  }

  Future<void> _handleDetectGps() async {
    final ZoneController zoneController =
        Provider.of<ZoneController>(context, listen: false);
    final ZoneDetectResponse? resp = await zoneController.detectZoneByGps();
    if (!mounted) return;
    if (resp != null && resp.covered && resp.zone != null) {
      await _handleSelectZone(resp.zone!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isArabic = _isArabic(context);
    final Color ink = Theme.of(context).textTheme.bodyLarge?.color ??
        AppPalette.lightInk;
    final Color hint = Theme.of(context).hintColor;
    final double maxHeight = MediaQuery.of(context).size.height * 0.80;

    return Consumer<ZoneController>(
      builder: (BuildContext context, ZoneController zoneController, _) {
        final String otherLabel = getTranslated('other_areas', context) ??
            (isArabic ? 'مناطق أخرى' : 'Other Areas');
        final List<ZoneModel> allActive = zoneController.activeZones;
        final Map<String, int> govCounts = <String, int>{};
        for (final ZoneModel z in allActive) {
          final String g = z.localizedGovernorate(isArabic).trim();
          final String key = g.isEmpty ? otherLabel : g;
          govCounts[key] = (govCounts[key] ?? 0) + 1;
        }
        if (_selectedGov.isNotEmpty && !govCounts.containsKey(_selectedGov)) {
          _selectedGov = '';
        }

        final List<ZoneModel> filtered = allActive.where((ZoneModel z) {
          if (_selectedGov.isNotEmpty) {
            final String g = z.localizedGovernorate(isArabic).trim();
            final String key = g.isEmpty ? otherLabel : g;
            if (key != _selectedGov) return false;
          }
          return z.matchesQuery(_query);
        }).toList();
        final ZoneDetectResponse? detectResp =
            zoneController.lastDetectResponse;

        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Container(
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(28)),
              border: Border.all(color: AppPalette.glassBorder(context)),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const SizedBox(height: 10),
                  Container(
                    width: 44,
                    height: 4.5,
                    decoration: BoxDecoration(
                      color: hint.withValues(alpha: .35),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
                    child: Row(
                      children: <Widget>[
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            gradient: AppPalette.brandGradient,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.location_on_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                getTranslated('select_delivery_zone', context) ??
                                    (isArabic
                                        ? 'اختر منطقة التوصيل'
                                        : 'Select Delivery Zone'),
                                style: textBold.copyWith(
                                  fontSize: Dimensions.fontSizeLarge,
                                  color: ink,
                                ),
                              ),
                              if (zoneController.selectedZone != null)
                                Text(
                                  '${getTranslated('current_zone', context) ?? (isArabic ? 'منطقتك الحالية' : 'Current Zone')}: ${zoneController.selectedZone!.localizedName(isArabic)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textRegular.copyWith(
                                    fontSize: Dimensions.fontSizeSmall,
                                    color: AppPalette.brandInk(context),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                            RouterHelper.getSelectZoneRoute(
                              action: RouteAction.push,
                            );
                          },
                          child: Text(
                            getTranslated('view_all_zones', context) ??
                                (isArabic ? 'عرض الكل' : 'View all'),
                            style: textBold.copyWith(
                              fontSize: Dimensions.fontSizeSmall,
                              color: AppPalette.brandInk(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Quick GPS auto-detect hero card
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: PressableScale(
                      onTap: zoneController.isDetecting ||
                              zoneController.isSelecting
                          ? null
                          : _handleDetectGps,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          gradient: AppPalette.brandGradient,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: AppPalette.primaryDeep
                                  .withValues(alpha: .26),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Row(
                          children: <Widget>[
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: .16),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Center(
                                child: zoneController.isDetecting
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.2,
                                          color: AppPalette.secondary,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.my_location_rounded,
                                        color: AppPalette.secondary,
                                        size: 21,
                                      ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    zoneController.isDetecting
                                        ? (getTranslated(
                                                'detecting_your_location',
                                                context) ??
                                            (isArabic
                                                ? 'جارٍ تحديد موقعك...'
                                                : 'Detecting your location...'))
                                        : (getTranslated(
                                                'detect_my_location_gps',
                                                context) ??
                                            (isArabic
                                                ? 'تحديد موقعي تلقائياً (GPS)'
                                                : 'Detect My Location (GPS)')),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: textBold.copyWith(
                                      color: Colors.white,
                                      fontSize: Dimensions.fontSizeDefault,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    getTranslated(
                                            'gps_detect_subtitle', context) ??
                                        (isArabic
                                            ? 'نحدد أقرب فرع وصيدليات منطقتك تلقائياً'
                                            : 'Find your nearest branch & pharmacies automatically'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: textRegular.copyWith(
                                      color:
                                          Colors.white.withValues(alpha: .82),
                                      fontSize: Dimensions.fontSizeExtraSmall,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: .16),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                isArabic
                                    ? Icons.arrow_back_rounded
                                    : Icons.arrow_forward_rounded,
                                color: Colors.white,
                                size: 16,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Uncovered area notice (if GPS landed outside polygons)
                  if (zoneController.gpsStatus == GpsDetectStatus.uncovered &&
                      detectResp != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppPalette.warning.withValues(alpha: .12),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppPalette.warning.withValues(alpha: .35),
                          ),
                        ),
                        child: Row(
                          children: <Widget>[
                            const Icon(
                              Icons.location_off_rounded,
                              color: AppPalette.warning,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                getTranslated('area_not_covered_yet', context) ??
                                    (isArabic
                                        ? 'منطقتك غير مغطاة حالياً'
                                        : 'Your area is not covered yet'),
                                style: textMedium.copyWith(
                                  fontSize: Dimensions.fontSizeSmall,
                                  color: ink,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  if (allActive.length > 2)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 2),
                      child: TextField(
                        controller: _searchController,
                        onChanged: (String v) => setState(() => _query = v),
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 11,
                          ),
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            size: 20,
                            color: AppPalette.brandInk(context),
                          ),
                          suffixIcon: _query.isNotEmpty
                              ? IconButton(
                                  icon:
                                      const Icon(Icons.close_rounded, size: 18),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _query = '');
                                  },
                                )
                              : null,
                          hintText: getTranslated('search_zone_hint', context) ??
                              (isArabic
                                  ? 'ابحث عن المنطقة أو المحافظة...'
                                  : 'Search zone or governorate...'),
                          hintStyle: textRegular.copyWith(
                            color: hint,
                            fontSize: Dimensions.fontSizeSmall,
                          ),
                          filled: true,
                          fillColor: AppPalette.tint(context),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(15),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(15),
                            borderSide: const BorderSide(
                              color: AppPalette.primary,
                              width: 1.4,
                            ),
                          ),
                        ),
                      ),
                    ),

                  // Quick Governorate Filter Chips
                  if (govCounts.length > 1)
                    SizedBox(
                      height: 44,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.fromLTRB(18, 8, 18, 2),
                        children: <Widget>[
                          _SheetGovChip(
                            label: getTranslated('all_governorates', context) ??
                                (isArabic ? 'كل المناطق' : 'All Areas'),
                            count: allActive.length,
                            selected: _selectedGov.isEmpty,
                            onTap: () => setState(() => _selectedGov = ''),
                          ),
                          for (final MapEntry<String, int> entry
                              in govCounts.entries) ...<Widget>[
                            const SizedBox(width: 8),
                            _SheetGovChip(
                              label: entry.key,
                              count: entry.value,
                              selected: _selectedGov == entry.key,
                              onTap: () =>
                                  setState(() => _selectedGov = entry.key),
                            ),
                          ],
                        ],
                      ),
                    ),

                  const SizedBox(height: 10),

                  if (zoneController.isLoadingZones &&
                      zoneController.zones.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 36),
                      child: CircularProgressIndicator(),
                    )
                  else if (filtered.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 28,
                        horizontal: 20,
                      ),
                      child: Column(
                        children: <Widget>[
                          Icon(
                            Icons.map_outlined,
                            size: 38,
                            color: hint.withValues(alpha: .6),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            getTranslated('no_zones_found', context) ??
                                (isArabic
                                    ? 'لم يتم العثور على مناطق مطابقة'
                                    : 'No matching zones found'),
                            style: textMedium.copyWith(color: hint),
                          ),
                          if (zoneController.zones.isEmpty) ...<Widget>[
                            const SizedBox(height: 10),
                            TextButton.icon(
                              onPressed: () =>
                                  zoneController.fetchZones(force: true),
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: Text(
                                getTranslated('retry', context) ??
                                    (isArabic ? 'إعادة المحاولة' : 'Retry'),
                              ),
                            ),
                          ],
                        ],
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        padding: const EdgeInsets.fromLTRB(18, 2, 18, 18),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (BuildContext context, int index) {
                          final ZoneModel zone = filtered[index];
                          final bool isSelected =
                              zoneController.selectedZone?.id == zone.id;
                          final String gov =
                              zone.localizedGovernorate(isArabic);
                          final String? hours =
                              zone.localizedWorkingHours(isArabic);
                          final String? phone = zone.contact?.effectivePhone;

                          return PressableScale(
                            onTap: zoneController.isSelecting
                                ? null
                                : () => _handleSelectZone(zone),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                gradient: isSelected
                                    ? LinearGradient(
                                        colors: <Color>[
                                          AppPalette.primary.withValues(
                                            alpha: AppPalette.isDark(context)
                                                ? .26
                                                : .09,
                                          ),
                                          Theme.of(context).cardColor,
                                        ],
                                        begin: AlignmentDirectional.topStart,
                                        end: AlignmentDirectional.bottomEnd,
                                      )
                                    : null,
                                color: isSelected
                                    ? null
                                    : AppPalette.tint(context)
                                        .withValues(alpha: .48),
                                borderRadius: BorderRadius.circular(19),
                                border: Border.all(
                                  color: isSelected
                                      ? AppPalette.primary
                                      : AppPalette.glassBorder(context),
                                  width: isSelected ? 1.7 : 1,
                                ),
                                boxShadow: isSelected
                                    ? <BoxShadow>[
                                        BoxShadow(
                                          color: AppPalette.primary
                                              .withValues(alpha: .14),
                                          blurRadius: 14,
                                          offset: const Offset(0, 5),
                                        ),
                                      ]
                                    : null,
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
                                          gradient: isSelected
                                              ? AppPalette.brandGradient
                                              : null,
                                          color: isSelected
                                              ? null
                                              : AppPalette.primary
                                                  .withValues(alpha: .11),
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                        child: Icon(
                                          isSelected
                                              ? Icons.location_on_rounded
                                              : Icons.location_city_rounded,
                                          size: 22,
                                          color: isSelected
                                              ? AppPalette.secondary
                                              : AppPalette.brandInk(context),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: <Widget>[
                                            Text(
                                              zone.localizedName(isArabic),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: textBold.copyWith(
                                                fontSize: Dimensions
                                                    .fontSizeDefault + 0.5,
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
                                                  fontSize: Dimensions
                                                      .fontSizeExtraSmall + 0.5,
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
                                            borderRadius:
                                                BorderRadius.circular(20),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: <Widget>[
                                              const Icon(
                                                Icons.check_circle_rounded,
                                                color: AppPalette.secondary,
                                                size: 13,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                getTranslated('current_zone',
                                                        context) ??
                                                    (isArabic
                                                        ? 'منطقتك'
                                                        : 'Current'),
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
                                          width: 30,
                                          height: 30,
                                          decoration: BoxDecoration(
                                            color: AppPalette.tint(context),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(
                                            isArabic
                                                ? Icons.chevron_left_rounded
                                                : Icons.chevron_right_rounded,
                                            color: hint,
                                            size: 20,
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Divider(
                                    height: 1,
                                    color: AppPalette.glassBorder(context)
                                        .withValues(alpha: .7),
                                  ),
                                  const SizedBox(height: 9),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    children: <Widget>[
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3.5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppPalette.success
                                              .withValues(alpha: .12),
                                          borderRadius:
                                              BorderRadius.circular(20),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: <Widget>[
                                            const Icon(
                                              Icons.local_pharmacy_rounded,
                                              size: 13,
                                              color: AppPalette.success,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              zone.localizedPharmaciesLabel(
                                                isArabic,
                                              ),
                                              style: textBold.copyWith(
                                                fontSize: Dimensions
                                                    .fontSizeExtraSmall,
                                                color: AppPalette.success,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (hours != null && hours.isNotEmpty)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3.5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppPalette.tint(context),
                                            borderRadius:
                                                BorderRadius.circular(20),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: <Widget>[
                                              Icon(
                                                Icons.schedule_rounded,
                                                size: 12.5,
                                                color: hint,
                                              ),
                                              const SizedBox(width: 4),
                                              Flexible(
                                                child: Text(
                                                  hours,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: textMedium.copyWith(
                                                    fontSize: Dimensions
                                                        .fontSizeExtraSmall,
                                                    color: hint,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      if (phone != null && phone.isNotEmpty)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3.5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppPalette.tint(context),
                                            borderRadius:
                                                BorderRadius.circular(20),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: <Widget>[
                                              Icon(
                                                Icons.call_rounded,
                                                size: 12,
                                                color: AppPalette.brandInk(
                                                    context),
                                              ),
                                              const SizedBox(width: 4),
                                              Directionality(
                                                textDirection:
                                                    TextDirection.ltr,
                                                child: Text(
                                                  phone,
                                                  style: textMedium.copyWith(
                                                    fontSize: Dimensions
                                                        .fontSizeExtraSmall,
                                                    color: AppPalette.brandInk(
                                                        context),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SheetGovChip extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  const _SheetGovChip({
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
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          gradient: selected ? AppPalette.brandGradient : null,
          color: selected ? null : AppPalette.tint(context),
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
