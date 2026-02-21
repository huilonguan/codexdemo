import 'package:flutter/material.dart';
import '../api/api_client.dart';
import '../models/models.dart';
import 'activity_detail_page.dart';
import 'create_activity_page.dart';

class HomeMapPage extends StatefulWidget {
  const HomeMapPage({
    super.key,
    required this.api,
  });

  final ApiClient api;

  @override
  State<HomeMapPage> createState() => _HomeMapPageState();
}

class _HomeMapPageState extends State<HomeMapPage> {
  List<ActivityItem> activities = [];
  bool loading = false;

  // Demo location: Shanghai People's Square.
  double lat = 31.2304;
  double lng = 121.4737;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    try {
      final data = await widget.api.searchActivities(lat: lat, lng: lng);
      setState(() => activities = data);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('附近活动')),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => CreateActivityPage(api: widget.api)),
          );
          _load();
        },
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Container(
            height: 200,
            width: double.infinity,
            color: Colors.blueGrey.shade50,
            alignment: Alignment.center,
            child: const Text('地图区域（接入高德/Google SDK）'),
          ),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView.builder(
                      itemCount: activities.length,
                      itemBuilder: (_, i) {
                        final item = activities[i];
                        return ListTile(
                          title: Text(item.title),
                          subtitle: Text(
                            '${item.activityTypeName} · ${item.distanceM}m · ${item.startTime}',
                          ),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ActivityDetailPage(
                                api: widget.api,
                                activityId: item.id,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
