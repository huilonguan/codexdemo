import 'package:dio/dio.dart';
import '../models/models.dart';

class ApiClient {
  ApiClient({
    String baseUrl = 'http://localhost:3000/api/v1',
  }) : _dio = Dio(BaseOptions(baseUrl: baseUrl));

  final Dio _dio;
  String? _token;
  static const String _demoPhone = '13800138000';

  bool get isLoggedIn => _token != null && _token!.isNotEmpty;

  void setToken(String token) {
    _token = token;
  }

  Future<void> ensureDemoLogin() async {
    if (isLoggedIn) return;
    await loginByPhone(phone: _demoPhone);
  }

  Options _authOptions() {
    if (!isLoggedIn) {
      throw StateError('请先登录');
    }
    return Options(headers: {'Authorization': 'Bearer $_token'});
  }

  Future<String> loginByPhone({
    required String phone,
  }) async {
    final send = await _dio.post('/auth/send-code', data: {'phone': phone});
    final debugCode = send.data['data']['debugCode'] as String;
    final login = await _dio.post('/auth/login', data: {
      'phone': phone,
      'code': debugCode,
    });
    final token = login.data['data']['token'] as String;
    setToken(token);
    return token;
  }

  Future<List<ActivityItem>> searchActivities({
    required double lat,
    required double lng,
    int radiusKm = 10,
    int windowHours = 48,
    int? activityTypeId,
  }) async {
    final resp = await _dio.get('/activities/search', queryParameters: {
      'lat': lat,
      'lng': lng,
      'radiusKm': radiusKm,
      'windowHours': windowHours,
      if (activityTypeId != null) 'activityTypeId': activityTypeId,
    });
    final list = (resp.data['data'] as List).cast<Map<String, dynamic>>();
    return list.map(ActivityItem.fromJson).toList();
  }

  Future<ActivityDetail> getActivityDetail(int activityId) async {
    final resp = await _dio.get('/activities/$activityId');
    return ActivityDetail.fromJson(
        (resp.data['data'] as Map).cast<String, dynamic>());
  }

  Future<void> joinActivity(int activityId) async {
    await _dio.post('/activities/$activityId/join', options: _authOptions());
  }

  Future<void> createActivity({
    required int activityTypeId,
    required DateTime startTime,
    required DateTime endTime,
    required double lat,
    required double lng,
    required String address,
    required int maxParticipants,
    required String joinMode,
    required String note,
  }) async {
    await _dio.post('/activities',
        data: {
          'activityTypeId': activityTypeId,
          'startTime': startTime.toUtc().toIso8601String(),
          'endTime': endTime.toUtc().toIso8601String(),
          'lat': lat,
          'lng': lng,
          'address': address,
          'maxParticipants': maxParticipants,
          'joinMode': joinMode,
          'note': note,
        },
        options: _authOptions());
  }

  Future<List<ChatMessage>> getMessages(int activityId) async {
    final resp = await _dio.get('/activities/$activityId/messages',
        options: _authOptions());
    final list = (resp.data['data'] as List).cast<Map<String, dynamic>>();
    return list.map(ChatMessage.fromJson).toList();
  }

  Future<void> sendMessage(int activityId, String content) async {
    await _dio.post('/activities/$activityId/messages',
        data: {'content': content}, options: _authOptions());
  }
}
