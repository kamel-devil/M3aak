import 'package:kk_thotix_m3aak/data/model/api_response.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/domain/models/patient_profile_model.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/domain/repositories/patient_profile_repository_interface.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/domain/services/patient_profile_service_interface.dart';

class PatientProfileService implements PatientProfileServiceInterface {
  final PatientProfileRepositoryInterface patientProfileRepositoryInterface;

  PatientProfileService({required this.patientProfileRepositoryInterface});

  @override
  Future<ApiResponseModel> getProfiles() =>
      patientProfileRepositoryInterface.getProfiles();

  @override
  Future<ApiResponseModel> createProfile(Map<String, dynamic> body) =>
      patientProfileRepositoryInterface.createProfile(body);

  @override
  Future<ApiResponseModel> getProfileDetail(int profileId) =>
      patientProfileRepositoryInterface.getProfileDetail(profileId);

  @override
  Future<ApiResponseModel> updateProfile(
    int profileId,
    Map<String, dynamic> body,
  ) =>
      patientProfileRepositoryInterface.updateProfile(profileId, body);

  @override
  Future<ApiResponseModel> deleteProfile(int profileId) =>
      patientProfileRepositoryInterface.deleteProfile(profileId);

  @override
  Future<ApiResponseModel> syncOrders(int profileId) =>
      patientProfileRepositoryInterface.syncOrders(profileId);

  @override
  Future<ApiResponseModel> searchMedicines(String query) =>
      patientProfileRepositoryInterface.searchMedicines(query);

  @override
  Future<ApiResponseModel> addMedication(
    int profileId,
    Map<String, dynamic> body,
  ) =>
      patientProfileRepositoryInterface.addMedication(profileId, body);

  @override
  Future<ApiResponseModel> updateMedication(
    int profileId,
    int medicationId,
    Map<String, dynamic> body,
  ) =>
      patientProfileRepositoryInterface.updateMedication(
        profileId,
        medicationId,
        body,
      );

  @override
  Future<ApiResponseModel> deleteMedication(int profileId, int medicationId) =>
      patientProfileRepositoryInterface.deleteMedication(
        profileId,
        medicationId,
      );

  @override
  Future<ApiResponseModel> uploadDocument({
    required int profileId,
    required String title,
    required String documentType,
    String? doctorName,
    String? facilityName,
    String? documentDate,
    String? notes,
    required List<PatientUploadFile> files,
  }) =>
      patientProfileRepositoryInterface.uploadDocument(
        profileId: profileId,
        title: title,
        documentType: documentType,
        doctorName: doctorName,
        facilityName: facilityName,
        documentDate: documentDate,
        notes: notes,
        files: files,
      );

  @override
  Future<ApiResponseModel> deleteDocument(int profileId, int documentId) =>
      patientProfileRepositoryInterface.deleteDocument(profileId, documentId);

  @override
  Future<ApiResponseModel> createSharePass(
    int profileId,
    Map<String, dynamic> body,
  ) =>
      patientProfileRepositoryInterface.createSharePass(profileId, body);

  @override
  Future<ApiResponseModel> revokeSharePass(int profileId, int tokenId) =>
      patientProfileRepositoryInterface.revokeSharePass(profileId, tokenId);

  @override
  Future<ApiResponseModel> getAccessLogs(int profileId) =>
      patientProfileRepositoryInterface.getAccessLogs(profileId);

  @override
  Future<ApiResponseModel> exportPdf(int profileId, {required String lang}) =>
      patientProfileRepositoryInterface.exportPdf(profileId, lang: lang);

  @override
  Future<ApiResponseModel> getChronicAlerts() =>
      patientProfileRepositoryInterface.getChronicAlerts();

  @override
  Future<ApiResponseModel> markMedicationRefilled(
    int profileId,
    int medicationId, {
    String? refilledDate,
  }) =>
      patientProfileRepositoryInterface.markMedicationRefilled(
        profileId,
        medicationId,
        refilledDate: refilledDate,
      );

  @override
  Future<ApiResponseModel> snoozeMedicationAlert(
    int profileId,
    int medicationId,
    int days,
  ) =>
      patientProfileRepositoryInterface.snoozeMedicationAlert(
        profileId,
        medicationId,
        days,
      );

  @override
  Future<ApiResponseModel> dismissMedicationAlert(
    int profileId,
    int medicationId,
  ) =>
      patientProfileRepositoryInterface.dismissMedicationAlert(
        profileId,
        medicationId,
      );
}
