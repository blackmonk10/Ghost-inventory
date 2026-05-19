import 'package:url_launcher/url_launcher.dart';

Future<void> openEbaySellPage() async {
  final Uri url = Uri.parse(
    'https://www.ebay.com/sl/sell'
  );
  if (!await launchUrl(
    url,
    mode: LaunchMode.externalApplication,
  )) {
    throw Exception('Could not launch ebay');
  }
}