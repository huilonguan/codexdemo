import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../api/api_client.dart';

class CreateActivityPage extends StatefulWidget {
  const CreateActivityPage({super.key, required this.api});

  final ApiClient api;

  @override
  State<CreateActivityPage> createState() => _CreateActivityPageState();
}

class _CreateActivityPageState extends State<CreateActivityPage> {
  final addressController = TextEditingController(text: '人民广场地铁站');
  final noteController = TextEditingController(text: '一起打球，健康运动');
  int activityTypeId = 1;
  int maxParticipants = 6;
  String joinMode = 'FREE';
  DateTime startTime = DateTime.now().add(const Duration(hours: 3));
  DateTime endTime = DateTime.now().add(const Duration(hours: 5));
  double lat = 31.2304;
  double lng = 121.4737;
  bool creating = false;

  String _formatError(Object e) {
    if (e is StateError) return e.message.toString();
    if (e is DioException) {
      final code = e.response?.statusCode;
      final data = e.response?.data;
      if (data is Map && data['message'] != null) {
        return data['message'].toString();
      }
      if (code == 401) return '登录已过期，请重新登录';
      return '请求失败${code != null ? "($code)" : ""}';
    }
    return '未知错误，请稍后重试';
  }

  Future<void> _submit() async {
    if (creating) return;
    setState(() => creating = true);
    try {
      await widget.api.ensureDemoLogin();
      await widget.api.createActivity(
        activityTypeId: activityTypeId,
        startTime: startTime,
        endTime: endTime,
        lat: lat,
        lng: lng,
        address: addressController.text.trim(),
        maxParticipants: maxParticipants,
        joinMode: joinMode,
        note: noteController.text.trim(),
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('创建失败: ${_formatError(e)}')),
        );
      }
    } finally {
      if (mounted) setState(() => creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('创建活动')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          DropdownButtonFormField<int>(
            initialValue: activityTypeId,
            decoration: const InputDecoration(labelText: '活动类型'),
            items: const [
              DropdownMenuItem(value: 1, child: Text('篮球')),
              DropdownMenuItem(value: 4, child: Text('乒乓球')),
              DropdownMenuItem(value: 11, child: Text('跑步')),
              DropdownMenuItem(value: 43, child: Text('上自习')),
            ],
            onChanged: (v) => setState(() => activityTypeId = v ?? 1),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: addressController,
            decoration: const InputDecoration(labelText: '地点'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: noteController,
            decoration: const InputDecoration(labelText: '备注'),
            maxLines: 2,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: joinMode,
            decoration: const InputDecoration(labelText: '加入方式'),
            items: const [
              DropdownMenuItem(value: 'FREE', child: Text('自由加入')),
              DropdownMenuItem(value: 'APPROVAL', child: Text('需审批')),
            ],
            onChanged: (v) => setState(() => joinMode = v ?? 'FREE'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: creating ? null : _submit,
            child: Text(creating ? '发布中...' : '发布活动'),
          )
        ],
      ),
    );
  }
}
