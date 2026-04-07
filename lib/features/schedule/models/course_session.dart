class CourseSession {
  const CourseSession({
    required this.id,
    required this.title,
    required this.chapter,
    required this.room,
    required this.teacher,
    required this.teacherAvatar,
    required this.startAt,
    required this.endAt,
  });

  final String id;
  final String title;
  final String chapter;
  final String room;
  final String teacher;
  final String teacherAvatar;
  final DateTime startAt;
  final DateTime endAt;
}
