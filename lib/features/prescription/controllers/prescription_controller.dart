import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:kk_thotix_m3aak/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:kk_thotix_m3aak/data/model/api_response.dart';
import 'package:kk_thotix_m3aak/features/prescription/domain/models/prescription_model.dart';
import 'package:kk_thotix_m3aak/features/prescription/domain/repositories/prescription_repository.dart';
import 'package:kk_thotix_m3aak/helper/api_checker.dart';
import 'package:kk_thotix_m3aak/localization/language_constrants.dart';
import 'package:kk_thotix_m3aak/main.dart';

class PrescriptionController with ChangeNotifier {
  static const int maxImages = 5;
  static const double maxImageDimension = 1600;
  static const int imageCompressionQuality = 82;

  final PrescriptionRepository prescriptionRepository;
  PrescriptionController({required this.prescriptionRepository});

  PrescriptionListModel? prescriptionList;
  final List<XFile> _pickedImages = [];
  List<XFile> get pickedImages => _pickedImages;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isSubmitting = false;
  bool get isSubmitting => _isSubmitting;

  bool _isDeleting = false;
  bool get isDeleting => _isDeleting;

  Future<void> getPrescriptions(int offset) async {
    if (offset == 1) {
      prescriptionList = null;
      notifyListeners();
    }
    _isLoading = true;
    try {
      final ApiResponseModel apiResponse =
          await prescriptionRepository.getList(offset);
      if (apiResponse.response?.statusCode == 200) {
        final parsed =
            PrescriptionListModel.fromJson(apiResponse.response!.data);
        if (offset == 1 || prescriptionList == null) {
          prescriptionList = parsed;
        } else {
          prescriptionList!.prescriptions.addAll(parsed.prescriptions);
          prescriptionList!.offset = parsed.offset;
          prescriptionList!.totalSize = parsed.totalSize;
        }
      } else {
        ApiChecker.checkApi(apiResponse);
        if (offset == 1) {
          prescriptionList = PrescriptionListModel();
        }
      }
    } catch (_) {
      if (offset == 1) {
        prescriptionList = PrescriptionListModel();
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> pickImages({bool fromCamera = false}) async {
    final ImagePicker picker = ImagePicker();
    final int remaining = maxImages - _pickedImages.length;
    if (remaining <= 0) {
      if (Get.context != null) {
        showCustomSnackBar(
          '${getTranslated('max_images_allowed', Get.context!)} $maxImages',
          Get.context!,
        );
      }
      return;
    }
    try {
      if (fromCamera) {
        final XFile? photo = await picker.pickImage(
          source: ImageSource.camera,
          maxWidth: maxImageDimension,
          maxHeight: maxImageDimension,
          imageQuality: imageCompressionQuality,
        );
        if (photo != null) _pickedImages.add(photo);
      } else {
        final List<XFile> files = await picker.pickMultiImage(
          maxWidth: maxImageDimension,
          maxHeight: maxImageDimension,
          imageQuality: imageCompressionQuality,
        );
        _pickedImages.addAll(files.take(remaining));
      }
      notifyListeners();
    } on PlatformException catch (e) {
      if (Get.context != null) {
        showCustomSnackBar(
          e.message ??
              getTranslated('something_went_wrong', Get.context!) ??
              'Permission denied',
          Get.context!,
        );
      }
    } catch (_) {
      if (Get.context != null) {
        showCustomSnackBar(
          getTranslated('something_went_wrong', Get.context!),
          Get.context!,
        );
      }
    }
  }

  void removeImage(int index) {
    if (index >= 0 && index < _pickedImages.length) {
      _pickedImages.removeAt(index);
      notifyListeners();
    }
  }

  void clearPicked() {
    _pickedImages.clear();
  }

  Future<bool> submit(String notes) async {
    if (_pickedImages.isEmpty) {
      if (Get.context != null) {
        showCustomSnackBar(
          getTranslated('please_add_prescription_photo', Get.context!),
          Get.context!,
        );
      }
      return false;
    }
    if (_isSubmitting) return false;

    _isSubmitting = true;
    notifyListeners();

    bool success = false;
    try {
      final ApiResponseModel apiResponse =
          await prescriptionRepository.create(_pickedImages, notes);
      final int? statusCode = apiResponse.response?.statusCode;
      if (statusCode != null && statusCode >= 200 && statusCode < 300) {
        success = true;
        _pickedImages.clear();
        if (Get.context != null) {
          showCustomSnackBar(
            getTranslated('prescription_sent', Get.context!),
            Get.context!,
            isError: false,
          );
        }
        getPrescriptions(1);
      } else {
        ApiChecker.checkApi(apiResponse);
      }
    } catch (_) {
      if (Get.context != null) {
        showCustomSnackBar(
          getTranslated('something_went_wrong', Get.context!),
          Get.context!,
        );
      }
    }
    _isSubmitting = false;
    notifyListeners();
    return success;
  }

  Future<bool> delete(int id) async {
    if (_isDeleting) return false;
    _isDeleting = true;
    notifyListeners();

    bool ok = false;
    try {
      final ApiResponseModel apiResponse =
          await prescriptionRepository.delete(id);
      final int? statusCode = apiResponse.response?.statusCode;
      if (statusCode != null && statusCode >= 200 && statusCode < 300) {
        prescriptionList?.prescriptions.removeWhere((p) => p.id == id);
        if ((prescriptionList?.totalSize ?? 0) > 0) {
          prescriptionList?.totalSize = (prescriptionList?.totalSize ?? 1) - 1;
        }
        if (Get.context != null) {
          showCustomSnackBar(
            getTranslated('prescription_deleted', Get.context!),
            Get.context!,
            isError: false,
          );
        }
        ok = true;
      } else {
        ApiChecker.checkApi(apiResponse);
      }
    } finally {
      _isDeleting = false;
      notifyListeners();
    }
    return ok;
  }
}
