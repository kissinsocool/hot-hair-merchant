import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../data/admin_repository.dart';

/// Funnel stages whose per-event rows the overview can open.
enum AdminEventDetailKind {
  bookingStarted('booking_started', '开始预约明细'),
  salonDetailClick('salon_detail_click', '门店点击明细');

  const AdminEventDetailKind(this.eventName, this.title);

  final String eventName;
  final String title;

  bool get tracksSubmission => this == AdminEventDetailKind.bookingStarted;
}

/// Lists who produced one funnel event on one business day.
class AdminEventDetailsScreen extends StatefulWidget {
  const AdminEventDetailsScreen({
    super.key,
    required this.repository,
    required this.kind,
    required this.date,
  });

  final AdminRepository repository;
  final AdminEventDetailKind kind;

  /// Business day (`yyyy-MM-dd`) the overview counted.
  final String date;

  @override
  State<AdminEventDetailsScreen> createState() =>
      _AdminEventDetailsScreenState();
}

class _AdminEventDetailsScreenState extends State<AdminEventDetailsScreen> {
  static final _timeFormat = DateFormat('MM-dd HH:mm:ss');

  late Future<List<Map<String, dynamic>>> _rows = _load();
  bool _onlyNotSubmitted = false;

  Future<List<Map<String, dynamic>>> _load() => widget.repository
      .fetchAnalyticsEventDetails(
        name: widget.kind.eventName,
        date: widget.date,
      );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.bgCream,
    appBar: AppBar(title: Text('${widget.kind.title}（${widget.date}）')),
    body: FutureBuilder<List<Map<String, dynamic>>>(
      future: _rows,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('明细加载失败，请重试'),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => setState(() => _rows = _load()),
                  child: const Text('重新加载'),
                ),
              ],
            ),
          );
        }
        return _buildList(snapshot.data!);
      },
    ),
  );

  Widget _buildList(List<Map<String, dynamic>> all) {
    final tracksSubmission = widget.kind.tracksSubmission;
    final rows = tracksSubmission && _onlyNotSubmitted
        ? all.where((row) => row['bookingSubmitted'] != true).toList()
        : all;
    final signedInUsers = {
      for (final row in all)
        if ((row['userId'] as String? ?? '').isNotEmpty) row['userId'],
    }.length;
    final guestEvents = all
        .where((row) => (row['userId'] as String? ?? '').isEmpty)
        .length;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Wrap(
          spacing: 16,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('共 ${all.length} 次'),
            Text('登录用户 $signedInUsers 人'),
            Text('未登录访客 $guestEvents 次'),
            if (tracksSubmission)
              FilterChip(
                label: const Text('只看未提交'),
                selected: _onlyNotSubmitted,
                onSelected: (value) =>
                    setState(() => _onlyNotSubmitted = value),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (rows.isEmpty)
          const Center(
            child: Padding(padding: EdgeInsets.all(32), child: Text('暂无记录')),
          )
        else
          Card(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: [
                  const DataColumn(label: Text('时间')),
                  const DataColumn(label: Text('用户')),
                  const DataColumn(label: Text('手机号')),
                  const DataColumn(label: Text('门店')),
                  if (tracksSubmission) ...const [
                    DataColumn(label: Text('服务')),
                    DataColumn(label: Text('当天提交预约')),
                  ],
                ],
                rows: [for (final row in rows) _buildRow(row, tracksSubmission)],
              ),
            ),
          ),
      ],
    );
  }

  DataRow _buildRow(Map<String, dynamic> row, bool tracksSubmission) {
    final createdAt = DateTime.tryParse(row['createdAt'] as String? ?? '');
    final user = row['user'] is Map
        ? Map<String, dynamic>.from(row['user'] as Map)
        : null;
    final userId = row['userId'] as String? ?? '';
    final displayName = user?['displayName'] as String? ?? '';
    final account = user?['account'] as String? ?? '';
    final userLabel = userId.isEmpty
        ? '未登录访客'
        : displayName.isNotEmpty
        ? displayName
        : account.isNotEmpty
        ? account
        : user == null
        ? '用户已删除'
        : '未设置昵称';
    final phone = user?['phone'] as String? ?? '';
    final salonName = row['salonName'] as String? ?? '';
    final serviceName = row['serviceName'] as String? ?? '';
    return DataRow(
      cells: [
        DataCell(
          Text(createdAt == null ? '-' : _timeFormat.format(createdAt.toLocal())),
        ),
        DataCell(
          Text(
            userLabel,
            style: userId.isEmpty ? TextStyle(color: Colors.grey[600]) : null,
          ),
        ),
        DataCell(SelectableText(phone.isEmpty ? '-' : phone)),
        DataCell(Text(salonName.isEmpty ? '-' : salonName)),
        if (tracksSubmission) ...[
          DataCell(Text(serviceName.isEmpty ? '-' : serviceName)),
          DataCell(
            row['bookingSubmitted'] == true
                ? const Text('已提交', style: TextStyle(color: Colors.green))
                : Text(
                    userId.isEmpty ? '无法判断' : '未提交',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
          ),
        ],
      ],
    );
  }
}
