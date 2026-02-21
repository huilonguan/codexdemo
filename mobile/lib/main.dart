import 'package:flutter/material.dart';
import 'api/api_client.dart';
import 'pages/home_map_page.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final api = ApiClient();
  int currentIndex = 0;
  bool ready = false;
  bool bootstrapping = false;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    if (ready || bootstrapping) return;
    setState(() => bootstrapping = true);
    try {
      await api.ensureDemoLogin();
      if (mounted) setState(() => ready = true);
    } finally {
      if (mounted) setState(() => bootstrapping = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeMapPage(api: api),
      const Center(child: Text('活动')),
      const Center(child: Text('消息')),
      const Center(child: Text('我的')),
    ];

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        appBar: AppBar(
          title: const Text('Map Meetup MVP'),
          actions: [
            TextButton(
              onPressed: _bootstrap,
              child: Text(
                ready ? '已登录' : (bootstrapping ? '登录中...' : '一键登录'),
                style: const TextStyle(color: Colors.white),
              ),
            )
          ],
        ),
        body: pages[currentIndex],
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: currentIndex,
          onTap: (value) => setState(() => currentIndex = value),
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.map), label: '主页'),
            BottomNavigationBarItem(icon: Icon(Icons.event), label: '活动'),
            BottomNavigationBarItem(icon: Icon(Icons.chat), label: '消息'),
            BottomNavigationBarItem(icon: Icon(Icons.person), label: '我的'),
          ],
        ),
      ),
    );
  }
}
