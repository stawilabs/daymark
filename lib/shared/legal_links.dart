import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// The terms and the privacy policy on the website.
class LegalLinks extends StatelessWidget {
  const LegalLinks({super.key});

  static final terms = Uri.parse('https://daymark.stawi.org/terms/');
  static final privacy = Uri.parse('https://daymark.stawi.org/privacy/');

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    children: [
      TextButton(
        onPressed: () => launchUrl(terms),
        child: const Text('Terms of use'),
      ),
      TextButton(
        onPressed: () => launchUrl(privacy),
        child: const Text('Privacy policy'),
      ),
    ],
  );
}
