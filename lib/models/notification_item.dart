class NotificationItem {
  final String id;
  final String title;
  final String subtitle;
  final String dateLabel;
  final String type;
  final bool isRead;
  final String? mediaId;

  const NotificationItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.dateLabel,
    required this.type,
    this.isRead = false,
    this.mediaId,
  });

  NotificationItem copyWith({
    String? id,
    String? title,
    String? subtitle,
    String? dateLabel,
    String? type,
    bool? isRead,
    String? mediaId,
  }) {
    return NotificationItem(
      id: id ?? this.id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      dateLabel: dateLabel ?? this.dateLabel,
      type: type ?? this.type,
      isRead: isRead ?? this.isRead,
      mediaId: mediaId ?? this.mediaId,
    );
  }
}
