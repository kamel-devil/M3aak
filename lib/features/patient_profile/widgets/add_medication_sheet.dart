import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:kk_thotix_m3aak/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/controllers/patient_profile_controller.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/domain/models/patient_profile_model.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/widgets/patient_profile_helpers.dart';
import 'package:kk_thotix_m3aak/localization/language_constrants.dart';
import 'package:kk_thotix_m3aak/theme/app_palette.dart';
import 'package:kk_thotix_m3aak/utill/custom_themes.dart';
import 'package:kk_thotix_m3aak/utill/dimensions.dart';
import 'package:provider/provider.dart';

class AddMedicationSheet extends StatefulWidget {
  final PatientMedicationModel? existingMedication;

  const AddMedicationSheet({super.key, this.existingMedication});

  static Future<bool?> show(
    BuildContext context, {
    PatientMedicationModel? existingMedication,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddMedicationSheet(
        existingMedication: existingMedication,
      ),
    );
  }

  @override
  State<AddMedicationSheet> createState() => _AddMedicationSheetState();
}

class _AddMedicationSheetState extends State<AddMedicationSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _ingredientController;
  late final TextEditingController _dosageController;
  late final TextEditingController _frequencyController;
  late final TextEditingController _quantityController;
  late final TextEditingController _refillIntervalController;
  late final TextEditingController _noteController;

  static const List<int> _intervalPresets = <int>[14, 21, 28, 30, 60, 90];
  static const List<int> _remindBeforePresets = <int>[1, 3, 5, 7];
  static const List<int> _preferredHourPresets = <int>[9, 10, 12, 18, 20];
  static const int _maxDoseTimes = 4;

  int? _linkedProductId;
  late bool _isChronic;
  late String _status;
  String? _startedAt;
  String? _nextRefillDate;
  late bool _refillReminderEnabled;
  late int _remindBeforeDays;
  late int _reminderPreferredHour;
  late bool _doseReminderEnabled;
  late List<String> _doseTimes;
  Timer? _debounce;
  bool _suppressSearch = false;

  bool get _isEditing => widget.existingMedication != null;

  @override
  void initState() {
    super.initState();
    final PatientMedicationModel? med = widget.existingMedication;
    _nameController = TextEditingController(text: med?.medicineName ?? '');
    _ingredientController =
        TextEditingController(text: med?.activeIngredient ?? '');
    _dosageController = TextEditingController(text: med?.dosage ?? '');
    _frequencyController = TextEditingController(text: med?.frequency ?? '');
    _quantityController = TextEditingController(text: med?.quantity ?? '');
    _refillIntervalController = TextEditingController(
      text: med?.refillIntervalDays != null
          ? med!.refillIntervalDays.toString()
          : '30',
    );
    _noteController = TextEditingController(text: med?.patientNote ?? '');

    _linkedProductId = med?.productId;
    _isChronic = med?.isChronic ?? false;
    _status = med?.status ?? 'active';
    _startedAt = med?.startedAt;
    _nextRefillDate = med?.nextRefillDate;
    _refillReminderEnabled = med?.refillReminderEnabled ?? true;
    _remindBeforeDays = (med?.remindBeforeDays ?? 3).clamp(1, 14);
    _reminderPreferredHour = (med?.reminderPreferredHour ?? 10).clamp(8, 21);
    _doseReminderEnabled = med?.doseReminderEnabled ?? false;
    _doseTimes = List<String>.from(med?.doseTimes ?? const <String>[])..sort();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Provider.of<PatientProfileController>(context, listen: false)
            .clearMedicineSuggestions();
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _nameController.dispose();
    _ingredientController.dispose();
    _dosageController.dispose();
    _frequencyController.dispose();
    _quantityController.dispose();
    _refillIntervalController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _onMedicineQueryChanged(String value) {
    if (_suppressSearch) return;
    _linkedProductId = null;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 320), () {
      if (!mounted) return;
      Provider.of<PatientProfileController>(context, listen: false)
          .searchMedicines(value);
    });
  }

  void _selectSuggestion(MedicineSuggestionModel suggestion) {
    _suppressSearch = true;
    _nameController.text = suggestion.name;
    _linkedProductId = suggestion.id;
    _suppressSearch = false;
    Provider.of<PatientProfileController>(context, listen: false)
        .clearMedicineSuggestions();
    setState(() {});
  }

  DateTime _clampDate(DateTime value, DateTime firstDate, DateTime lastDate) {
    if (value.isBefore(firstDate)) return firstDate;
    if (value.isAfter(lastDate)) return lastDate;
    return value;
  }

  Future<void> _pickStartedDate() async {
    final DateTime now = DateTime.now();
    final DateTime firstDate = DateTime(2000);
    final DateTime lastDate = DateTime(now.year + 2);
    final DateTime initial =
        _clampDate(DateTime.tryParse(_startedAt ?? '') ?? now, firstDate, lastDate);
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (picked != null && mounted) {
      setState(() {
        _startedAt = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  Future<void> _pickNextRefillDate() async {
    final DateTime now = DateTime.now();
    final DateTime firstDate = DateTime(now.year - 1);
    final DateTime lastDate = DateTime(now.year + 3);
    final int intervalDays =
        (int.tryParse(_refillIntervalController.text.trim()) ?? 30)
            .clamp(1, 365);
    final DateTime rawInitial = DateTime.tryParse(_nextRefillDate ?? '') ??
        now.add(Duration(days: intervalDays));
    final DateTime initial = _clampDate(rawInitial, firstDate, lastDate);
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (picked != null && mounted) {
      setState(() {
        _nextRefillDate = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  Future<void> _addDoseTime() async {
    if (_doseTimes.length >= _maxDoseTimes) return;
    final TimeOfDay initial = _doseTimes.isEmpty
        ? const TimeOfDay(hour: 8, minute: 0)
        : const TimeOfDay(hour: 20, minute: 0);
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: initial,
    );
    if (picked == null || !mounted) return;
    final String formatted =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    if (!_doseTimes.contains(formatted)) {
      setState(() {
        _doseTimes = <String>[..._doseTimes, formatted]..sort();
      });
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_doseReminderEnabled && _doseTimes.isEmpty) {
      showCustomSnackBar(
        getTranslated('please_add_dose_time', context) ??
            'Please add at least one daily dose time',
        context,
        isError: true,
      );
      return;
    }

    final PatientProfileController ctrl =
        Provider.of<PatientProfileController>(context, listen: false);

    final int? refillDays = _isChronic
        ? int.tryParse(_refillIntervalController.text.trim())
        : null;

    final Map<String, dynamic> body = <String, dynamic>{
      'medicine_name': _nameController.text.trim(),
      if (_linkedProductId != null) 'product_id': _linkedProductId,
      if (_ingredientController.text.trim().isNotEmpty)
        'active_ingredient': _ingredientController.text.trim(),
      if (_dosageController.text.trim().isNotEmpty)
        'dosage': _dosageController.text.trim(),
      if (_frequencyController.text.trim().isNotEmpty)
        'frequency': _frequencyController.text.trim(),
      if (_quantityController.text.trim().isNotEmpty)
        'quantity': _quantityController.text.trim(),
      'is_chronic': _isChronic,
      if (refillDays != null && refillDays > 0)
        'refill_interval_days': refillDays,
      if (_isChronic && _nextRefillDate != null && _nextRefillDate!.isNotEmpty)
        'next_refill_date': _nextRefillDate,
      'refill_reminder_enabled': _isChronic ? _refillReminderEnabled : false,
      if (_isChronic) 'remind_before_days': _remindBeforeDays.clamp(1, 14),
      if (_isChronic)
        'reminder_preferred_hour': _reminderPreferredHour.clamp(8, 21),
      'dose_reminder_enabled': _doseReminderEnabled,
      'dose_times': _doseTimes,
      'status': _status,
      if (_startedAt != null && _startedAt!.isNotEmpty) 'started_at': _startedAt,
      if (_noteController.text.trim().isNotEmpty)
        'patient_note': _noteController.text.trim(),
    };

    final bool ok = _isEditing
        ? await ctrl.updateMedication(widget.existingMedication!.id, body)
        : await ctrl.addMedication(body);

    if (ok && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<String> frequencyPresets = <String>[
      getTranslated('freq_once_daily', context) ?? 'Once daily',
      getTranslated('freq_twice_daily', context) ?? 'Twice daily',
      getTranslated('freq_three_daily', context) ?? '3 times daily',
      getTranslated('freq_as_needed', context) ?? 'As needed',
    ];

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
        initialChildSize: 0.88,
        maxChildSize: 0.95,
        minChildSize: 0.5,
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
                            ? (getTranslated('edit_medication', context) ??
                                'Edit Medication')
                            : (getTranslated('add_medication', context) ??
                                'Add Medication'),
                        style: textBold.copyWith(
                          fontSize: Dimensions.fontSizeExtraLarge,
                        ),
                      ),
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
                        onChanged: _onMedicineQueryChanged,
                        decoration: InputDecoration(
                          labelText:
                              getTranslated('medicine_name', context) ??
                                  'Medicine Name',
                          hintText: getTranslated(
                                'medicine_search_hint',
                                context,
                              ) ??
                              'Search M3aak catalog or type medicine name',
                          prefixIcon: const Icon(Icons.medication_rounded),
                          suffixIcon: _linkedProductId != null
                              ? const Icon(
                                  Icons.verified_rounded,
                                  color: AppPalette.success,
                                )
                              : null,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        validator: (String? v) {
                          if (v == null || v.trim().isEmpty) {
                            return getTranslated(
                                  'please_enter_medicine_name',
                                  context,
                                ) ??
                                'Please enter medicine name';
                          }
                          return null;
                        },
                      ),
                      Consumer<PatientProfileController>(
                        builder: (BuildContext context,
                            PatientProfileController ctrl, _) {
                          if (ctrl.isSearchingMedicines) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 10),
                              child: LinearProgressIndicator(minHeight: 2),
                            );
                          }
                          if (ctrl.medicineSuggestions.isEmpty) {
                            return const SizedBox.shrink();
                          }
                          return Container(
                            margin: const EdgeInsets.only(top: 8),
                            constraints: const BoxConstraints(maxHeight: 210),
                            decoration: BoxDecoration(
                              color: Theme.of(context).cardColor,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: AppPalette.glassBorder(context),
                              ),
                            ),
                            child: ListView.separated(
                              shrinkWrap: true,
                              itemCount: ctrl.medicineSuggestions.length,
                              separatorBuilder: (_, __) =>
                                  const Divider(height: 1),
                              itemBuilder: (BuildContext context, int idx) {
                                final MedicineSuggestionModel item =
                                    ctrl.medicineSuggestions[idx];
                                return ListTile(
                                  dense: true,
                                  leading: Icon(
                                    Icons.local_pharmacy_outlined,
                                    color: AppPalette.brandInk(context),
                                  ),
                                  title: Text(
                                    item.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: textMedium.copyWith(fontSize: 13),
                                  ),
                                  subtitle: item.code != null
                                      ? Text(
                                          item.code!,
                                          style: textRegular.copyWith(
                                            fontSize: 11,
                                            color: Theme.of(context).hintColor,
                                          ),
                                        )
                                      : null,
                                  trailing: const Icon(
                                    Icons.add_circle_outline_rounded,
                                    size: 18,
                                  ),
                                  onTap: () => _selectSuggestion(item),
                                );
                              },
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _ingredientController,
                        decoration: InputDecoration(
                          labelText:
                              getTranslated('active_ingredient', context) ??
                                  'Active Ingredient (Optional)',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: TextFormField(
                              controller: _dosageController,
                              decoration: InputDecoration(
                                labelText:
                                    getTranslated('dosage', context) ??
                                        'Dosage',
                                hintText: 'e.g. 500mg / 1 tab',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: _quantityController,
                              decoration: InputDecoration(
                                labelText:
                                    getTranslated('quantity', context) ??
                                        'Quantity',
                                hintText: 'e.g. 1 box',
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
                        controller: _frequencyController,
                        decoration: InputDecoration(
                          labelText: getTranslated('frequency', context) ??
                              'Frequency',
                          hintText: getTranslated('frequency_hint', context) ??
                              'e.g. Twice daily after meals',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: frequencyPresets
                            .map(
                              (String preset) => ActionChip(
                                label: Text(
                                  preset,
                                  style: textRegular.copyWith(fontSize: 12),
                                ),
                                onPressed: () => setState(
                                  () => _frequencyController.text = preset,
                                ),
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        getTranslated('medication_status', context) ?? 'Status',
                        style: textBold.copyWith(
                          fontSize: Dimensions.fontSizeDefault,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: <String>['active', 'completed', 'stopped']
                            .map(
                              (String st) => ChoiceChip(
                                label: Text(
                                  PatientProfileHelpers.medicationStatusLabel(
                                    context,
                                    st,
                                  ),
                                ),
                                selected: _status == st,
                                selectedColor:
                                    AppPalette.primary.withValues(alpha: .18),
                                onSelected: (_) => setState(() => _status = st),
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppPalette.tint(context),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: AppPalette.primary.withValues(alpha: .18),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            SwitchListTile.adaptive(
                              contentPadding: EdgeInsets.zero,
                              activeTrackColor: AppPalette.primary,
                              title: Text(
                                getTranslated('chronic_medication', context) ??
                                    'Chronic / Regular Medication',
                                style: textBold.copyWith(fontSize: 14),
                              ),
                              subtitle: Text(
                                getTranslated(
                                      'chronic_medication_hint',
                                      context,
                                    ) ??
                                    'Track monthly refill reminders for recurring medications.',
                                style: textRegular.copyWith(fontSize: 12),
                              ),
                              value: _isChronic,
                              onChanged: (bool v) =>
                                  setState(() => _isChronic = v),
                            ),
                            if (_isChronic) ...<Widget>[
                              const Divider(height: 16),
                              Row(
                                children: <Widget>[
                                  Icon(
                                    Icons.event_repeat_rounded,
                                    size: 17,
                                    color: AppPalette.brandInk(context),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    getTranslated(
                                          'refill_reminder_settings',
                                          context,
                                        ) ??
                                        'Refill Reminder Settings',
                                    style: textBold.copyWith(
                                      fontSize: 13.5,
                                      color: AppPalette.brandInk(context),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: _intervalPresets.map((int days) {
                                  final bool selected =
                                      _refillIntervalController.text.trim() ==
                                          '$days';
                                  return ChoiceChip(
                                    label: Text(
                                      '$days ${getTranslated('days_unit', context) ?? 'days'}',
                                      style: textMedium.copyWith(fontSize: 12),
                                    ),
                                    selected: selected,
                                    selectedColor:
                                        AppPalette.primary.withValues(alpha: .18),
                                    materialTapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                    onSelected: (_) => setState(
                                      () => _refillIntervalController.text =
                                          '$days',
                                    ),
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 10),
                              TextFormField(
                                controller: _refillIntervalController,
                                keyboardType: TextInputType.number,
                                onChanged: (_) => setState(() {}),
                                decoration: InputDecoration(
                                  labelText: getTranslated(
                                        'refill_interval_days',
                                        context,
                                      ) ??
                                      'Refill Every (Days)',
                                  isDense: true,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              InkWell(
                                onTap: _pickNextRefillDate,
                                borderRadius: BorderRadius.circular(12),
                                child: InputDecorator(
                                  decoration: InputDecoration(
                                    labelText: getTranslated(
                                          'next_refill_date_optional',
                                          context,
                                        ) ??
                                        'Next Refill Date (Optional)',
                                    isDense: true,
                                    prefixIcon: const Icon(
                                      Icons.calendar_month_rounded,
                                      size: 20,
                                    ),
                                    suffixIcon: _nextRefillDate != null
                                        ? IconButton(
                                            icon: const Icon(
                                              Icons.clear_rounded,
                                              size: 18,
                                            ),
                                            onPressed: () => setState(
                                              () => _nextRefillDate = null,
                                            ),
                                          )
                                        : null,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: Text(
                                    _nextRefillDate ??
                                        (getTranslated(
                                              'auto_calculated_if_empty',
                                              context,
                                            ) ??
                                            'Auto-calculated if left empty'),
                                    style: textRegular.copyWith(
                                      fontSize: 13,
                                      color: _nextRefillDate == null
                                          ? Theme.of(context).hintColor
                                          : Theme.of(context)
                                              .textTheme
                                              .bodyLarge
                                              ?.color,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              SwitchListTile.adaptive(
                                contentPadding: EdgeInsets.zero,
                                activeTrackColor: AppPalette.success,
                                title: Text(
                                  getTranslated(
                                        'enable_refill_reminders',
                                        context,
                                      ) ??
                                      'Enable Refill Reminders',
                                  style: textBold.copyWith(fontSize: 13.5),
                                ),
                                subtitle: Text(
                                  getTranslated(
                                        'enable_refill_reminders_desc',
                                        context,
                                      ) ??
                                      'Get notified before your chronic medication runs out.',
                                  style: textRegular.copyWith(fontSize: 11.5),
                                ),
                                value: _refillReminderEnabled,
                                onChanged: (bool v) =>
                                    setState(() => _refillReminderEnabled = v),
                              ),
                              if (_refillReminderEnabled) ...<Widget>[
                                const SizedBox(height: 6),
                                Text(
                                  getTranslated(
                                        'remind_before_days',
                                        context,
                                      ) ??
                                      'Remind Before',
                                  style: textBold.copyWith(fontSize: 12.5),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: (<int>{
                                    ..._remindBeforePresets,
                                    _remindBeforeDays,
                                  }.toList()
                                        ..sort())
                                      .map((int d) {
                                    final String unit = d == 1
                                        ? (getTranslated('day_unit', context) ??
                                            'day')
                                        : (getTranslated(
                                              'days_unit',
                                              context,
                                            ) ??
                                            'days');
                                    return ChoiceChip(
                                      label: Text(
                                        '$d $unit',
                                        style:
                                            textMedium.copyWith(fontSize: 12),
                                      ),
                                      selected: _remindBeforeDays == d,
                                      selectedColor: AppPalette.primary
                                          .withValues(alpha: .18),
                                      materialTapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                      onSelected: (_) => setState(
                                        () => _remindBeforeDays = d,
                                      ),
                                    );
                                  }).toList(),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  getTranslated(
                                        'preferred_reminder_hour',
                                        context,
                                      ) ??
                                      'Preferred Reminder Time',
                                  style: textBold.copyWith(fontSize: 12.5),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: (<int>{
                                    ..._preferredHourPresets,
                                    _reminderPreferredHour,
                                  }.toList()
                                        ..sort())
                                      .map((int hour) {
                                    return ChoiceChip(
                                      label: Directionality(
                                        textDirection: TextDirection.ltr,
                                        child: Text(
                                          PatientProfileHelpers.formatHour24(
                                            hour,
                                          ),
                                          style:
                                              textMedium.copyWith(fontSize: 12),
                                        ),
                                      ),
                                      selected: _reminderPreferredHour == hour,
                                      selectedColor: AppPalette.primary
                                          .withValues(alpha: .18),
                                      materialTapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                      onSelected: (_) => setState(
                                        () => _reminderPreferredHour = hour,
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ],
                              const SizedBox(height: 4),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppPalette.info.withValues(alpha: .07),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: AppPalette.info.withValues(alpha: .24),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            SwitchListTile.adaptive(
                              contentPadding: EdgeInsets.zero,
                              activeTrackColor: AppPalette.info,
                              title: Row(
                                children: <Widget>[
                                  const Icon(
                                    Icons.alarm_rounded,
                                    size: 18,
                                    color: AppPalette.info,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      getTranslated(
                                            'daily_dose_reminder',
                                            context,
                                          ) ??
                                          'Daily Dose Reminder (Offline Alarm)',
                                      style: textBold.copyWith(fontSize: 13.5),
                                    ),
                                  ),
                                ],
                              ),
                              subtitle: Text(
                                getTranslated(
                                      'daily_dose_reminder_desc',
                                      context,
                                    ) ??
                                    'Daily local alarm on this device, works even without internet.',
                                style: textRegular.copyWith(fontSize: 12),
                              ),
                              value: _doseReminderEnabled,
                              onChanged: (bool v) {
                                setState(() {
                                  _doseReminderEnabled = v;
                                  if (v && _doseTimes.isEmpty) {
                                    _doseTimes = <String>['08:00'];
                                  }
                                });
                              },
                            ),
                            if (_doseReminderEnabled) ...<Widget>[
                              if (_status != 'active') ...<Widget>[
                                const SizedBox(height: 4),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppPalette.warning
                                        .withValues(alpha: .12),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    getTranslated(
                                          'dose_alarm_active_only_hint',
                                          context,
                                        ) ??
                                        'Daily alarms only ring while medication status is Active.',
                                    style: textMedium.copyWith(
                                      fontSize: 11.5,
                                      color: AppPalette.isDark(context)
                                          ? AppPalette.warning
                                          : const Color(0xFFB45309),
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 8),
                              Text(
                                getTranslated('dose_times_label', context) ??
                                    'Daily Dose Times',
                                style: textBold.copyWith(fontSize: 12.5),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: <Widget>[
                                  ..._doseTimes.map(
                                    (String t) => Chip(
                                      avatar: const Icon(
                                        Icons.alarm_on_rounded,
                                        size: 16,
                                        color: AppPalette.info,
                                      ),
                                      label: Directionality(
                                        textDirection: TextDirection.ltr,
                                        child: Text(
                                          t,
                                          style: textBold.copyWith(
                                            fontSize: 12.5,
                                            color: AppPalette.info,
                                          ),
                                        ),
                                      ),
                                      backgroundColor: AppPalette.info
                                          .withValues(alpha: .12),
                                      side: BorderSide(
                                        color: AppPalette.info
                                            .withValues(alpha: .35),
                                      ),
                                      deleteIcon: const Icon(
                                        Icons.close_rounded,
                                        size: 16,
                                        color: AppPalette.info,
                                      ),
                                      onDeleted: () => setState(
                                        () => _doseTimes = _doseTimes
                                            .where((String x) => x != t)
                                            .toList(),
                                      ),
                                      materialTapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                  ),
                                  if (_doseTimes.length < _maxDoseTimes)
                                    ActionChip(
                                      avatar: Icon(
                                        Icons.add_alarm_rounded,
                                        size: 16,
                                        color: AppPalette.brandInk(context),
                                      ),
                                      label: Text(
                                        getTranslated(
                                              'add_dose_time',
                                              context,
                                            ) ??
                                            'Add Time',
                                        style: textBold.copyWith(
                                          fontSize: 12,
                                          color: AppPalette.brandInk(context),
                                        ),
                                      ),
                                      backgroundColor:
                                          Theme.of(context).cardColor,
                                      side: BorderSide(
                                        color: AppPalette.primary
                                            .withValues(alpha: .35),
                                      ),
                                      onPressed: _addDoseTime,
                                      materialTapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                ],
                              ),
                              if (_doseTimes.length >= _maxDoseTimes) ...<Widget>[
                                const SizedBox(height: 6),
                                Text(
                                  getTranslated('max_4_dose_times', context) ??
                                      'Maximum 4 daily dose times',
                                  style: textRegular.copyWith(
                                    fontSize: 11.5,
                                    color: Theme.of(context).hintColor,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 10),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Icon(
                                    Icons.info_outline_rounded,
                                    size: 15,
                                    color: Theme.of(context).hintColor,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      getTranslated(
                                            'dose_reminder_disclaimer',
                                            context,
                                          ) ??
                                          'Personal schedule reminder only — always follow your doctor or pharmacist\'s instructions.',
                                      style: textRegular.copyWith(
                                        fontSize: 11.5,
                                        height: 1.4,
                                        color: Theme.of(context).hintColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      InkWell(
                        onTap: _pickStartedDate,
                        borderRadius: BorderRadius.circular(14),
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: getTranslated('started_at', context) ??
                                'Start Date (Optional)',
                            prefixIcon: const Icon(Icons.event_rounded),
                            suffixIcon: _startedAt != null
                                ? IconButton(
                                    icon: const Icon(Icons.clear_rounded),
                                    onPressed: () =>
                                        setState(() => _startedAt = null),
                                  )
                                : null,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Text(
                            _startedAt ??
                                (getTranslated('select_date', context) ??
                                    'Select date'),
                            style: textRegular.copyWith(
                              color: _startedAt == null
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
                      TextFormField(
                        controller: _noteController,
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: getTranslated('patient_note', context) ??
                              'Personal Notes (Optional)',
                          alignLabelWithHint: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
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
                          onPressed: c.isSubmittingMedication ? null : _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppPalette.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: c.isSubmittingMedication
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
