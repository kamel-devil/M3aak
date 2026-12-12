import 'package:country_code_picker/country_code_picker.dart';
import 'package:flutter/material.dart';
import 'package:kk_thotix_m3aak/common/basewidget/custom_app_bar_widget.dart';
import 'package:kk_thotix_m3aak/common/basewidget/custom_button_widget.dart';
import 'package:kk_thotix_m3aak/common/basewidget/custom_textfield_widget.dart';
import 'package:kk_thotix_m3aak/common/basewidget/whatsapp_support_button_widget.dart';
import 'package:kk_thotix_m3aak/common/glass/glass_widgets.dart';
import 'package:kk_thotix_m3aak/features/auth/controllers/auth_controller.dart';
import 'package:kk_thotix_m3aak/features/contact_us/controllers/contact_us_controller.dart';
import 'package:kk_thotix_m3aak/features/contact_us/domain/models/contact_us_body.dart';
import 'package:kk_thotix_m3aak/features/splash/controllers/splash_controller.dart';
import 'package:kk_thotix_m3aak/features/splash/domain/models/config_model.dart';
import 'package:kk_thotix_m3aak/features/zone/controllers/zone_controller.dart';
import 'package:kk_thotix_m3aak/features/zone/domain/models/zone_model.dart';
import 'package:kk_thotix_m3aak/features/zone/widgets/zone_picker_bottom_sheet.dart';
import 'package:kk_thotix_m3aak/helper/velidate_check.dart';
import 'package:kk_thotix_m3aak/localization/controllers/localization_controller.dart';
import 'package:kk_thotix_m3aak/localization/language_constrants.dart';
import 'package:kk_thotix_m3aak/main.dart';
import 'package:kk_thotix_m3aak/theme/app_palette.dart';
import 'package:kk_thotix_m3aak/utill/custom_themes.dart';
import 'package:kk_thotix_m3aak/utill/dimensions.dart';
import 'package:kk_thotix_m3aak/utill/images.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

class ContactUsScreen extends StatefulWidget {
  const ContactUsScreen({super.key});

  @override
  State<ContactUsScreen> createState() => _ContactUsScreenState();
}

class _ContactUsScreenState extends State<ContactUsScreen> {
  TextEditingController fullNameController = TextEditingController();
  TextEditingController emailController = TextEditingController();
  TextEditingController phoneController = TextEditingController();
  TextEditingController subjectController = TextEditingController();
  TextEditingController messageController = TextEditingController();
  final GlobalKey<FormState> contactFormKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    final String countryCode =
        Provider.of<SplashController>(context, listen: false)
                .configModel
                ?.countryCode ??
            'EG';
    Provider.of<AuthController>(context, listen: false).setCountryCode(
      CountryCode.fromCountryCode(countryCode).dialCode ?? '+20',
      notify: false,
    );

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
    fullNameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    subjectController.dispose();
    messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(
        centerTitle: true,
        title: '${getTranslated('contact_us', context)}',
      ),
      body: Consumer<AuthController>(
        builder: (context, authProvider, _) {
          return Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Dimensions.homePagePadding,
            ),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Form(
                key: contactFormKey,
                autovalidateMode: AutovalidateMode.disabled,
                child: Column(
                  children: <Widget>[
                    const SizedBox(height: Dimensions.paddingSizeSmall),
                    const _ZoneContactHeroCard(),
                    const SizedBox(height: Dimensions.paddingSizeDefault),
                    const _OtherZonesContactSection(),
                    const SizedBox(height: Dimensions.paddingSizeDefault),
                    FadeSlideIn(
                      index: 2,
                      child: GlassContainer(
                        blur: false,
                        radius: 26,
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Text(
                                getTranslated('send_us_a_message', context) ??
                                    '',
                                style: textBold.copyWith(
                                  fontSize: Dimensions.fontSizeLarge,
                                  color: Theme.of(context)
                                      .textTheme
                                      .bodyLarge
                                      ?.color,
                                ),
                              ),
                            ),
                            CustomTextFieldWidget(
                              prefixIcon: Images.user,
                              controller: fullNameController,
                              required: true,
                              labelText: getTranslated('full_name', context),
                              hintText:
                                  getTranslated('enter_full_name', context),
                              validator: (value) =>
                                  ValidateCheck.validateEmptyText(
                                value,
                                'name_is_required',
                              ),
                            ),
                            const SizedBox(
                              height: Dimensions.paddingSizeDefault,
                            ),
                            CustomTextFieldWidget(
                              hintText: getTranslated('email', context),
                              prefixIcon: Images.email,
                              required: true,
                              labelText: getTranslated('email', context),
                              controller: emailController,
                              validator: (value) =>
                                  ValidateCheck.validateEmail(value),
                            ),
                            const SizedBox(
                              height: Dimensions.paddingSizeDefault,
                            ),
                            CustomTextFieldWidget(
                              hintText:
                                  getTranslated('enter_mobile_number', context),
                              labelText:
                                  getTranslated('enter_mobile_number', context),
                              controller: phoneController,
                              required: true,
                              showCodePicker: true,
                              countryDialCode: authProvider.countryDialCode,
                              onCountryChanged: (CountryCode countryCode) {
                                authProvider.countryDialCode =
                                    countryCode.dialCode!;
                                authProvider
                                    .setCountryCode(countryCode.dialCode!);
                              },
                              isAmount: true,
                              inputAction: TextInputAction.next,
                              inputType: TextInputType.phone,
                              validator: (value) =>
                                  ValidateCheck.validateEmptyText(
                                value,
                                'phone_is_required',
                              ),
                            ),
                            const SizedBox(
                              height: Dimensions.paddingSizeDefault,
                            ),
                            CustomTextFieldWidget(
                              required: true,
                              labelText: getTranslated('subject', context),
                              hintText: getTranslated('subject', context),
                              controller: subjectController,
                              validator: (value) =>
                                  ValidateCheck.validateEmptyText(
                                value,
                                'subject_is_required',
                              ),
                            ),
                            const SizedBox(
                              height: Dimensions.paddingSizeDefault,
                            ),
                            CustomTextFieldWidget(
                              maxLines: 5,
                              required: true,
                              controller: messageController,
                              labelText: getTranslated('message', context),
                              hintText: getTranslated('message', context),
                              validator: (value) =>
                                  ValidateCheck.validateEmptyText(
                                value,
                                'message_is_required',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: Dimensions.paddingSizeDefault),
                  ],
                ),
              ),
            ),
          );
        },
      ),
      bottomNavigationBar: Consumer<ContactUsController>(
        builder: (context, profileProvider, _) {
          return Padding(
            padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
            child: CustomButton(
              isLoading: profileProvider.isLoading,
              buttonText: getTranslated('send_request', context),
              onTap: () {
                if (contactFormKey.currentState?.validate() ?? false) {
                  final String name = fullNameController.text.trim();
                  final String email = emailController.text.trim();
                  final String phone = phoneController.text.trim();
                  final String subject = subjectController.text.trim();
                  final String message = messageController.text.trim();

                  final ContactUsBody contactUsBody = ContactUsBody(
                    name: name,
                    email: email,
                    phone: phone,
                    subject: subject,
                    message: message,
                  );

                  profileProvider.contactUs(contactUsBody).then((isSuccess) {
                    if (isSuccess && Get.context != null) {
                      Navigator.of(Get.context!).pop();
                    }
                  });
                }
              },
            ),
          );
        },
      ),
    );
  }
}

Future<void> _launchContactUri(Uri uri) async {
  try {
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  } catch (_) {}
}

String _normalizeTelHref(String raw) {
  final String trimmed = raw.trim();
  if (trimmed.isEmpty) return '';
  final bool hasLeadingPlus = trimmed.startsWith('+');
  final String digits = trimmed.replaceAll(RegExp(r'[^\d]'), '');
  if (digits.isEmpty) return '';
  return hasLeadingPlus ? '+$digits' : digits;
}

/// Rich Zone Contact Card showing the selected delivery zone's Call, WhatsApp,
/// Email, Address, and Working Hours (with clean fallback to global company info).
class _ZoneContactHeroCard extends StatelessWidget {
  const _ZoneContactHeroCard();

  @override
  Widget build(BuildContext context) {
    final bool isArabic = Provider.of<LocalizationController>(context)
            .locale
            .languageCode ==
        'ar';

    return Consumer2<ZoneController, SplashController>(
      builder: (
        BuildContext context,
        ZoneController zoneController,
        SplashController splashController,
        _,
      ) {
        final ConfigModel? config = splashController.configModel;
        final ZoneModel? zone = zoneController.selectedZone;
        final String phone = zoneController.resolveContactPhone(config) ?? '';
        final String whatsapp =
            zoneController.resolveContactWhatsApp(config) ?? '';
        final String email = zoneController.resolveContactEmail(config) ?? '';
        final String? address = zoneController.activeContactAddress(isArabic);
        final String? workingHours =
            zoneController.activeWorkingHours(isArabic);
        final String? supportNote = zoneController.activeSupportNote;

        final String telHref = _normalizeTelHref(phone);
        final String waDigits =
            WhatsAppSupportButton.formatPhoneForWhatsApp(whatsapp);

        Widget action(
          IconData icon,
          String label,
          VoidCallback? onTap, {
          bool solid = false,
          Widget? iconWidget,
        }) {
          final bool disabled = onTap == null;
          return Expanded(
            child: Opacity(
              opacity: disabled ? .45 : 1,
              child: PressableScale(
                onTap: onTap,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 64),
                  decoration: BoxDecoration(
                    color: solid
                        ? Colors.white
                        : Colors.white.withValues(alpha: .18),
                    borderRadius: BorderRadius.circular(18),
                    border: solid
                        ? null
                        : Border.all(
                            color: Colors.white.withValues(alpha: .4),
                          ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      iconWidget ??
                          Icon(
                            icon,
                            size: 22,
                            color: solid
                                ? const Color(0xFF128C4A)
                                : Colors.white,
                          ),
                      const SizedBox(height: 4),
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textBold.copyWith(
                          fontSize: Dimensions.fontSizeSmall,
                          color: solid ? const Color(0xFF128C4A) : Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        return FadeSlideIn(
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: AppPalette.brandGradient,
              borderRadius: BorderRadius.circular(28),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: AppPalette.primaryDeep.withValues(alpha: .28),
                  blurRadius: 28,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                // Zone Contact Header Badge + Switch Zone Action
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .16),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: .28),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const Icon(
                              Icons.location_on_rounded,
                              size: 15,
                              color: AppPalette.secondary,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                zone != null
                                    ? '${getTranslated('zone_contact_info_title', context) ?? (isArabic ? 'بيانات التواصل لمنطقتك' : 'Your Zone Contact Info')} • ${zone.localizedName(isArabic)}'
                                    : (getTranslated(
                                            'zone_contact_info_title',
                                            context) ??
                                        (isArabic
                                            ? 'بيانات التواصل لمنطقتك'
                                            : 'Your Zone Contact Info')),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textBold.copyWith(
                                  color: Colors.white,
                                  fontSize: Dimensions.fontSizeExtraSmall + 1,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () => showZonePickerBottomSheet(context),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppPalette.secondary.withValues(alpha: .22),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppPalette.secondary.withValues(alpha: .55),
                          ),
                        ),
                        child: Text(
                          getTranslated('change_zone', context) ??
                              (isArabic ? 'تغيير' : 'Change'),
                          style: textBold.copyWith(
                            color: AppPalette.secondary,
                            fontSize: Dimensions.fontSizeExtraSmall + 1,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  getTranslated('we_are_here_to_help', context) ?? '',
                  style: textBold.copyWith(
                    color: Colors.white,
                    fontSize: Dimensions.fontSizeExtraLarge + 2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  supportNote ??
                      (getTranslated('contact_hero_subtitle', context) ?? ''),
                  style: textRegular.copyWith(
                    color: Colors.white.withValues(alpha: .9),
                    fontSize: Dimensions.fontSizeSmall + 1,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: <Widget>[
                    action(
                      Icons.call_rounded,
                      getTranslated('call', context) ??
                          (isArabic ? 'اتصال' : 'Call'),
                      telHref.isEmpty
                          ? null
                          : () => _launchContactUri(Uri.parse('tel:$telHref')),
                    ),
                    const SizedBox(width: 8),
                    action(
                      Icons.chat_rounded,
                      'WhatsApp',
                      waDigits.isEmpty
                          ? null
                          : () => _launchContactUri(
                                Uri.parse('https://wa.me/$waDigits'),
                              ),
                      solid: true,
                      iconWidget: const WhatsAppLogo(size: 26),
                    ),
                    const SizedBox(width: 8),
                    action(
                      Icons.mail_outline_rounded,
                      getTranslated('email', context) ??
                          (isArabic ? 'البريد' : 'Email'),
                      email.isEmpty
                          ? null
                          : () => _launchContactUri(Uri.parse('mailto:$email')),
                    ),
                  ],
                ),
                if (phone.isNotEmpty ||
                    email.isNotEmpty ||
                    (address != null && address.isNotEmpty) ||
                    (workingHours != null && workingHours.isNotEmpty)) ...<Widget>[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: .20),
                      ),
                    ),
                    child: Column(
                      children: <Widget>[
                        if (phone.isNotEmpty)
                          _HeroDetailRow(
                            icon: Icons.phone_in_talk_rounded,
                            text: phone,
                            forceLtr: true,
                            onTap: telHref.isEmpty
                                ? null
                                : () => _launchContactUri(
                                      Uri.parse('tel:$telHref'),
                                    ),
                          ),
                        if (email.isNotEmpty)
                          _HeroDetailRow(
                            icon: Icons.email_outlined,
                            text: email,
                            forceLtr: true,
                            onTap: () =>
                                _launchContactUri(Uri.parse('mailto:$email')),
                          ),
                        if (address != null && address.isNotEmpty)
                          _HeroDetailRow(
                            icon: Icons.place_outlined,
                            text: address,
                          ),
                        if (workingHours != null && workingHours.isNotEmpty)
                          _HeroDetailRow(
                            icon: Icons.schedule_rounded,
                            text: workingHours,
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _HeroDetailRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool forceLtr;
  final VoidCallback? onTap;

  const _HeroDetailRow({
    required this.icon,
    required this.text,
    this.forceLtr = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Widget textWidget = Text(
      text,
      style: textMedium.copyWith(
        color: Colors.white.withValues(alpha: .95),
        fontSize: Dimensions.fontSizeSmall,
      ),
    );

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(icon, size: 16, color: AppPalette.secondary),
            const SizedBox(width: 8),
            Expanded(
              child: forceLtr
                  ? Directionality(
                      textDirection: TextDirection.ltr,
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: textWidget,
                      ),
                    )
                  : textWidget,
            ),
          ],
        ),
      ),
    );
  }
}

/// Expandable list of all active M3aak zones & their direct contact details
/// ("فروع ومناطق معاك الأخرى").
class _OtherZonesContactSection extends StatefulWidget {
  const _OtherZonesContactSection();

  @override
  State<_OtherZonesContactSection> createState() =>
      _OtherZonesContactSectionState();
}

class _OtherZonesContactSectionState extends State<_OtherZonesContactSection> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final bool isArabic = Provider.of<LocalizationController>(context)
            .locale
            .languageCode ==
        'ar';
    final Color ink = Theme.of(context).textTheme.bodyLarge?.color ??
        AppPalette.lightInk;
    final Color hint = Theme.of(context).hintColor;

    return Consumer2<ZoneController, SplashController>(
      builder: (
        BuildContext context,
        ZoneController zoneController,
        SplashController splashController,
        _,
      ) {
        final List<ZoneModel> zones = zoneController.activeZones;
        if (zones.isEmpty) {
          return const SizedBox.shrink();
        }
        final ConfigModel? config = splashController.configModel;

        return FadeSlideIn(
          index: 1,
          child: GlassContainer(
            blur: false,
            radius: 24,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Column(
              children: <Widget>[
                InkWell(
                  onTap: () => setState(() => _expanded = !_expanded),
                  borderRadius: BorderRadius.circular(18),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: <Widget>[
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppPalette.primary.withValues(alpha: .12),
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Icon(
                            Icons.hub_outlined,
                            color: AppPalette.brandInk(context),
                            size: 21,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            getTranslated(
                                    'other_m3aak_branches_zones', context) ??
                                (isArabic
                                    ? 'فروع ومناطق معاك الأخرى'
                                    : 'Other M3aak Branches & Zones'),
                            style: textBold.copyWith(
                              fontSize: Dimensions.fontSizeDefault,
                              color: ink,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppPalette.tint(context),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${zones.length}',
                            style: textBold.copyWith(
                              fontSize: Dimensions.fontSizeExtraSmall,
                              color: AppPalette.brandInk(context),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        AnimatedRotation(
                          turns: _expanded ? .5 : 0,
                          duration: const Duration(milliseconds: 220),
                          child: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: hint,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                AnimatedCrossFade(
                  duration: const Duration(milliseconds: 240),
                  crossFadeState: _expanded
                      ? CrossFadeState.showSecond
                      : CrossFadeState.showFirst,
                  firstChild: const SizedBox.shrink(),
                  secondChild: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      children: <Widget>[
                        for (int i = 0; i < zones.length; i++) ...<Widget>[
                          if (i > 0)
                            Divider(
                              height: 16,
                              color: Theme.of(context).dividerColor,
                            ),
                          _BranchZoneContactTile(
                            zone: zones[i],
                            isArabic: isArabic,
                            isCurrent:
                                zoneController.selectedZone?.id == zones[i].id,
                            fallbackPhone: config?.companyPhone,
                            fallbackEmail: config?.companyEmail,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _BranchZoneContactTile extends StatelessWidget {
  final ZoneModel zone;
  final bool isArabic;
  final bool isCurrent;
  final String? fallbackPhone;
  final String? fallbackEmail;

  const _BranchZoneContactTile({
    required this.zone,
    required this.isArabic,
    required this.isCurrent,
    this.fallbackPhone,
    this.fallbackEmail,
  });

  static String _clean(String? v) {
    final String t = (v ?? '').trim();
    return (t.isEmpty || t.toLowerCase() == 'null') ? '' : t;
  }

  @override
  Widget build(BuildContext context) {
    final Color ink = Theme.of(context).textTheme.bodyLarge?.color ??
        AppPalette.lightInk;
    final Color hint = Theme.of(context).hintColor;

    final String phone =
        _clean(zone.contact?.effectivePhone).isNotEmpty
            ? _clean(zone.contact?.effectivePhone)
            : _clean(fallbackPhone);
    final String whatsapp =
        _clean(zone.contact?.effectiveWhatsApp).isNotEmpty
            ? _clean(zone.contact?.effectiveWhatsApp)
            : _clean(fallbackPhone);
    final String email = _clean(zone.contact?.email).isNotEmpty
        ? _clean(zone.contact?.email)
        : _clean(fallbackEmail);

    final String gov = zone.localizedGovernorate(isArabic);
    final String? address = zone.localizedAddress(isArabic);
    final String? hours = zone.localizedWorkingHours(isArabic);
    final String telHref = _normalizeTelHref(phone);
    final String waDigits =
        WhatsAppSupportButton.formatPhoneForWhatsApp(whatsapp);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        zone.localizedName(isArabic),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textBold.copyWith(
                          fontSize: Dimensions.fontSizeDefault,
                          color: ink,
                        ),
                      ),
                    ),
                    if (gov.isNotEmpty) ...<Widget>[
                      const SizedBox(width: 6),
                      Text(
                        '• $gov',
                        style: textRegular.copyWith(
                          fontSize: Dimensions.fontSizeSmall,
                          color: hint,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (isCurrent)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppPalette.success.withValues(alpha: .14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    getTranslated('current_zone', context) ??
                        (isArabic ? 'منطقتك الحالية' : 'Current'),
                    style: textBold.copyWith(
                      fontSize: Dimensions.fontSizeExtraSmall,
                      color: AppPalette.success,
                    ),
                  ),
                ),
            ],
          ),
          if (address != null && address.isNotEmpty) ...<Widget>[
            const SizedBox(height: 4),
            Row(
              children: <Widget>[
                Icon(Icons.place_outlined, size: 14, color: hint),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    address,
                    style: textRegular.copyWith(
                      fontSize: Dimensions.fontSizeSmall,
                      color: hint,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (hours != null && hours.isNotEmpty) ...<Widget>[
            const SizedBox(height: 3),
            Row(
              children: <Widget>[
                Icon(Icons.schedule_rounded, size: 14, color: hint),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    hours,
                    style: textRegular.copyWith(
                      fontSize: Dimensions.fontSizeSmall,
                      color: hint,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: <Widget>[
              if (telHref.isNotEmpty)
                _MiniContactPill(
                  icon: Icons.call_rounded,
                  label: phone,
                  color: AppPalette.primary,
                  forceLtr: true,
                  onTap: () => _launchContactUri(Uri.parse('tel:$telHref')),
                ),
              if (waDigits.isNotEmpty)
                _MiniContactPill(
                  icon: Icons.chat_rounded,
                  label: 'WhatsApp',
                  color: const Color(0xFF128C7E),
                  onTap: () =>
                      _launchContactUri(Uri.parse('https://wa.me/$waDigits')),
                ),
              if (email.isNotEmpty)
                _MiniContactPill(
                  icon: Icons.mail_outline_rounded,
                  label: email,
                  color: AppPalette.info,
                  forceLtr: true,
                  onTap: () => _launchContactUri(Uri.parse('mailto:$email')),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniContactPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool forceLtr;
  final VoidCallback onTap;

  const _MiniContactPill({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.forceLtr = false,
  });

  @override
  Widget build(BuildContext context) {
    final Widget textWidget = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: textMedium.copyWith(
        fontSize: Dimensions.fontSizeExtraSmall + 1,
        color: color,
      ),
    );

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .10),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: .28)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 5),
            Flexible(
              child: forceLtr
                  ? Directionality(
                      textDirection: TextDirection.ltr,
                      child: textWidget,
                    )
                  : textWidget,
            ),
          ],
        ),
      ),
    );
  }
}
