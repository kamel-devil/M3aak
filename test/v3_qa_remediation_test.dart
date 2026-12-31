import 'package:flutter_test/flutter_test.dart';
import 'package:kk_thotix_m3aak/features/checkout/screens/checkout_screen.dart';
import 'package:kk_thotix_m3aak/features/pharmacy/domain/models/partner_pharmacy_model.dart';

void main() {
  group('CheckoutScreen.resolveEffectivePricing (P2 shipping & custom price sync)', () {
    test('uses dynamic sub-zone delivery fee (15 EGP) instead of stale fallback (20 EGP)', () {
      const pharmacy = PartnerPharmacyModel(
        id: 7,
        name: 'El-Tarshouby Tala',
        deliveryFee: 15.0,
        freeDeliveryApplied: false,
      );

      final result = CheckoutScreen.resolveEffectivePricing(
        fallbackShippingFee: 20.0,
        fallbackOrderSubtotal: 120.0,
        fallbackDiscount: 0.0,
        onlyDigital: false,
        activePharmacy: pharmacy,
      );

      expect(result.shippingFee, 15.0);
      expect(result.orderSubtotal, 120.0);
      expect(result.freeDeliveryApplied, isFalse);
    });

    test('applies 0 EGP free delivery and custom cosmetics subtotal when pharmacy has custom prices', () {
      const pharmacy = PartnerPharmacyModel(
        id: 13,
        name: 'Cosmetics Pharmacy',
        deliveryFee: 0.0,
        freeDeliveryApplied: true,
        hasCustomPrices: true,
        estimatedCartSubtotal: 264.5,
      );

      final result = CheckoutScreen.resolveEffectivePricing(
        fallbackShippingFee: 20.0,
        fallbackOrderSubtotal: 255.0,
        fallbackDiscount: 10.0,
        onlyDigital: false,
        activePharmacy: pharmacy,
      );

      expect(result.shippingFee, 0.0);
      expect(result.orderSubtotal, 274.5); // 264.5 + 10.0 discount so (subtotal - discount) == 264.5
      expect(result.freeDeliveryApplied, isTrue);
    });

    test('falls back cleanly when digital-only or no pharmacy matched yet', () {
      final result = CheckoutScreen.resolveEffectivePricing(
        fallbackShippingFee: 20.0,
        fallbackOrderSubtotal: 100.0,
        fallbackDiscount: 0.0,
        onlyDigital: true,
        activePharmacy: const PartnerPharmacyModel(
          id: 7,
          name: 'El-Tarshouby',
          deliveryFee: 15.0,
        ),
      );

      expect(result.shippingFee, 20.0);
      expect(result.orderSubtotal, 100.0);
    });
  });
}
