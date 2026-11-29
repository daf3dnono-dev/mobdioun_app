/// وقت القراءة التقريبي بالنص العربي (حوالي 180 كلمة في الدقيقة).
String readingTime(dynamic wordCount) {
  final w = (wordCount is int) ? wordCount : int.tryParse('$wordCount') ?? 0;
  if (w <= 0) return '';
  final m = (w / 180).ceil();
  if (m <= 1) return 'دقيقة قراءة';
  if (m == 2) return 'دقيقتان قراءة';
  if (m <= 10) return '$m دقائق قراءة';
  return '$m دقيقة قراءة';
}
