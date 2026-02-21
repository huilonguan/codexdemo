import 'package:flutter/material.dart';
import '../api/api_client.dart';
import '../models/models.dart';

class ActivityChatPage extends StatefulWidget {
  const ActivityChatPage({
    super.key,
    required this.api,
    required this.activityId,
  });

  final ApiClient api;
  final int activityId;

  @override
  State<ActivityChatPage> createState() => _ActivityChatPageState();
}

class _ActivityChatPageState extends State<ActivityChatPage> {
  final textController = TextEditingController();
  List<ChatMessage> messages = [];
  bool loading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    try {
      final list = await widget.api.getMessages(widget.activityId);
      setState(() => messages = list);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _send() async {
    final text = textController.text.trim();
    if (text.isEmpty) return;
    await widget.api.sendMessage(widget.activityId, text);
    textController.clear();
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('活动群聊')),
      body: Column(
        children: [
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    itemCount: messages.length,
                    itemBuilder: (_, index) {
                      final msg = messages[index];
                      return ListTile(
                        dense: true,
                        title: Text(msg.contentFiltered),
                        subtitle: Text(msg.createdAt),
                      );
                    },
                  ),
          ),
          SafeArea(
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: textController,
                    decoration: const InputDecoration(
                      hintText: '输入消息',
                      contentPadding: EdgeInsets.symmetric(horizontal: 12),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _send,
                  icon: const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
