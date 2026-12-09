import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:kk_thotix_m3aak/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:kk_thotix_m3aak/features/auth/controllers/auth_controller.dart';
import 'package:kk_thotix_m3aak/features/auth/controllers/google_login_controller.dart';
import 'package:kk_thotix_m3aak/features/auth/domain/models/signup_model.dart';
import 'package:kk_thotix_m3aak/features/auth/domain/models/social_login_model.dart';
import 'package:kk_thotix_m3aak/features/auth/enums/from_page.dart';
import 'package:kk_thotix_m3aak/features/auth/enums/social_login_options.dart';
import 'package:kk_thotix_m3aak/features/auth/widgets/existing_account_bottom_sheet.dart';
import 'package:kk_thotix_m3aak/features/profile/domain/models/profile_model.dart';
import 'package:kk_thotix_m3aak/features/splash/controllers/splash_controller.dart';
import 'package:kk_thotix_m3aak/features/splash/domain/models/config_model.dart';
import 'package:kk_thotix_m3aak/helper/responsive_helper.dart';
import 'package:kk_thotix_m3aak/helper/route_healper.dart';
import 'package:kk_thotix_m3aak/localization/language_constrants.dart';
import 'package:kk_thotix_m3aak/main.dart';
import 'package:kk_thotix_m3aak/utill/custom_themes.dart';
import 'package:kk_thotix_m3aak/utill/dimensions.dart';
import 'package:kk_thotix_m3aak/utill/images.dart';
import 'package:provider/provider.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

class SocialLoginWidget extends StatefulWidget {
  final String? fromPage;
  final VoidCallback? onLoginSuccess;
  const SocialLoginWidget({super.key, this.fromPage, this.onLoginSuccess});

  @override
  SocialLoginWidgetState createState() => SocialLoginWidgetState();
}

class SocialLoginWidgetState extends State<SocialLoginWidget> {
  SocialLoginModel socialLogin = SocialLoginModel();

  @override
  Widget build(BuildContext context) {
    final ConfigModel? configModel =
        Provider.of<SplashController>(context, listen: false).configModel;
    final socialLoginConfig =
        configModel?.customerLogin?.socialMediaLoginOptions;
    final bool isIos = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

    final bool isGoogleEnabled = socialLoginConfig?.google == 1;
    final bool isAppleConfigured = configModel?.socialLogin
            ?.any((e) => e.loginMedium == 'apple' && e.status == true) ??
        false;
    // On iOS, show Sign in with Apple whenever enabled in customerLogin or
    // configured in social_login (also required by App Store Guideline 4.8
    // whenever third-party social sign-in such as Google is offered).
    final bool isAppleEnabled = isIos &&
        (socialLoginConfig?.apple == 1 ||
            isAppleConfigured ||
            isGoogleEnabled);

    final List<String> socialLoginList = <String>[
      if (isGoogleEnabled) 'google',
      if (isAppleEnabled) 'apple',
    ];

    return Consumer<AuthController>(builder: (context, authProvider, _) {
      if (socialLoginList.isEmpty) {
        return const SizedBox.shrink();
      }

      if (socialLoginList.length == 1) {
        return Row(children: [
          if (isGoogleEnabled)
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () =>
                    googleLogin(context, widget.fromPage, widget.onLoginSuccess),
                child: SocialLoginButtonWidget(
                  text: getTranslated('continue_with_google', context) ??
                      'Continue with Google',
                  image: Images.google,
                ),
              ),
            ),
          if (isAppleEnabled)
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () =>
                    appleLogin(context, widget.fromPage, widget.onLoginSuccess),
                child: SocialLoginButtonWidget(
                  text: getTranslated('continue_with_apple', context) ??
                      'Continue with Apple',
                  image: Images.appleLogo,
                  color: Theme.of(context).textTheme.bodyMedium?.color,
                ),
              ),
            ),
        ]);
      }

      return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        if (isGoogleEnabled) ...[
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () =>
                  googleLogin(context, widget.fromPage, widget.onLoginSuccess),
              child: SocialLoginButtonWidget(
                text: getTranslated('google', context) ?? 'Google',
                image: Images.google,
              ),
            ),
          ),
          const SizedBox(width: Dimensions.paddingSizeDefault),
        ],
        if (isAppleEnabled)
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () =>
                  appleLogin(context, widget.fromPage, widget.onLoginSuccess),
              child: SocialLoginButtonWidget(
                text: getTranslated('apple', context) ?? 'Apple',
                image: Images.appleLogo,
                color: Theme.of(context).textTheme.bodyMedium?.color,
              ),
            ),
          ),
      ]);
    });
  }
}

Future<void> route(
    bool isRoute,
    String? token,
    String? temporaryToken,
    ProfileModel? profileModel,
    String? errorMessage,
    String? loginMedium,
    String? phone,
    String? email,
    String? name,
    String? fromPage,
    VoidCallback? onLoginSuccess) async {
  final BuildContext? navContext = Get.context;
  if (navContext == null) return;

  final AuthController authProvider =
      Provider.of<AuthController>(navContext, listen: false);

  if (isRoute) {
    if (phone != null) {
      await authProvider.sendVerificationCode(
          Provider.of<SplashController>(navContext, listen: false).configModel!,
          SignUpModel(email: null, phone: phone),
          type: 'phone',
          fromPage: FromPage.login,
          toNavigateScreen: fromPage,
          onLoginSuccess: onLoginSuccess);
    } else if (token != null) {
      authProvider.navigateToHome(fromPage, onLoginSuccess);
    } else if (profileModel != null) {
      showModalBottomSheet(
          context: navContext,
          isScrollControlled: true,
          backgroundColor:
              Theme.of(navContext).primaryColor.withValues(alpha: 0),
          builder: (con) => ExistingAccountBottomSheet(
                profileModel: profileModel,
                socialLoginMedium: loginMedium!,
                con: con,
                tempToken: temporaryToken,
              ));
    } else if (temporaryToken != null && temporaryToken.isNotEmpty) {
      RouterHelper.getOtpRegistrationRoute(
          tempToken: temporaryToken,
          userInput: email ?? '',
          userName: name ?? '',
          action: RouteAction.pushNamedAndRemoveUntil,
          toNavigateScreen: fromPage,
          onLoginSuccess: onLoginSuccess);
    } else {
      showCustomSnackBar(errorMessage, navContext);
    }
  } else {
    showCustomSnackBar(errorMessage, navContext);
  }
}

Future<void> googleLogin(BuildContext context, String? fromPage,
    VoidCallback? onLoginSuccess) async {
  final SocialLoginModel socialLogin = SocialLoginModel();
  final GoogleSignInController googleController =
      Provider.of<GoogleSignInController>(context, listen: false);

  try {
    await googleController.login();

    if (googleController.wasCanceled) {
      return;
    }

    if (googleController.googleAccount != null) {
      final String id = googleController.googleAccount!.id;
      final String email = googleController.googleAccount!.email;
      final String? token =
          googleController.auth?.accessToken ?? googleController.idToken;
      final String? name = googleController.googleAccount!.displayName;

      if (token == null || token.isEmpty) {
        if (context.mounted) {
          showCustomSnackBar(
              getTranslated('something_went_wrong', context) ??
                  'Unable to retrieve Google access token.',
              context);
        }
        return;
      }

      socialLogin.email = email;
      socialLogin.medium = 'google';
      socialLogin.token = token;
      socialLogin.uniqueId = id;
      socialLogin.name = name;

      final BuildContext? navContext = Get.context;
      if (navContext != null && navContext.mounted) {
        await Provider.of<AuthController>(navContext, listen: false)
            .socialLogin(socialLogin, route, fromPage, onLoginSuccess);
      }
    } else if (googleController.errorMessage.isNotEmpty && context.mounted) {
      showCustomSnackBar(googleController.errorMessage, context);
    }
  } catch (er) {
    if (kDebugMode) {
      debugPrint('Google sign-in error: $er');
    }
    if (context.mounted) {
      showCustomSnackBar(
          googleController.errorMessage.isNotEmpty
              ? googleController.errorMessage
              : er.toString(),
          context);
    }
  }
}

Future<void> facebookLogin(BuildContext context, String? fromPage,
    VoidCallback? onLoginSuccess) async {
  // Facebook login disabled
}

Future<void> appleLogin(BuildContext context, String? fromPage,
    VoidCallback? onLoginSuccess) async {
  final SocialLoginModel socialLogin = SocialLoginModel();
  try {
    final bool available = await SignInWithApple.isAvailable();
    if (!available) {
      if (context.mounted) {
        showCustomSnackBar(
            'Sign in with Apple is not available on this device.', context);
      }
      return;
    }

    final AuthorizationCredentialAppleID credential =
        await SignInWithApple.getAppleIDCredential(
      scopes: <AppleIDAuthorizationScopes>[
        AppleIDAuthorizationScopes.email,
        AppleIDAuthorizationScopes.fullName,
      ],
    );

    final BuildContext? navContext = Get.context;
    if (navContext == null || !navContext.mounted) return;

    final AuthController authController =
        Provider.of<AuthController>(navContext, listen: false);
    final String email =
        await authController.onConfigurationAppleEmail(credential);

    final String fullName = <String?>[
      credential.givenName,
      credential.familyName,
    ].where((String? part) => part != null && part.trim().isNotEmpty).join(' ');

    socialLogin.email = email;
    socialLogin.medium = 'apple';
    socialLogin.token = credential.identityToken ?? credential.authorizationCode;
    socialLogin.uniqueId = credential.userIdentifier ?? credential.authorizationCode;
    socialLogin.name = fullName;

    await authController.socialLogin(
      socialLogin,
      route,
      fromPage,
      onLoginSuccess,
    );
  } on SignInWithAppleAuthorizationException catch (er) {
    if (er.code == AuthorizationErrorCode.canceled) {
      return;
    }
    if (kDebugMode) {
      debugPrint('Apple sign-in authorization error (${er.code}): ${er.message}');
    }
    if (context.mounted) {
      showCustomSnackBar(
          er.message.isNotEmpty
              ? er.message
              : (getTranslated('something_went_wrong', context) ??
                  'Apple Sign-In failed.'),
          context);
    }
  } catch (er) {
    if (kDebugMode) {
      debugPrint('Apple sign-in error: $er');
    }
    if (context.mounted) {
      showCustomSnackBar(
          getTranslated('something_went_wrong', context) ??
              'Apple Sign-In failed.',
          context);
    }
  }
}

class SocialLoginButtonWidget extends StatelessWidget {
  final String? text;
  final String image;
  final Color? color;
  final EdgeInsetsGeometry? padding;
  final SocialLoginOption? option;
  const SocialLoginButtonWidget(
      {super.key,
      this.text,
      required this.image,
      this.color,
      this.padding,
      this.option});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: padding ??
          const EdgeInsets.symmetric(
              vertical: Dimensions.paddingSizeSmall,
              horizontal: Dimensions.paddingSizeSmall),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? Colors.white.withValues(alpha: .06)
            : Colors.white.withValues(alpha: .88),
        borderRadius: BorderRadius.circular(18),
        border:
            Border.all(color: Colors.white.withValues(alpha: .95), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2C0166).withValues(alpha: .08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset(
            image,
            color: color,
            height: ResponsiveHelper.isTab(context) ? 22 : 18,
            width: ResponsiveHelper.isTab(context) ? 22 : 18,
          ),
          if (text != null) ...[
            const SizedBox(width: Dimensions.paddingSizeSmall),
            Flexible(
              child: Text(
                text!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textBold.copyWith(
                  fontSize: Dimensions.fontSizeDefault,
                  color: Theme.of(context).textTheme.bodyMedium?.color,
                ),
              ),
            )
          ],
        ],
      ),
    );
  }
}
