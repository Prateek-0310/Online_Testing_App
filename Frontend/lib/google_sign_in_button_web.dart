import 'package:flutter/widgets.dart';
import 'package:google_sign_in_web/web_only.dart' as google_sign_in_web;

class GoogleSignInButton extends StatelessWidget {
  const GoogleSignInButton({
    required this.enabled,
    required this.onPressed,
    super.key,
  });

  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return AbsorbPointer(
      absorbing: !enabled,
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: SizedBox(
          height: 49,
          child: google_sign_in_web.renderButton(
            configuration: google_sign_in_web.GSIButtonConfiguration(
              type: google_sign_in_web.GSIButtonType.standard,
              theme: google_sign_in_web.GSIButtonTheme.outline,
              size: google_sign_in_web.GSIButtonSize.large,
              text: google_sign_in_web.GSIButtonText.continueWith,
              shape: google_sign_in_web.GSIButtonShape.rectangular,
              logoAlignment: google_sign_in_web.GSIButtonLogoAlignment.left,
            ),
          ),
        ),
      ),
    );
  }
}
