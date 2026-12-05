import 'package:app_links/app_links.dart';
import 'package:material_ui/material_ui.dart';

import 'package:kodev_ui/kodev_ui.dart';

import 'src/app.dart';
import 'src/join/join_memory.dart';
import 'src/join/koracle_api.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  KODevFontLicenses.register();
  runApp(
    KOracleApp(
      api: KoracleApi(baseUrl: Uri.parse(koracleServerUrl)),
      memory: PreferencesJoinMemory(),
      // Created before the first frame so the link that opened the app is
      // not missed.
      links: AppLinks().uriLinkStream,
    ),
  );
}
