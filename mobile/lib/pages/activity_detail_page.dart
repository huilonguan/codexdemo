import 'package:flutter/material.dart';
import '../api/api_client.dart';
import '../models/models.dart';
import 'activity_chat_page.dart';

class ActivityDetailPage extends StatefulWidget {
  const ActivityDetailPage({
    super.key,
    required this.api,
    required this.activityId,
  });

  final ApiClient api;
  final int activityId;

  @override
  State<ActivityDetailPage> createState() => _ActivityDetailPageState();
}

class _ActivityDetailPageState extends State<ActivityDetailPage> {
  ActivityDetail? detail;
  bool loading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    try {
      final d = await widget.api.getActivityDetail(widget.activityId);
      setState(() => detail = d);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _join() async {
    await widget.api.joinActivity(widget.activityId);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('已提交/加入成功')));
    }
    _load();
  }

  @override
  Widget build(BuildContext context) {
    if (loading || detail == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final d = detail!;
    return Scaffold(
      appBar: AppBar(title: Text(d.title)),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          ListTile(title: const Text('活动类型'), subtitle: Text(d.activityTypeName)),
          ListTile(title: const Text('时间'), subtitle: Text(d.timeRangeText)),
          ListTile(title: const Text('地点'), subtitle: Text(d.address)),
          ListTile(title: const Text('人数'), subtitle: Text('${d.joinedCount}/${d.maxParticipants}')),
          ListTile(title: const Text('备注'), subtitle: Text(d.noteFiltered)),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: _join,
            child: Text(d.joinMode == 'FREE' ? '立即加入' : '申请加入'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ActivityChatPage(api: widget.api, activityId: d.id),
                ),
              );
            },
            child: const Text('进入群聊'),
          ),
        ],
      ),
    );
  }
}
