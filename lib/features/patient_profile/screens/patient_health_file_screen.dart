import 'package:flutter/material.dart';
import 'package:kk_thotix_m3aak/common/basewidget/custom_app_bar_widget.dart';
import 'package:kk_thotix_m3aak/common/basewidget/not_loggedin_widget.dart';
import 'package:kk_thotix_m3aak/common/glass/glass_widgets.dart';
import 'package:kk_thotix_m3aak/features/auth/controllers/auth_controller.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/controllers/patient_profile_controller.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/domain/models/patient_profile_model.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/widgets/chronic_alerts_banner_widget.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/widgets/doctor_share_privacy_tab_widget.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/widgets/doctor_share_sheet.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/widgets/medications_tab_widget.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/widgets/patient_profile_helpers.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/widgets/profile_form_sheet.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/widgets/reports_prescriptions_tab_widget.dart';
import 'package:kk_thotix_m3aak/features/profile/controllers/profile_contrroller.dart';
import 'package:kk_thotix_m3aak/features/profile/domain/models/profile_model.dart';
import 'package:kk_thotix_m3aak/helper/route_healper.dart';
import 'package:kk_thotix_m3aak/localization/controllers/localization_controller.dart';
import 'package:kk_thotix_m3aak/localization/language_constrants.dart';
import 'package:kk_thotix_m3aak/theme/app_palette.dart';
import 'package:kk_thotix_m3aak/utill/custom_themes.dart';
import 'package:kk_thotix_m3aak/utill/dimensions.dart';
import 'package:provider/provider.dart';

class PatientHealthFileScreen extends StatefulWidget {
  const PatientHealthFileScreen({super.key});

  @override
  State<PatientHealthFileScreen> createState() =>
      _PatientHealthFileScreenState();
}

class _PatientHealthFileScreenState extends State<PatientHealthFileScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController = TabController(
    length: 3,
    vsync: this,
  );

  // Onboarding form state
  final GlobalKey<FormState> _onboardingFormKey = GlobalKey<FormState>();
  final TextEditingController _onboardingNameController =
      TextEditingController();
  String? _onboardingGender;
  String? _onboardingBloodType;
  List<String> _onboardingDrugAllergies = <String>[];
  List<String> _onboardingChronicConditions = <String>[];
  bool _onboardingShareWithPharmacist = false;
  bool _prefilledName = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final AuthController auth =
          Provider.of<AuthController>(context, listen: false);
      if (auth.isLoggedIn()) {
        Provider.of<PatientProfileController>(context, listen: false)
            .loadProfiles();
        final ProfileController profileCtrl =
            Provider.of<ProfileController>(context, listen: false);
        if (profileCtrl.userInfoModel == null) {
          profileCtrl.getUserInfo(context);
        }
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _onboardingNameController.dispose();
    super.dispose();
  }

  String _resolveUserFullName(ProfileModel? user) {
    if (user == null) return '';
    final String joined =
        '${user.fName ?? ''} ${user.lName ?? ''}'.trim();
    if (joined.isNotEmpty) return joined;
    return (user.name ?? '').trim();
  }

  Future<void> _submitOnboarding() async {
    if (!(_onboardingFormKey.currentState?.validate() ?? false)) return;
    await Provider.of<PatientProfileController>(context, listen: false)
        .createProfile(<String, dynamic>{
      'full_name': _onboardingNameController.text.trim(),
      'relation': 'self',
      'is_primary': true,
      'gender': _onboardingGender,
      'blood_type': _onboardingBloodType,
      'drug_allergies': _onboardingDrugAllergies,
      'chronic_conditions': _onboardingChronicConditions,
      'food_allergies': <String>[],
      'share_with_pharmacist': _onboardingShareWithPharmacist,
    });
  }

  Future<void> _handleExportPdf(PatientProfileModel profile) async {
    final String lang = Provider.of<LocalizationController>(
      context,
      listen: false,
    ).locale.languageCode;
    final String normalizedLang = lang == 'ar' ? 'ar' : 'en';

    final String? filePath =
        await Provider.of<PatientProfileController>(context, listen: false)
            .exportPdfToTempFile(lang: normalizedLang);
    if (filePath != null && mounted) {
      PatientProfileHelpers.openLocalPdfViewer(
        context,
        filePath,
        title:
            '${getTranslated('patient_health_file', context) ?? 'My Health File'} - ${profile.fullName}',
      );
    }
  }

  void _handleBackNavigation() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      RouterHelper.getDashboardRoute(
        action: RouteAction.pushNamedAndRemoveUntil,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool loggedIn = context
        .select<AuthController, bool>((AuthController a) => a.isLoggedIn());

    return PopScope(
      canPop: Navigator.of(context).canPop(),
      onPopInvokedWithResult: (bool didPop, dynamic _) {
        if (!didPop) {
          RouterHelper.getDashboardRoute(
            action: RouteAction.pushNamedAndRemoveUntil,
          );
        }
      },
      child: Scaffold(
      appBar: CustomAppBar(
        title: getTranslated('patient_health_file', context) ??
            'My Health File',
        onBackPressed: _handleBackNavigation,
      ),
      body: !loggedIn
          ? NotLoggedInWidget(
              fromPage: RouterHelper.patientHealthFileScreen,
              onLoginSuccess: () => RouterHelper.getPatientHealthFileRoute(
                action: RouteAction.pushReplacement,
              ),
            )
          : Consumer2<PatientProfileController, ProfileController>(
              builder: (
                BuildContext context,
                PatientProfileController ctrl,
                ProfileController profileCtrl,
                _,
              ) {
                if (!_prefilledName && _onboardingNameController.text.isEmpty) {
                  final String suggested =
                      _resolveUserFullName(profileCtrl.userInfoModel);
                  if (suggested.isNotEmpty) {
                    _onboardingNameController.text = suggested;
                    _prefilledName = true;
                  }
                }

                if (ctrl.isLoadingProfiles && ctrl.profiles.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!ctrl.isFeatureEnabled) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: GlassContainer(
                        padding: const EdgeInsets.all(22),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const Icon(
                              Icons.health_and_safety_outlined,
                              size: 48,
                              color: AppPalette.primary,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              getTranslated(
                                    'patient_feature_unavailable',
                                    context,
                                  ) ??
                                  'Smart Patient Health File is currently unavailable.',
                              textAlign: TextAlign.center,
                              style: textMedium,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }

                if (ctrl.errorMessage != null && ctrl.profiles.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: GlassContainer(
                        padding: const EdgeInsets.all(22),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const Icon(
                              Icons.cloud_off_rounded,
                              size: 44,
                              color: AppPalette.error,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              getTranslated('something_went_wrong', context) ??
                                  'Something went wrong',
                              style: textBold.copyWith(
                                fontSize: Dimensions.fontSizeLarge,
                              ),
                            ),
                            const SizedBox(height: 14),
                            ElevatedButton.icon(
                              onPressed: () => ctrl.loadProfiles(),
                              icon: const Icon(Icons.refresh_rounded),
                              label: Text(
                                getTranslated('retry', context) ?? 'Retry',
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppPalette.primary,
                                foregroundColor: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }

                if (ctrl.profiles.isEmpty) {
                  return _buildOnboardingView(context, ctrl);
                }

                return _buildMainHealthFileView(context, ctrl);
              },
            ),
      ),
    );
  }

  Widget _buildOnboardingView(
    BuildContext context,
    PatientProfileController ctrl,
  ) {
    final bool isArabic = Provider.of<LocalizationController>(
          context,
          listen: false,
        ).locale.languageCode ==
        'ar';

    return Form(
      key: _onboardingFormKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppPalette.brandGradient,
              borderRadius: BorderRadius.circular(24),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: AppPalette.primary.withValues(alpha: .30),
                  blurRadius: 20,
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
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .18),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.health_and_safety_rounded,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            getTranslated(
                                  'patient_onboarding_title',
                                  context,
                                ) ??
                                'Smart Patient Health File',
                            style: textBold.copyWith(
                              color: Colors.white,
                              fontSize: Dimensions.fontSizeExtraLarge,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            getTranslated(
                                  'patient_onboarding_subtitle',
                                  context,
                                ) ??
                                'Keep your medications, allergies, and lab reports organized for you and your family.',
                            style: textRegular.copyWith(
                              color: Colors.white.withValues(alpha: .9),
                              fontSize: 12.5,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    _HeroBenefitPill(
                      icon: Icons.medication_rounded,
                      text: getTranslated('benefit_track_meds', context) ??
                          'Auto-sync M3aak orders',
                    ),
                    _HeroBenefitPill(
                      icon: Icons.qr_code_2_rounded,
                      text: getTranslated('benefit_doctor_qr', context) ??
                          'Temporary Doctor QR',
                    ),
                    _HeroBenefitPill(
                      icon: Icons.picture_as_pdf_rounded,
                      text: getTranslated('benefit_pdf_summary', context) ??
                          'Printable PDF Summary',
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const MedicalDisclaimerBanner(),
          const SizedBox(height: 16),
          GlassContainer(
            padding: const EdgeInsets.all(18),
            radius: 22,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  getTranslated('quick_activate_health_file', context) ??
                      'Quick Activation',
                  style: textBold.copyWith(fontSize: Dimensions.fontSizeLarge),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _onboardingNameController,
                  decoration: InputDecoration(
                    labelText: getTranslated('patient_full_name', context) ??
                        'Full Name',
                    prefixIcon: const Icon(Icons.person_outline_rounded),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  validator: (String? v) {
                    if (v == null || v.trim().isEmpty) {
                      return getTranslated('please_enter_full_name', context) ??
                          'Please enter full name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: DropdownButtonFormField<String?>(
                        initialValue: _onboardingGender,
                        decoration: InputDecoration(
                          labelText:
                              getTranslated('patient_gender', context) ??
                                  'Gender',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        items: <DropdownMenuItem<String?>>[
                          DropdownMenuItem<String?>(
                            value: null,
                            child: Text(
                              getTranslated('not_specified', context) ??
                                  'Not specified',
                            ),
                          ),
                          DropdownMenuItem<String?>(
                            value: 'male',
                            child: Text(
                              getTranslated('male', context) ?? 'Male',
                            ),
                          ),
                          DropdownMenuItem<String?>(
                            value: 'female',
                            child: Text(
                              getTranslated('female', context) ?? 'Female',
                            ),
                          ),
                        ],
                        onChanged: (String? v) =>
                            setState(() => _onboardingGender = v),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String?>(
                        initialValue: _onboardingBloodType,
                        decoration: InputDecoration(
                          labelText: getTranslated('blood_type', context) ??
                              'Blood Type',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        items: <DropdownMenuItem<String?>>[
                          DropdownMenuItem<String?>(
                            value: null,
                            child: Text(
                              getTranslated('not_specified', context) ??
                                  'Unknown',
                            ),
                          ),
                          ...PatientProfileHelpers.bloodTypes.map(
                            (String b) => DropdownMenuItem<String?>(
                              value: b,
                              child: Text(b),
                            ),
                          ),
                        ],
                        onChanged: (String? v) =>
                            setState(() => _onboardingBloodType = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TagChipEditor(
                  label: getTranslated('drug_allergies', context) ??
                      'Drug Allergies',
                  hint: getTranslated('add_drug_allergy_hint', context) ??
                      'e.g. Penicillin, Sulfa',
                  values: _onboardingDrugAllergies,
                  onChanged: (List<String> v) =>
                      setState(() => _onboardingDrugAllergies = v),
                  chipColor: AppPalette.error,
                  icon: Icons.warning_amber_rounded,
                  suggestions: isArabic
                      ? PatientProfileHelpers.commonDrugAllergiesAr
                      : PatientProfileHelpers.commonDrugAllergiesEn,
                ),
                const SizedBox(height: 16),
                TagChipEditor(
                  label: getTranslated('chronic_conditions', context) ??
                      'Chronic Conditions',
                  hint: getTranslated('add_chronic_condition_hint', context) ??
                      'e.g. Hypertension, Diabetes',
                  values: _onboardingChronicConditions,
                  onChanged: (List<String> v) =>
                      setState(() => _onboardingChronicConditions = v),
                  chipColor: AppPalette.warning,
                  icon: Icons.monitor_heart_outlined,
                  suggestions: isArabic
                      ? PatientProfileHelpers.commonChronicConditionsAr
                      : PatientProfileHelpers.commonChronicConditionsEn,
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppPalette.tint(context),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppPalette.primary.withValues(alpha: .22),
                    ),
                  ),
                  child: SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    activeTrackColor: AppPalette.success,
                    title: Text(
                      getTranslated('share_with_pharmacist', context) ??
                          'Share with M3aak Pharmacist',
                      style: textBold.copyWith(fontSize: 14),
                    ),
                    subtitle: Text(
                      getTranslated('share_with_pharmacist_desc', context) ??
                          'Optional (OFF by default). Lets M3aak pharmacists verify allergies & drug interactions.',
                      style: textRegular.copyWith(fontSize: 12, height: 1.4),
                    ),
                    value: _onboardingShareWithPharmacist,
                    onChanged: (bool v) =>
                        setState(() => _onboardingShareWithPharmacist = v),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: ctrl.isSavingProfile ? null : _submitOnboarding,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppPalette.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: ctrl.isSavingProfile
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check_circle_outline_rounded),
                    label: Text(
                      getTranslated('activate_health_file', context) ??
                          'Activate My Health File',
                      style: textBold.copyWith(
                        color: Colors.white,
                        fontSize: Dimensions.fontSizeLarge,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainHealthFileView(
    BuildContext context,
    PatientProfileController ctrl,
  ) {
    final PatientProfileModel? activeProfile = ctrl.activeProfile;
    final PatientProfileDetailModel? detail = ctrl.currentDetail;

    if (activeProfile == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final int activeMedsCount =
        detail?.activeMedications.length ?? activeProfile.activeMedicationsCount;
    final int docsAndRxCount = detail != null
        ? (detail.documents.length + detail.prescriptions.length)
        : activeProfile.documentsCount;
    final ChronicAlertsSummaryModel? alertsSummary = ctrl.alertsSummary;

    return NestedScrollView(
      headerSliverBuilder: (BuildContext context, bool innerBoxIsScrolled) {
        return <Widget>[
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _FamilyProfileSwitcher(
                  profiles: ctrl.profiles,
                  activeProfileId: activeProfile.id,
                  onSelect: (int id) => ctrl.selectProfile(id),
                  onAddMember: () => ProfileFormSheet.show(context),
                ),
                if (alertsSummary != null && alertsSummary.hasAlerts)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                    child: ChronicAlertsBannerWidget(summary: alertsSummary),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: _MedicalSafetySummaryCard(
                    profile: detail?.profile ?? activeProfile,
                    isExportingPdf: ctrl.isExportingPdf,
                    isSavingProfile: ctrl.isSavingProfile,
                    onEdit: () => ProfileFormSheet.show(
                      context,
                      existingProfile: detail?.profile ?? activeProfile,
                    ),
                    onTogglePharmacistShare: (bool value) =>
                        ctrl.toggleShareWithPharmacist(
                      detail?.profile ?? activeProfile,
                      value,
                    ),
                    onShareWithDoctor: () => DoctorShareSheet.show(context),
                    onExportPdf: () =>
                        _handleExportPdf(detail?.profile ?? activeProfile),
                  ),
                ),
              ],
            ),
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: _PinnedTabBarDelegate(
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              child: TabBar(
                controller: _tabController,
                labelColor: AppPalette.brandInk(context),
                unselectedLabelColor: Theme.of(context).hintColor,
                indicatorColor: AppPalette.primary,
                indicatorWeight: 3,
                labelStyle: textBold.copyWith(fontSize: 13),
                unselectedLabelStyle: textMedium.copyWith(fontSize: 13),
                tabs: <Widget>[
                  Tab(
                    text:
                        '${getTranslated('tab_medications', context) ?? 'Medications'} ($activeMedsCount)',
                  ),
                  Tab(
                    text:
                        '${getTranslated('tab_reports_rx', context) ?? 'Reports & Rx'} ($docsAndRxCount)',
                  ),
                  Tab(
                    text: getTranslated('tab_doctor_share', context) ??
                        'Doctor Share',
                  ),
                ],
              ),
            ),
          ),
        ];
      },
      body: ctrl.isLoadingDetail && detail == null
          ? const Center(child: CircularProgressIndicator())
          : detail == null
              ? Center(
                  child: ElevatedButton.icon(
                    onPressed: () => ctrl.loadProfileDetail(activeProfile.id),
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(getTranslated('retry', context) ?? 'Retry'),
                  ),
                )
              : TabBarView(
                  controller: _tabController,
                  children: <Widget>[
                    MedicationsTabWidget(detail: detail),
                    ReportsPrescriptionsTabWidget(detail: detail),
                    DoctorSharePrivacyTabWidget(detail: detail),
                  ],
                ),
    );
  }
}

class _HeroBenefitPill extends StatelessWidget {
  final IconData icon;
  final String text;
  const _HeroBenefitPill({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .16),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, color: AppPalette.secondary, size: 15),
          const SizedBox(width: 6),
          Text(
            text,
            style: textMedium.copyWith(color: Colors.white, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _FamilyProfileSwitcher extends StatelessWidget {
  final List<PatientProfileModel> profiles;
  final int activeProfileId;
  final ValueChanged<int> onSelect;
  final VoidCallback onAddMember;

  const _FamilyProfileSwitcher({
    required this.profiles,
    required this.activeProfileId,
    required this.onSelect,
    required this.onAddMember,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 62,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        itemCount: profiles.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (BuildContext context, int index) {
          if (index == profiles.length) {
            return InkWell(
              onTap: onAddMember,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: AppPalette.tint(context),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppPalette.primary.withValues(alpha: .35),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      Icons.person_add_alt_1_rounded,
                      size: 18,
                      color: AppPalette.brandInk(context),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      getTranslated('add_member', context) ?? 'Add Member',
                      style: textBold.copyWith(
                        fontSize: 12.5,
                        color: AppPalette.brandInk(context),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          final PatientProfileModel member = profiles[index];
          final bool selected = member.id == activeProfileId;

          return InkWell(
            onTap: () => onSelect(member.id),
            borderRadius: BorderRadius.circular(20),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                gradient: selected ? AppPalette.brandGradient : null,
                color: selected ? null : Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: selected
                      ? Colors.transparent
                      : AppPalette.glassBorder(context),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  CircleAvatar(
                    radius: 13,
                    backgroundColor: selected
                        ? Colors.white.withValues(alpha: .22)
                        : AppPalette.tint(context),
                    child: Text(
                      member.fullName.isNotEmpty
                          ? member.fullName.characters.first.toUpperCase()
                          : '?',
                      style: textBold.copyWith(
                        fontSize: 11,
                        color: selected
                            ? Colors.white
                            : AppPalette.brandInk(context),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    member.fullName,
                    style: textBold.copyWith(
                      fontSize: 12.5,
                      color: selected
                          ? Colors.white
                          : Theme.of(context).textTheme.bodyLarge?.color,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? Colors.white.withValues(alpha: .2)
                          : AppPalette.tint(context),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      PatientProfileHelpers.relationLabel(
                        context,
                        member.relation,
                      ),
                      style: textMedium.copyWith(
                        fontSize: 10.5,
                        color: selected
                            ? Colors.white
                            : AppPalette.brandInk(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MedicalSafetySummaryCard extends StatelessWidget {
  final PatientProfileModel profile;
  final bool isExportingPdf;
  final bool isSavingProfile;
  final VoidCallback onEdit;
  final ValueChanged<bool> onTogglePharmacistShare;
  final VoidCallback onShareWithDoctor;
  final VoidCallback onExportPdf;

  const _MedicalSafetySummaryCard({
    required this.profile,
    required this.isExportingPdf,
    required this.isSavingProfile,
    required this.onEdit,
    required this.onTogglePharmacistShare,
    required this.onShareWithDoctor,
    required this.onExportPdf,
  });

  @override
  Widget build(BuildContext context) {
    final bool hasEmergency =
        (profile.emergencyContactName ?? '').isNotEmpty ||
            (profile.emergencyContactPhone ?? '').isNotEmpty;

    return GlassContainer(
      blur: false,
      radius: 24,
      padding: const EdgeInsets.all(16),
      borderColor: profile.drugAllergies.isNotEmpty
          ? AppPalette.error.withValues(alpha: .35)
          : AppPalette.glassBorder(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  gradient: AppPalette.brandGradient,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Center(
                  child: Text(
                    profile.fullName.isNotEmpty
                        ? profile.fullName.characters.first.toUpperCase()
                        : '?',
                    style: textBold.copyWith(color: Colors.white, fontSize: 19),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      profile.fullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textBold.copyWith(
                        fontSize: Dimensions.fontSizeExtraLarge,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: <Widget>[
                        if (profile.bloodType != null)
                          _VitalPill(
                            text: profile.bloodType!,
                            icon: Icons.bloodtype_rounded,
                            color: AppPalette.error,
                          ),
                        if (profile.ageYears != null)
                          _VitalPill(
                            text:
                                '${profile.ageYears} ${getTranslated('years_old', context) ?? 'yrs'}',
                            icon: Icons.cake_outlined,
                            color: AppPalette.info,
                          ),
                        if (profile.weightKg != null)
                          _VitalPill(
                            text:
                                '${profile.weightKg!.toStringAsFixed(profile.weightKg! % 1 == 0 ? 0 : 1)} ${getTranslated('kg_unit', context) ?? 'kg'}',
                            color: AppPalette.primaryLight,
                          ),
                        if (profile.heightCm != null)
                          _VitalPill(
                            text:
                                '${profile.heightCm!.toStringAsFixed(0)} ${getTranslated('cm_unit', context) ?? 'cm'}',
                            color: AppPalette.primaryLight,
                          ),
                        if (profile.isPregnant)
                          _VitalPill(
                            text: getTranslated('is_pregnant', context) ??
                                'Pregnant',
                            icon: Icons.pregnant_woman_rounded,
                            color: AppPalette.accent,
                          ),
                        if (profile.isBreastfeeding)
                          _VitalPill(
                            text: getTranslated('is_breastfeeding', context) ??
                                'Breastfeeding',
                            icon: Icons.child_care_rounded,
                            color: AppPalette.accent,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: getTranslated('edit', context) ?? 'Edit',
                onPressed: onEdit,
                style: IconButton.styleFrom(
                  backgroundColor: AppPalette.tint(context),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: Icon(
                  Icons.edit_outlined,
                  size: 19,
                  color: AppPalette.brandInk(context),
                ),
              ),
            ],
          ),
          if (profile.drugAllergies.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                const Icon(
                  Icons.warning_amber_rounded,
                  size: 16,
                  color: AppPalette.error,
                ),
                const SizedBox(width: 5),
                Text(
                  getTranslated('drug_allergies', context) ?? 'Drug Allergies',
                  style: textBold.copyWith(
                    fontSize: 12.5,
                    color: AppPalette.error,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: profile.drugAllergies
                  .map(
                    (String allergy) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppPalette.error.withValues(alpha: .14),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppPalette.error.withValues(alpha: .4),
                        ),
                      ),
                      child: Text(
                        allergy,
                        style: textBold.copyWith(
                          fontSize: 12,
                          color: AppPalette.error,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
          if (profile.chronicConditions.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                const Icon(
                  Icons.monitor_heart_outlined,
                  size: 16,
                  color: AppPalette.warning,
                ),
                const SizedBox(width: 5),
                Text(
                  getTranslated('chronic_conditions', context) ??
                      'Chronic Conditions',
                  style: textBold.copyWith(
                    fontSize: 12.5,
                    color: AppPalette.warning,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: profile.chronicConditions
                  .map(
                    (String cond) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppPalette.warning.withValues(alpha: .16),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppPalette.warning.withValues(alpha: .42),
                        ),
                      ),
                      child: Text(
                        cond,
                        style: textBold.copyWith(
                          fontSize: 12,
                          color: AppPalette.isDark(context)
                              ? AppPalette.warning
                              : const Color(0xFFB45309),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
          if (profile.foodAllergies.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: profile.foodAllergies
                  .map(
                    (String food) => _VitalPill(
                      text: food,
                      icon: Icons.restaurant_outlined,
                      color: AppPalette.info,
                    ),
                  )
                  .toList(),
            ),
          ],
          if (hasEmergency) ...<Widget>[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor.withValues(alpha: .6),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppPalette.glassBorder(context)),
              ),
              child: Row(
                children: <Widget>[
                  const Icon(
                    Icons.emergency_rounded,
                    size: 16,
                    color: AppPalette.error,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${getTranslated('emergency_contact', context) ?? 'Emergency'}: ${profile.emergencyContactName ?? ''} ${profile.emergencyContactPhone ?? ''}'
                          .trim(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textRegular.copyWith(fontSize: 12),
                    ),
                  ),
                  if ((profile.emergencyContactPhone ?? '').isNotEmpty)
                    InkWell(
                      onTap: () => PatientProfileHelpers.openUrlExternal(
                        'tel:${profile.emergencyContactPhone}',
                      ),
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(
                          Icons.call_rounded,
                          size: 17,
                          color: AppPalette.success,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            decoration: BoxDecoration(
              color: profile.shareWithPharmacist
                  ? AppPalette.success.withValues(alpha: .10)
                  : AppPalette.tint(context),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  profile.shareWithPharmacist
                      ? Icons.verified_user_rounded
                      : Icons.privacy_tip_outlined,
                  size: 17,
                  color: profile.shareWithPharmacist
                      ? AppPalette.success
                      : Theme.of(context).hintColor,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    getTranslated('share_with_pharmacist', context) ??
                        'Share with M3aak Pharmacist',
                    style: textMedium.copyWith(fontSize: 12.5),
                  ),
                ),
                Switch.adaptive(
                  value: profile.shareWithPharmacist,
                  activeTrackColor: AppPalette.success,
                  onChanged: isSavingProfile ? null : onTogglePharmacistShare,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                flex: 3,
                child: PressableScale(
                  onTap: onShareWithDoctor,
                  child: Container(
                    height: 46,
                    decoration: BoxDecoration(
                      gradient: AppPalette.brandGradient,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: AppPalette.primary.withValues(alpha: .28),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        const Icon(
                          Icons.qr_code_2_rounded,
                          color: Colors.white,
                          size: 19,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            getTranslated('share_with_doctor_qr', context) ??
                                'Share with Doctor (QR)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textBold.copyWith(
                              color: Colors.white,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: OutlinedButton.icon(
                  onPressed: isExportingPdf ? null : onExportPdf,
                  icon: isExportingPdf
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          Icons.picture_as_pdf_rounded,
                          size: 18,
                          color: AppPalette.brandInk(context),
                        ),
                  label: Text(
                    getTranslated('export_pdf', context) ?? 'Export PDF',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textBold.copyWith(
                      fontSize: 12.5,
                      color: AppPalette.brandInk(context),
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                    backgroundColor: AppPalette.tint(context),
                    side: BorderSide(
                      color: AppPalette.primary.withValues(alpha: .30),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _VitalPill extends StatelessWidget {
  final String text;
  final IconData? icon;
  final Color color;

  const _VitalPill({
    required this.text,
    required this.color,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 3),
          ],
          Text(
            text,
            style: textBold.copyWith(fontSize: 11.5, color: color),
          ),
        ],
      ),
    );
  }
}

class _PinnedTabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar child;
  final Color backgroundColor;

  _PinnedTabBarDelegate({required this.child, required this.backgroundColor});

  @override
  double get minExtent => child.preferredSize.height;

  @override
  double get maxExtent => child.preferredSize.height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      color: backgroundColor,
      child: child,
    );
  }

  @override
  bool shouldRebuild(_PinnedTabBarDelegate oldDelegate) {
    return oldDelegate.child != child ||
        oldDelegate.backgroundColor != backgroundColor;
  }
}
