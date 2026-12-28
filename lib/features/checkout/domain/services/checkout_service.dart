import 'package:kk_thotix_m3aak/features/checkout/domain/repositories/checkout_repository_interface.dart';
import 'package:kk_thotix_m3aak/features/checkout/domain/services/checkout_service_interface.dart';

class CheckoutService implements CheckoutServiceInterface {
  CheckoutRepositoryInterface checkoutRepositoryInterface;

  CheckoutService({required this.checkoutRepositoryInterface});

  @override
  Future cashOnDeliveryPlaceOrder({
    String? addressID,
    String? couponCode,
    String? couponDiscountAmount,
    String? billingAddressId,
    String? orderNote,
    bool? isCheckCreateAccount,
    String? password,
    double? cashChangeAmount,
    String? currentCurrencyCode,
    int? pharmacyId,
  }) async {
    return await checkoutRepositoryInterface.cashOnDeliveryPlaceOrder(
      addressID: addressID,
      couponCode: couponCode,
      couponDiscountAmount: couponDiscountAmount,
      billingAddressId: billingAddressId,
      orderNote: orderNote,
      isCheckCreateAccount: isCheckCreateAccount,
      password: password,
      cashChangeAmount: cashChangeAmount,
      currentCurrencyCode: currentCurrencyCode,
      pharmacyId: pharmacyId,
    );
  }

  @override
  Future digitalPaymentPlaceOrder(
    String? orderNote,
    String? customerId,
    String? addressId,
    String? billingAddressId,
    String? couponCode,
    String? couponDiscount,
    String? paymentMethod,
    bool? isCheckCreateAccount,
    String? password, {
    int? pharmacyId,
  }) async {
    return await checkoutRepositoryInterface.digitalPaymentPlaceOrder(
      orderNote,
      customerId,
      addressId,
      billingAddressId,
      couponCode,
      couponDiscount,
      paymentMethod,
      isCheckCreateAccount,
      password,
      pharmacyId: pharmacyId,
    );
  }

  @override
  Future offlinePaymentList() async {
    return await checkoutRepositoryInterface.offlinePaymentList();
  }

  @override
  Future offlinePaymentPlaceOrder(
    String? addressID,
    String? couponCode,
    String? couponDiscountAmount,
    String? billingAddressId,
    String? orderNote,
    List<String?> typeKey,
    List<String> typeValue,
    List<bool> typeIsImage,
    int? id,
    String name,
    String? paymentNote,
    bool? isCheckCreateAccount,
    String? password, {
    int? pharmacyId,
  }) async {
    return await checkoutRepositoryInterface.offlinePaymentPlaceOrder(
      addressID,
      couponCode,
      couponDiscountAmount,
      billingAddressId,
      orderNote,
      typeKey,
      typeValue,
      typeIsImage,
      id,
      name,
      paymentNote,
      isCheckCreateAccount,
      password,
      pharmacyId: pharmacyId,
    );
  }

  @override
  Future walletPaymentPlaceOrder(
    String? addressID,
    String? couponCode,
    String? couponDiscountAmount,
    String? billingAddressId,
    String? orderNote,
    bool? isCheckCreateAccount,
    String? password, {
    int? pharmacyId,
  }) async {
    return await checkoutRepositoryInterface.walletPaymentPlaceOrder(
      addressID,
      couponCode,
      couponDiscountAmount,
      billingAddressId,
      orderNote,
      isCheckCreateAccount,
      password,
      pharmacyId: pharmacyId,
    );
  }

  @override
  Future getReferralAmount(String? amount) async {
    return await checkoutRepositoryInterface.getReferralAmount(amount);
  }
}
