int _asInt(dynamic value, {int fallback = 0}) {
  if (value == null) return fallback;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString()) ?? fallback;
}

class ActivityItem {
  final int id;
  final String title;
  final String activityTypeName;
  final String startTime;
  final int distanceM;

  ActivityItem({
    required this.id,
    required this.title,
    required this.activityTypeName,
    required this.startTime,
    required this.distanceM,
  });

  factory ActivityItem.fromJson(Map<String, dynamic> json) => ActivityItem(
        id: _asInt(json['id']),
        title: json['title'] as String,
        activityTypeName: json['activity_type_name'] as String? ?? '-',
        startTime: json['start_time'] as String? ?? '-',
        distanceM: _asInt(json['distance_m']),
      );
}

class ActivityDetail {
  final int id;
  final String title;
  final String activityTypeName;
  final String address;
  final int joinedCount;
  final int maxParticipants;
  final String joinMode;
  final String noteFiltered;
  final String timeRangeText;

  ActivityDetail({
    required this.id,
    required this.title,
    required this.activityTypeName,
    required this.address,
    required this.joinedCount,
    required this.maxParticipants,
    required this.joinMode,
    required this.noteFiltered,
    required this.timeRangeText,
  });

  factory ActivityDetail.fromJson(Map<String, dynamic> json) => ActivityDetail(
        id: _asInt(json['id']),
        title: json['title'] as String? ?? '',
        activityTypeName: json['activity_type_name'] as String? ?? '',
        address: json['address'] as String? ?? '',
        joinedCount: _asInt(json['joined_count']),
        maxParticipants: _asInt(json['max_participants']),
        joinMode: json['join_mode'] as String? ?? 'FREE',
        noteFiltered: json['note_filtered'] as String? ?? '',
        timeRangeText:
            '${json['start_time'] as String? ?? ''} ~ ${json['end_time'] as String? ?? ''}',
      );
}

class ChatMessage {
  final int id;
  final String contentFiltered;
  final String createdAt;

  ChatMessage({
    required this.id,
    required this.contentFiltered,
    required this.createdAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
        id: _asInt(json['id']),
        contentFiltered: json['content_filtered'] as String? ?? '',
        createdAt: json['created_at'] as String? ?? '',
      );
}
