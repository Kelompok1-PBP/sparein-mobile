import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sparein_mobile/core/auth/auth_state.dart';
import 'package:sparein_mobile/core/auth/register_page.dart';
import 'package:sparein_mobile/core/auth/sign_in_page.dart';
import 'package:sparein_mobile/core/network/api_client.dart';
import 'package:sparein_mobile/core/theme/app_theme.dart';
import 'package:sparein_mobile/core/widgets/account_menu_page.dart';
import 'package:sparein_mobile/modules/devices/device_detail_page.dart';
import 'package:sparein_mobile/modules/diagnostics/models/device_option.dart';
import 'package:sparein_mobile/modules/diagnostics/screens/diagnose_screen.dart';
import 'package:sparein_mobile/modules/diagnostics/screens/history_screen.dart';
import 'package:sparein_mobile/modules/diagnostics/services/diagnostics_service.dart';
import 'package:sparein_mobile/modules/guides/guide_detail_page.dart';
import 'package:sparein_mobile/modules/guides/guides_page.dart';
import 'package:sparein_mobile/modules/guides/repair_guide.dart';
import 'package:sparein_mobile/modules/journal/journal_detail_page.dart';
import 'package:sparein_mobile/modules/journal/journal_form_page.dart';
import 'package:sparein_mobile/modules/journal/journal_models.dart'
    show RepairLogItem;
import 'package:sparein_mobile/modules/parts/part_detail_page.dart';
import 'package:sparein_mobile/modules/parts/part_form_page.dart';
import 'package:sparein_mobile/modules/devices/devices_page.dart';
import 'package:sparein_mobile/modules/devices/devices_service.dart';
import 'package:sparein_mobile/modules/diagnostics/diagnostics_page.dart';
import 'package:sparein_mobile/modules/journal/journal_page.dart';
import 'package:sparein_mobile/modules/journal/journal_service.dart';
import 'package:sparein_mobile/modules/parts/parts_page.dart';
import 'package:sparein_mobile/modules/parts/parts_service.dart';

/// Ukuran layar HP yang umum: kecil, sedang, dan besar, plus font diperbesar.
const _screens = [
  (name: 'kecil 320dp', size: Size(320, 640), scale: 1.0),
  (name: 'kecil 320dp font 1.3x', size: Size(320, 640), scale: 1.3),
  (name: 'sedang 360dp font 1.15x', size: Size(360, 780), scale: 1.15),
  (name: 'besar 412dp', size: Size(412, 915), scale: 1.0),
];

final _device = {
  'name': 'Samsung Galaxy A05s dengan nama yang cukup panjang',
  'slug': 'galaxy-a05s',
  'brand': 'Samsung',
  'category': 'android-phone',
  'category_name': 'Android Phone',
  'image_url': '',
  'summary': 'Ringkasan',
  'repairability_score': 7,
};

final _part = {
  'id': 1,
  'slug': 'baterai-a05s',
  'name': 'Baterai pengganti Samsung Galaxy A05s kapasitas besar',
  'part_number': 'EB-BA055ABY-123456',
  'category': 'battery',
  'category_label': 'Baterai',
  'image_url': '',
  'lowest_price': 185000,
  'description': 'Baterai Li-ion pengganti dengan kapasitas yang sama.',
  'compatibilities': [
    {
      'device_slug': 'galaxy-a05s',
      'device_name': 'Samsung Galaxy A05s dengan nama panjang',
      'note': 'Cocok untuk semua varian memori',
    },
  ],
  'sources': [
    {
      'vendor_name': 'Toko Servis Elektronik Jaya Abadi Sentosa',
      'city': 'Kota Administrasi Jakarta Selatan',
      'url': 'https://toko.test/baterai',
      'last_checked': '2026-12-01',
      'price': 185000,
      'currency': 'IDR',
      'contact': '0812-3456-7890',
    },
  ],
};

final _guide = {
  'id': 1,
  'title': 'Ganti baterai Samsung Galaxy A05s dengan aman tanpa merusak casing',
  'slug': 'ganti-baterai',
  'url': '/guides/ganti-baterai/',
  'summary': 'Langkah lengkap mengganti baterai.',
  'device': 1,
  'device_name': 'Samsung Galaxy A05s dengan nama panjang',
  'difficulty': 'Very difficult',
  'time_required_minutes': 120,
  'warnings': [
    {'level': 'danger', 'message': 'Baterai yang menggembung bisa terbakar.'},
  ],
  'steps': [
    {
      'order': 1,
      'title': 'Matikan perangkat dan lepas kartu SIM',
      'image_url': '',
    },
  ],
};

Map<String, dynamic> _log(int id) => {
  'id': id,
  'title': 'Mengganti LCD HP yang retak di bagian pojok kanan atas',
  'status': 'in_progress',
  'status_label': 'Sedang dikerjakan',
  'cost_spent': 1250000,
  'notes': '',
  'repaired_at': '2026-12-01',
  'device': 'galaxy-a05s',
  'device_name': 'Samsung Galaxy A05s dengan nama panjang',
  'guide': null,
  'guide_title': null,
  'impact': null,
};

http.Response _route(http.Request req) {
  final path = req.url.path;
  if (path.startsWith('/api/v1/devices/')) {
    return http.Response(
      jsonEncode({
        'count': 2,
        'results': [_device, _device],
      }),
      200,
    );
  }
  if (path.startsWith('/api/v1/parts/')) {
    return http.Response(
      jsonEncode({
        'count': 1,
        'results': [_part],
      }),
      200,
    );
  }
  if (path == '/api/v1/symptoms/') {
    return http.Response(
      jsonEncode([
        {
          'id': 1,
          'title': 'Baterai cepat habis padahal jarang dipakai seharian',
          'slug': 'baterai',
          'description': 'Dari 100% ke 20% kurang dari 3 jam.',
          'severity': 'high',
          'severity_label': 'Tinggi',
          'device': 'galaxy-a05s',
          'device_name': 'Samsung',
        },
      ]),
      200,
    );
  }
  if (path == '/api/v1/diagnosis-sessions/') {
    return http.Response(
      jsonEncode([
        {
          'id': 1,
          'device': 'galaxy-a05s',
          'device_name': 'Samsung Galaxy A05s dengan nama yang cukup panjang',
          'symptoms': [1, 2, 3],
          'results': [
            {
              'title': 'Baterai sudah aus karena umur pemakaian',
              'likelihood': 'high',
              'likelihood_label': 'Tinggi',
              'note': 'Umum di HP yang dipakai lebih dari 2 tahun.',
            },
          ],
          'created_at': '2026-12-09T07:05:00Z',
        },
      ]),
      200,
    );
  }
  if (path == '/api/guides/') {
    return http.Response(
      jsonEncode({
        'results': [_guide],
      }),
      200,
    );
  }
  if (path == '/api/v1/journal/options/') {
    return http.Response('{"devices":[],"guides":[],"prefill":null}', 200);
  }
  if (path == '/api/v1/journal/summary/') {
    return http.Response(
      jsonEncode({
        'summary': {
          'repairs': 128,
          'waste_avoided_kg': 1234.5,
          'cost_avoided': 987654321,
        },
        'site': {'repairs': 1, 'waste_avoided_kg': 1, 'cost_avoided': 1},
        'by_status': {
          'planned': 12,
          'in_progress': 30,
          'succeeded': 128,
          'failed': 4,
        },
      }),
      200,
    );
  }
  if (path == '/api/v1/journal/') {
    return http.Response(
      jsonEncode({
        'count': 2,
        'results': [_log(1), _log(2)],
      }),
      200,
    );
  }
  return http.Response('[]', 200);
}

Future<void> _render(
  WidgetTester tester,
  ({String name, Size size, double scale}) screen,
  Widget page,
) async {
  tester.view.physicalSize = screen.size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = screen.scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(MaterialApp(theme: buildAppTheme(), home: page));
  await tester.pumpAndSettle();
}

void main() {
  final client = MockClient((req) async => _route(req));
  // endpoint detail mengembalikan satu objek, bukan daftar
  final detailClient = MockClient((req) async {
    final path = req.url.path;
    if (path.startsWith('/api/v1/devices/')) {
      return http.Response(jsonEncode(_device), 200);
    }
    if (path.startsWith('/api/v1/parts/')) {
      return http.Response(jsonEncode(_part), 200);
    }
    if (path.startsWith('/api/v1/journal/')) {
      return http.Response(jsonEncode(_log(1)), 200);
    }
    return _route(req);
  });
  final member = AuthState()
    ..signIn(
      token: 't',
      username: 'pengguna-dengan-nama-panjang',
      role: 'contributor',
    );

  final pages = <String, Widget Function()>{
    'Perangkat': () => DevicesPage(
      service: DevicesService(
        api: ApiClient(baseUrl: 'http://h', client: client),
      ),
    ),
    'Diagnosa': () => DiagnosticsPage(
      api: ApiClient(baseUrl: 'http://h', client: client),
    ),
    'Suku Cadang': () => PartsPage(
      service: PartsService(
        api: ApiClient(baseUrl: 'http://h', client: client, auth: member),
      ),
    ),
    'Jurnal member': () => JournalPage(
      service: JournalService(baseUrl: 'http://h', client: client),
    ),
    'Menu akun': () => AccountMenuPage(auth: member),
    'Menu akun tamu': () => AccountMenuPage(auth: AuthState()),
    'Detail perangkat': () => DeviceDetailPage(
      slug: 'galaxy-a05s',
      title: 'Samsung Galaxy A05s',
      service: DevicesService(
        api: ApiClient(baseUrl: 'http://h', client: detailClient),
      ),
    ),
    'Detail suku cadang': () => PartDetailPage(
      slug: 'baterai-a05s',
      title: 'Baterai',
      service: PartsService(
        api: ApiClient(baseUrl: 'http://h', client: detailClient, auth: member),
      ),
    ),
    'Form suku cadang': () => PartFormPage(
      service: PartsService(
        api: ApiClient(baseUrl: 'http://h', client: client, auth: member),
      ),
    ),
    'Layar diagnosa': () => DiagnoseScreen(
      device: DeviceOption.fromJson(_device),
      service: DiagnosticsService(
        api: ApiClient(baseUrl: 'http://h', client: client),
      ),
    ),
    'Riwayat diagnosa': () => HistoryScreen(
      service: DiagnosticsService(
        api: ApiClient(baseUrl: 'http://h', client: client, auth: member),
      ),
    ),
    'Detail catatan': () => JournalDetailPage(
      initialLog: RepairLogItem.fromJson(_log(1)),
      service: JournalService(baseUrl: 'http://h', client: detailClient),
    ),
    'Form catatan': () => JournalFormPage(
      service: JournalService(baseUrl: 'http://h', client: client),
    ),
    'Katalog panduan': () => GuidesPage(
      apiClient: ApiClient(baseUrl: 'https://h', client: client),
    ),
    'Detail panduan': () => GuideDetailPage(
      guide: RepairGuide.fromJson(_guide),
      toggleSaved: () async => true,
      openJournal: () {},
    ),
    'Masuk': () => const SignInPage(),
    'Daftar': () => const RegisterPage(),
  };

  for (final screen in _screens) {
    for (final entry in pages.entries) {
      testWidgets('${entry.key} tidak overflow di layar ${screen.name}', (
        tester,
      ) async {
        await _render(tester, screen, entry.value());
        expect(tester.takeException(), isNull);
      });
    }
  }
}
