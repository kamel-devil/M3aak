import 'package:kk_thotix_m3aak/data/model/api_response.dart';
import 'package:kk_thotix_m3aak/features/pharmacy/domain/repositories/partner_pharmacy_repository_interface.dart';
import 'package:kk_thotix_m3aak/features/pharmacy/domain/services/partner_pharmacy_service_interface.dart';

class PartnerPharmacyService implements PartnerPharmacyServiceInterface {
  final PartnerPharmacyRepositoryInterface partnerPharmacyRepositoryInterface;

  PartnerPharmacyService({
    required this.partnerPharmacyRepositoryInterface,
  });

  @override
  Future<ApiResponseModel> getPharmacies({
    bool matchCart = false,
    String? guestId,
    int? addressId,
    int? subZoneId,
    double? lat,
    double? lng,
  }) {
    return partnerPharmacyRepositoryInterface.getPharmacies(
      matchCart: matchCart,
      guestId: guestId,
      addressId: addressId,
      subZoneId: subZoneId,
      lat: lat,
      lng: lng,
    );
  }
}
