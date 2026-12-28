import 'package:kk_thotix_m3aak/data/model/api_response.dart';

abstract class PartnerPharmacyServiceInterface {
  Future<ApiResponseModel> getPharmacies({
    bool matchCart = false,
    String? guestId,
  });
}
