import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hot_pepper_merchant/features/admin/data/admin_repository.dart';
import 'package:hot_pepper_merchant/features/admin/presentation/pages/admin_overview_page.dart';

class _Repository extends AdminRepository {
  bool reportsFunnelDate = true;
  final requests = <(String, String)>[];

  @override
  Future<Map<String, dynamic>> fetchOverview() async => {
    if (reportsFunnelDate) 'funnelDate': '2026-11-28',
    'funnel': {
      'counts': {'booking_started': 3, 'salon_detail_click': 1},
    },
  };

  @override
  Future<List<Map<String, dynamic>>> fetchAnalyticsEventDetails({
    required String name,
    required String date,
  }) async {
    requests.add((name, date));
    if (name == 'salon_detail_click') {
      return [
        {
          'createdAt': '2026-11-28T01:00:00.000Z',
          'userId': 'u1',
          'user': {'account': 'acc1', 'displayName': '小王', 'phone': '138'},
          'salonName': '二号店',
        },
      ];
    }
    return [
      {
        'createdAt': '2026-11-28T04:00:00.000Z',
        'userId': '',
        'user': null,
        'salonName': '二号店',
        'serviceName': '',
        'bookingSubmitted': false,
      },
      {
        'createdAt': '2026-11-28T03:00:00.000Z',
        'userId': 'u2',
        'user': {'account': 'acc2', 'displayName': '', 'phone': ''},
        'salonName': '一号店',
        'serviceName': '剪发',
        'bookingSubmitted': false,
      },
      {
        'createdAt': '2026-11-28T02:00:00.000Z',
        'userId': 'u1',
        'user': {'account': 'acc1', 'displayName': '小王', 'phone': '138'},
        'salonName': '一号店',
        'serviceName': '剪发',
        'bookingSubmitted': true,
      },
    ];
  }
}

Future<void> _mount(WidgetTester tester, _Repository repository) async {
  tester.view.physicalSize = const Size(1400, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: AdminOverviewPage(
          repository: repository,
          onLogout: () {},
          active: true,
          refreshVersion: 0,
          onChanged: () {},
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('booking start card opens who started booking on the funnel day', (
    tester,
  ) async {
    final repository = _Repository();
    await _mount(tester, repository);

    await tester.tap(find.text('昨日开始预约'));
    await tester.pumpAndSettle();

    expect(repository.requests, [('booking_started', '2026-11-28')]);
    expect(find.text('开始预约明细（2026-11-28）'), findsOneWidget);
    expect(find.text('共 3 次'), findsOneWidget);
    expect(find.text('登录用户 2 人'), findsOneWidget);
    expect(find.text('未登录访客 1 次'), findsOneWidget);
    expect(find.text('小王'), findsOneWidget);
    expect(find.text('acc2'), findsOneWidget);
    expect(find.text('未登录访客'), findsOneWidget);
    expect(find.text('已提交'), findsOneWidget);
    expect(find.text('未提交'), findsOneWidget);
    expect(find.text('无法判断'), findsOneWidget);

    await tester.tap(find.text('只看未提交'));
    await tester.pumpAndSettle();
    expect(find.text('已提交'), findsNothing);
    expect(find.text('acc2'), findsOneWidget);
  });

  testWidgets('salon click card opens click details without submission column', (
    tester,
  ) async {
    final repository = _Repository();
    await _mount(tester, repository);

    await tester.tap(find.text('昨日门店点击'));
    await tester.pumpAndSettle();

    expect(repository.requests, [('salon_detail_click', '2026-11-28')]);
    expect(find.text('门店点击明细（2026-11-28）'), findsOneWidget);
    expect(find.text('二号店'), findsOneWidget);
    expect(find.text('当天提交预约'), findsNothing);
    expect(find.text('只看未提交'), findsNothing);
  });

  testWidgets('funnel cards stay inert when the backend reports no funnel day', (
    tester,
  ) async {
    final repository = _Repository()..reportsFunnelDate = false;
    await _mount(tester, repository);

    await tester.tap(find.text('昨日开始预约'));
    await tester.pumpAndSettle();

    expect(repository.requests, isEmpty);
    expect(find.textContaining('明细'), findsNothing);
  });
}
