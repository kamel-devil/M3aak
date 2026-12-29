import 'package:kk_thotix_m3aak/data/model/api_response.dart';

abstract class PartnerPharmacyRepositoryInterface {
  Future<ApiResponseModel> getPharmacies({
    bool matchCart = false,
    String? guestId,
    int? addressId,
    int? subZoneId,
    double? lat,
    double? lng,
  });
}
