class CalmFlowStep {
  const CalmFlowStep({
    required this.id,
    required this.title,
    required this.description,
    required this.content,
    required this.durationSeconds,
    required this.audioUrl,
  });

  final String id;
  final String title;
  final String description;
  final String content;
  final int durationSeconds;
  final String audioUrl;
}
