import 'package:kk_thotix_m3aak/data/model/api_response.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/domain/models/patient_profile_model.dart';

abstract class PatientProfileRepositoryInterface {
  Future<ApiResponseModel> getProfiles();

  Future<ApiResponseModel> createProfile(Map<String, dynamic> body);

  Future<ApiResponseModel> getProfileDetail(int profileId);

  Future<ApiResponseModel> updateProfile(
    int profileId,
    Map<String, dynamic> body,
  );

  Future<ApiResponseModel> deleteProfile(int profileId);

  Future<ApiResponseModel> syncOrders(int profileId);

  Future<ApiResponseModel> searchMedicines(String query);

  Future<ApiResponseModel> addMedication(
    int profileId,
    Map<String, dynamic> body,
  );

  Future<ApiResponseModel> updateMedication(
    int profileId,
    int medicationId,
    Map<String, dynamic> body,
  );

  Future<ApiResponseModel> deleteMedication(int profileId, int medicationId);

  Future<ApiResponseModel> uploadDocument({
    required int profileId,
    required String title,
    required String documentType,
    String? doctorName,
    String? facilityName,
    String? documentDate,
    String? notes,
    required List<PatientUploadFile> files,
  });

  Future<ApiResponseModel> deleteDocument(int profileId, int documentId);

  Future<ApiResponseModel> createSharePass(
    int profileId,
    Map<String, dynamic> body,
  );

  Future<ApiResponseModel> revokeSharePass(int profileId, int tokenId);

  Future<ApiResponseModel> getAccessLogs(int profileId);

  Future<ApiResponseModel> exportPdf(int profileId, {required String lang});

  Future<ApiResponseModel> getChronicAlerts();

  Future<ApiResponseModel> markMedicationRefilled(
    int profileId,
    int medicationId, {
    String? refilledDate,
  });

  Future<ApiResponseModel> snoozeMedicationAlert(
    int profileId,
    int medicationId,
    int days,
  );

  Future<ApiResponseModel> dismissMedicationAlert(
    int profileId,
    int medicationId,
  );
}
