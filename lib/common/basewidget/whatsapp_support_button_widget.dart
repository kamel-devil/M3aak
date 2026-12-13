import 'package:flutter/material.dart';
import 'package:kk_thotix_m3aak/features/splash/controllers/splash_controller.dart';
import 'package:kk_thotix_m3aak/features/zone/controllers/zone_controller.dart';
import 'package:kk_thotix_m3aak/localization/language_constrants.dart';
import 'package:kk_thotix_m3aak/utill/custom_themes.dart';
import 'package:kk_thotix_m3aak/utill/dimensions.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

class WhatsAppSupportButton extends StatefulWidget {
  final String? phoneNumber;
  final String? orderNumber;
  final String? orderDetails;
  final double? width;
  final EdgeInsets? padding;
  final VoidCallback? onTap;

  /// When true (default), prefers the active delivery zone's WhatsApp/phone
  /// from [ZoneController] before falling back to [phoneNumber] and global config.
  final bool preferZoneContact;

  /// Square icon-only variant, used beside primary actions.
  final bool compact;

  const WhatsAppSupportButton({
    this.compact = false,
    this.preferZoneContact = true,
    super.key,
    this.phoneNumber,
    this.orderNumber,
    this.orderDetails,
    this.width,
    this.padding,
    this.onTap,
  });

  static String? _cleanNonEmpty(String? raw) {
    final String trimmed = (raw ?? '').trim();
    if (trimmed.isEmpty || trimmed.toLowerCase() == 'null') return null;
    return trimmed;
  }

  /// Resolves the best WhatsApp support phone number:
  /// 1. Active zone's `contact.whatsapp` / `contact.phone` (when [preferZoneContact])
  /// 2. Explicitly passed [explicitPhone]
  /// 3. Global `SplashController.configModel?.companyPhone`
  static String? resolveEffectivePhone({
    ZoneController? zoneController,
    String? explicitPhone,
    String? fallbackCompanyPhone,
    bool preferZoneContact = true,
  }) {
    if (preferZoneContact) {
      final String? zoneNumber =
          _cleanNonEmpty(zoneController?.selectedZone?.contact?.effectiveWhatsApp);
      if (zoneNumber != null) return zoneNumber;
    }
    return _cleanNonEmpty(explicitPhone) ??
        _cleanNonEmpty(zoneController?.activeContactWhatsApp) ??
        _cleanNonEmpty(fallbackCompanyPhone);
  }

  /// Converts Arabic-Indic (`٠-٩`) and Extended Arabic-Indic (`۰-۹`) numerals to ASCII.
  static String _toAsciiDigits(String input) {
    final StringBuffer out = StringBuffer();
    for (final int unit in input.codeUnits) {
      if (unit >= 0x0660 && unit <= 0x0669) {
        out.writeCharCode(0x30 + (unit - 0x0660));
      } else if (unit >= 0x06F0 && unit <= 0x06F9) {
        out.writeCharCode(0x30 + (unit - 0x06F0));
      } else {
        out.writeCharCode(unit);
      }
    }
    return out.toString();
  }

  /// Normalizes Egyptian (and international) phone numbers into digits-only
  /// format expected by `https://wa.me/<digits>` (no leading `+` or `00`).
  static String formatPhoneForWhatsApp(String phoneNumber) {
    String digits = _toAsciiDigits(phoneNumber).replaceAll(RegExp(r'[^\d]'), '');
    if (digits.isEmpty) return '';
    if (digits.startsWith('00')) {
      digits = digits.substring(2);
    }
    // Fix common "+20 010xxxxxxxx" input -> "2010xxxxxxxx"
    if (digits.startsWith('200') && digits.length == 13) {
      return '20${digits.substring(3)}';
    }
    if (digits.startsWith('20')) {
      return digits;
    }
    // Egyptian mobile numbers: 010/011/012/015xxxxxxxx -> 201xxxxxxxxx
    if (digits.startsWith('01') && digits.length == 11) {
      return '20${digits.substring(1)}';
    }
    // 10-digit Egyptian mobile missing leading 0: 10/11/12/15xxxxxxxx
    if (digits.startsWith('1') && digits.length == 10) {
      return '20$digits';
    }
    // Egyptian local with leading 0 (landline/short): 0xxxxxxxx -> 20xxxxxxxx
    if (digits.startsWith('0')) {
      return '20${digits.substring(1)}';
    }
    return digits;
  }

  @override
  State<WhatsAppSupportButton> createState() => _WhatsAppSupportButtonState();
}

class _WhatsAppSupportButtonState extends State<WhatsAppSupportButton> {
  bool _isHovered = false;

  Future<void> _launchWhatsApp(String phoneNumber, String message) async {
    final String waDigits =
        WhatsAppSupportButton.formatPhoneForWhatsApp(phoneNumber);
    if (waDigits.isEmpty) return;

    final Uri whatsappUri = Uri.parse(
      'https://wa.me/$waDigits?text=${Uri.encodeComponent(message)}',
    );

    try {
      if (await canLaunchUrl(whatsappUri)) {
        await launchUrl(
          whatsappUri,
          mode: LaunchMode.externalApplication,
        );
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                getTranslated('failed_to_open_whatsapp', context) ??
                    'Failed to open WhatsApp',
              ),
            ),
          );
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              getTranslated('failed_to_open_whatsapp', context) ??
                  'Failed to open WhatsApp',
            ),
          ),
        );
      }
    }
  }

  String _buildMessage() {
    String message = getTranslated('hello_we_need_support', context) ??
        'السلام عليكم، أحتاج للدعم 👋\n';

    if (widget.orderNumber != null && widget.orderNumber!.isNotEmpty) {
      message += 'رقم الطلب: ${widget.orderNumber}\n';
    }

    if (widget.orderDetails != null && widget.orderDetails!.isNotEmpty) {
      message += 'تفاصيل الطلب:\n${widget.orderDetails}\n';
    }

    message += '\nشكراً لتواصلكم معنا! 🙏';
    return message;
  }

  T? _tryWatch<T>(BuildContext context) {
    try {
      return Provider.of<T>(context);
    } on ProviderNotFoundException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ZoneController? zoneController = _tryWatch<ZoneController>(context);
    final SplashController? splashController =
        _tryWatch<SplashController>(context);
    final String? effectivePhone = WhatsAppSupportButton.resolveEffectivePhone(
      zoneController: zoneController,
      explicitPhone: widget.phoneNumber,
      fallbackCompanyPhone: splashController?.configModel?.companyPhone,
      preferZoneContact: widget.preferZoneContact,
    );

    if (effectivePhone == null || effectivePhone.isEmpty) {
      return const SizedBox.shrink();
    }

    final String label =
        getTranslated('contact_us', context) ?? 'تواصل مع الدعم';

    if (widget.compact) {
      return Tooltip(
        message: label,
        child: Material(
          color: const Color(0xFF25D366).withValues(alpha: .12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(
              color: const Color(0xFF25D366).withValues(alpha: .35),
            ),
          ),
          child: InkWell(
            customBorder: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            onTap: () {
              widget.onTap?.call();
              _launchWhatsApp(effectivePhone, _buildMessage());
            },
            child: const SizedBox(
              width: 54,
              height: 54,
              child: Center(child: WhatsAppLogo(size: 32)),
            ),
          ),
        ),
      );
    }

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        width: widget.width ?? double.infinity,
        padding: widget.padding ??
            const EdgeInsets.symmetric(
              horizontal: Dimensions.paddingSizeSmall,
              vertical: Dimensions.paddingSizeSmall,
            ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: _isHovered
                ? [
                    const Color(0xFF25D366).withValues(alpha: 0.15),
                    const Color(0xFF128C7E).withValues(alpha: 0.1),
                  ]
                : [
                    const Color(0xFF25D366).withValues(alpha: 0.08),
                    const Color(0xFF128C7E).withValues(alpha: 0.05),
                  ],
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFF25D366).withValues(
              alpha: _isHovered ? 0.3 : 0.15,
            ),
          ),
          boxShadow: _isHovered
              ? [
                  BoxShadow(
                    color: const Color(0xFF25D366).withValues(alpha: 0.2),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              widget.onTap?.call();
              _launchWhatsApp(effectivePhone, _buildMessage());
            },
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Dimensions.paddingSizeDefault,
                vertical: Dimensions.paddingSizeSmall,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const WhatsAppLogo(size: 28),
                  const SizedBox(width: 10),
                  Text(
                    label,
                    style: textMedium.copyWith(
                      fontSize: Dimensions.fontSizeDefault,
                      color: const Color(0xFF128C7E),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// WhatsApp-style mark (green bubble with a phone) so the support button is
/// recognisable at a glance instead of showing a generic chat icon.
class WhatsAppLogo extends StatelessWidget {
  const WhatsAppLogo({super.key, this.size = 28});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _WhatsAppLogoPainter(),
        child: Center(
          child:
              Icon(Icons.call_rounded, color: Colors.white, size: size * .56),
        ),
      ),
    );
  }
}

class _WhatsAppLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Paint green = Paint()..color = const Color(0xFF25D366);
    final double r = size.width / 2;
    final Offset c = Offset(r, r);
    final Path tail = Path()
      ..moveTo(size.width * .06, size.height * .98)
      ..lineTo(size.width * .30, size.height * .80)
      ..lineTo(size.width * .14, size.height * .62)
      ..close();
    canvas.drawPath(tail, green);
    canvas.drawCircle(c, r * .94, green);
    canvas.drawCircle(
      c,
      r * .74,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * .12
        ..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
