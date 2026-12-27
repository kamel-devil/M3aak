import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/controllers/patient_profile_controller.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/domain/models/patient_profile_model.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/widgets/patient_profile_helpers.dart';
import 'package:kk_thotix_m3aak/localization/controllers/localization_controller.dart';
import 'package:kk_thotix_m3aak/localization/language_constrants.dart';
import 'package:kk_thotix_m3aak/theme/app_palette.dart';
import 'package:kk_thotix_m3aak/utill/custom_themes.dart';
import 'package:kk_thotix_m3aak/utill/dimensions.dart';
import 'package:provider/provider.dart';

class ProfileFormSheet extends StatefulWidget {
  final PatientProfileModel? existingProfile;
  final String? initialFullName;

  const ProfileFormSheet({
    super.key,
    this.existingProfile,
    this.initialFullName,
  });

  static Future<bool?> show(
    BuildContext context, {
    PatientProfileModel? existingProfile,
    String? initialFullName,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ProfileFormSheet(
        existingProfile: existingProfile,
        initialFullName: initialFullName,
      ),
    );
  }

  @override
  State<ProfileFormSheet> createState() => _ProfileFormSheetState();
}

class _ProfileFormSheetState extends State<ProfileFormSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _weightController;
  late final TextEditingController _heightController;
  late final TextEditingController _emergencyNameController;
  late final TextEditingController _emergencyPhoneController;
  late final TextEditingController _notesController;

  late String _relation;
  String? _gender;
  String? _dateOfBirth;
  String? _bloodType;
  late bool _isPregnant;
  late bool _isBreastfeeding;
  late bool _shareWithPharmacist;
  late List<String> _drugAllergies;
  late List<String> _foodAllergies;
  late List<String> _chronicConditions;

  bool get _isEditing => widget.existingProfile != null;

  @override
  void initState() {
    super.initState();
    final PatientProfileModel? p = widget.existingProfile;
    _nameController = TextEditingController(
      text: p?.fullName ?? widget.initialFullName ?? '',
    );
    _weightController = TextEditingController(
      text: p?.weightKg != null ? p!.weightKg!.toString() : '',
    );
    _heightController = TextEditingController(
      text: p?.heightCm != null ? p!.heightCm!.toString() : '',
    );
    _emergencyNameController = TextEditingController(
      text: p?.emergencyContactName ?? '',
    );
    _emergencyPhoneController = TextEditingController(
      text: p?.emergencyContactPhone ?? '',
    );
    _notesController = TextEditingController(text: p?.medicalNotes ?? '');

    _relation = p?.relation ?? 'other';
    final String? rawGender = p?.gender?.trim().toLowerCase();
    _gender = (rawGender == 'male' || rawGender == 'female') ? rawGender : null;
    _dateOfBirth = p?.dateOfBirth;
    final String? rawBlood = p?.bloodType?.trim().toUpperCase();
    _bloodType = (rawBlood != null &&
            PatientProfileHelpers.bloodTypes.contains(rawBlood))
        ? rawBlood
        : null;
    _isPregnant = p?.isPregnant ?? false;
    _isBreastfeeding = p?.isBreastfeeding ?? false;
    _shareWithPharmacist = p?.shareWithPharmacist ?? false;
    _drugAllergies = List<String>.from(p?.drugAllergies ?? const <String>[]);
    _foodAllergies = List<String>.from(p?.foodAllergies ?? const <String>[]);
    _chronicConditions =
        List<String>.from(p?.chronicConditions ?? const <String>[]);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _weightController.dispose();
    _heightController.dispose();
    _emergencyNameController.dispose();
    _emergencyPhoneController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDob() async {
    final DateTime now = DateTime.now();
    final DateTime firstDate = DateTime(1910);
    final DateTime rawInitial =
        DateTime.tryParse(_dateOfBirth ?? '') ?? DateTime(now.year - 30, 1, 1);
    final DateTime safeInitial = rawInitial.isBefore(firstDate)
        ? firstDate
        : (rawInitial.isAfter(now) ? now : rawInitial);
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: safeInitial,
      firstDate: firstDate,
      lastDate: now,
    );
    if (picked != null && mounted) {
      setState(() {
        _dateOfBirth = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final PatientProfileController ctrl =
        Provider.of<PatientProfileController>(context, listen: false);

    final Map<String, dynamic> body = <String, dynamic>{
      'full_name': _nameController.text.trim(),
      'relation': _relation,
      'gender': _gender,
      'date_of_birth': _dateOfBirth,
      'blood_type': _bloodType,
      'weight_kg': double.tryParse(_weightController.text.trim()),
      'height_cm': double.tryParse(_heightController.text.trim()),
      'is_pregnant': _gender == 'female' ? _isPregnant : false,
      'is_breastfeeding': _gender == 'female' ? _isBreastfeeding : false,
      'chronic_conditions': _chronicConditions,
      'drug_allergies': _drugAllergies,
      'food_allergies': _foodAllergies,
      'emergency_contact_name': _emergencyNameController.text.trim().isEmpty
          ? null
          : _emergencyNameController.text.trim(),
      'emergency_contact_phone': _emergencyPhoneController.text.trim().isEmpty
          ? null
          : _emergencyPhoneController.text.trim(),
      'medical_notes': _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      'share_with_pharmacist': _shareWithPharmacist,
    };

    final bool ok = _isEditing
        ? await ctrl.updateProfile(widget.existingProfile!.id, body)
        : await ctrl.createProfile(body);

    if (ok && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _confirmDelete() async {
    final PatientProfileModel? profile = widget.existingProfile;
    if (profile == null) return;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          getTranslated('delete_patient_profile_title', ctx) ??
              'Delete Health Profile?',
        ),
        content: Text(
          getTranslated('delete_patient_profile_confirm', ctx) ??
              'This permanently deletes this member\'s medications, uploaded reports, and share links.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(getTranslated('cancel', ctx) ?? 'Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              getTranslated('delete', ctx) ?? 'Delete',
              style: const TextStyle(color: AppPalette.error),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final bool ok =
          await Provider.of<PatientProfileController>(context, listen: false)
              .deleteProfile(profile.id);
      if (ok && mounted) {
        Navigator.of(context).pop(true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isArabic = Provider.of<LocalizationController>(
          context,
          listen: false,
        ).locale.languageCode ==
        'ar';

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.9,
        maxChildSize: 0.95,
        minChildSize: 0.55,
        builder: (BuildContext context, ScrollController scrollController) {
          return Column(
            children: <Widget>[
              const SizedBox(height: 10),
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(context).dividerColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 12, 8),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        _isEditing
                            ? (getTranslated('edit_health_profile', context) ??
                                'Edit Health Profile')
                            : (getTranslated('add_family_member', context) ??
                                'Add Family Member'),
                        style: textBold.copyWith(
                          fontSize: Dimensions.fontSizeExtraLarge,
                        ),
                      ),
                    ),
                    if (_isEditing)
                      IconButton(
                        tooltip: getTranslated('delete', context) ?? 'Delete',
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: AppPalette.error,
                        ),
                        onPressed: _confirmDelete,
                      ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: Form(
                  key: _formKey,
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
                    children: <Widget>[
                      TextFormField(
                        controller: _nameController,
                        decoration: InputDecoration(
                          labelText:
                              getTranslated('patient_full_name', context) ??
                                  'Full Name',
                          prefixIcon: const Icon(Icons.person_outline_rounded),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        validator: (String? v) {
                          if (v == null || v.trim().isEmpty) {
                            return getTranslated(
                                  'please_enter_full_name',
                                  context,
                                ) ??
                                'Please enter full name';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      Text(
                        getTranslated('patient_relation', context) ??
                            'Relation',
                        style: textBold.copyWith(
                          fontSize: Dimensions.fontSizeDefault,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: PatientProfileHelpers.relations
                            .map(
                              (String rel) => ChoiceChip(
                                label: Text(
                                  PatientProfileHelpers.relationLabel(
                                    context,
                                    rel,
                                  ),
                                ),
                                selected: _relation == rel,
                                selectedColor:
                                    AppPalette.primary.withValues(alpha: .18),
                                onSelected: (_) =>
                                    setState(() => _relation = rel),
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: DropdownButtonFormField<String?>(
                              initialValue: _gender,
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
                                    getTranslated('female', context) ??
                                        'Female',
                                  ),
                                ),
                              ],
                              onChanged: (String? v) {
                                setState(() {
                                  _gender = v;
                                  if (_gender != 'female') {
                                    _isPregnant = false;
                                    _isBreastfeeding = false;
                                  }
                                });
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: DropdownButtonFormField<String?>(
                              initialValue: _bloodType,
                              decoration: InputDecoration(
                                labelText:
                                    getTranslated('blood_type', context) ??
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
                                  setState(() => _bloodType = v),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      InkWell(
                        onTap: _pickDob,
                        borderRadius: BorderRadius.circular(14),
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText:
                                getTranslated('date_of_birth', context) ??
                                    'Date of Birth',
                            prefixIcon: const Icon(Icons.cake_outlined),
                            suffixIcon: _dateOfBirth != null
                                ? IconButton(
                                    icon: const Icon(Icons.clear_rounded),
                                    onPressed: () =>
                                        setState(() => _dateOfBirth = null),
                                  )
                                : const Icon(Icons.calendar_today_rounded),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Text(
                            _dateOfBirth ??
                                (getTranslated('select_date', context) ??
                                    'Select date'),
                            style: textRegular.copyWith(
                              color: _dateOfBirth == null
                                  ? Theme.of(context).hintColor
                                  : Theme.of(context)
                                      .textTheme
                                      .bodyLarge
                                      ?.color,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: TextFormField(
                              controller: _weightController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: InputDecoration(
                                labelText:
                                    getTranslated('weight_kg', context) ??
                                        'Weight (kg)',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: _heightController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: InputDecoration(
                                labelText:
                                    getTranslated('height_cm', context) ??
                                        'Height (cm)',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_gender == 'female') ...<Widget>[
                        const SizedBox(height: 10),
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          activeTrackColor: AppPalette.accent,
                          title: Text(
                            getTranslated('is_pregnant', context) ?? 'Pregnant',
                            style: textMedium,
                          ),
                          value: _isPregnant,
                          onChanged: (bool v) =>
                              setState(() => _isPregnant = v),
                        ),
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          activeTrackColor: AppPalette.accent,
                          title: Text(
                            getTranslated('is_breastfeeding', context) ??
                                'Breastfeeding',
                            style: textMedium,
                          ),
                          value: _isBreastfeeding,
                          onChanged: (bool v) =>
                              setState(() => _isBreastfeeding = v),
                        ),
                      ],
                      const SizedBox(height: 16),
                      TagChipEditor(
                        label: getTranslated('drug_allergies', context) ??
                            'Drug Allergies',
                        hint: getTranslated('add_drug_allergy_hint', context) ??
                            'e.g. Penicillin, Sulfa',
                        values: _drugAllergies,
                        onChanged: (List<String> v) =>
                            setState(() => _drugAllergies = v),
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
                        hint: getTranslated(
                              'add_chronic_condition_hint',
                              context,
                            ) ??
                            'e.g. Hypertension, Diabetes',
                        values: _chronicConditions,
                        onChanged: (List<String> v) =>
                            setState(() => _chronicConditions = v),
                        chipColor: AppPalette.warning,
                        icon: Icons.monitor_heart_outlined,
                        suggestions: isArabic
                            ? PatientProfileHelpers.commonChronicConditionsAr
                            : PatientProfileHelpers.commonChronicConditionsEn,
                      ),
                      const SizedBox(height: 16),
                      TagChipEditor(
                        label: getTranslated('food_allergies', context) ??
                            'Food Allergies',
                        hint: getTranslated('add_food_allergy_hint', context) ??
                            'e.g. Peanuts, Lactose',
                        values: _foodAllergies,
                        onChanged: (List<String> v) =>
                            setState(() => _foodAllergies = v),
                        chipColor: AppPalette.info,
                        icon: Icons.restaurant_outlined,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        getTranslated('emergency_contact', context) ??
                            'Emergency Contact',
                        style: textBold.copyWith(
                          fontSize: Dimensions.fontSizeDefault,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: TextFormField(
                              controller: _emergencyNameController,
                              decoration: InputDecoration(
                                labelText: getTranslated(
                                      'emergency_contact_name',
                                      context,
                                    ) ??
                                    'Contact Name',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: _emergencyPhoneController,
                              keyboardType: TextInputType.phone,
                              decoration: InputDecoration(
                                labelText: getTranslated(
                                      'emergency_contact_phone',
                                      context,
                                    ) ??
                                    'Phone',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _notesController,
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: getTranslated('medical_notes', context) ??
                              'Additional Medical Notes',
                          alignLabelWithHint: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppPalette.tint(context),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppPalette.primary.withValues(alpha: .25),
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
                            getTranslated(
                                  'share_with_pharmacist_desc',
                                  context,
                                ) ??
                                'Optional. Allows M3aak pharmacists to check allergies and drug interactions when reviewing your prescriptions.',
                            style: textRegular.copyWith(
                              fontSize: 12,
                              height: 1.4,
                            ),
                          ),
                          value: _shareWithPharmacist,
                          onChanged: (bool v) =>
                              setState(() => _shareWithPharmacist = v),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
                  child: Consumer<PatientProfileController>(
                    builder: (BuildContext context, PatientProfileController c,
                        _) {
                      return SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: c.isSavingProfile ? null : _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppPalette.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: c.isSavingProfile
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  getTranslated('save', context) ?? 'Save',
                                  style: textBold.copyWith(
                                    color: Colors.white,
                                    fontSize: Dimensions.fontSizeLarge,
                                  ),
                                ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
