class CalmJourneyStep {
  const CalmJourneyStep({
    required this.id,
    required this.content,
    required this.durationSeconds,
    required this.audioUrl,
    required this.audioClipSeconds,
  });

  final String id;
  final String content;
  final int durationSeconds;
  final String audioUrl;
  final int audioClipSeconds;

  factory CalmJourneyStep.fromJson(Map<String, dynamic> json) {
    final audio = json['audio'];
    var audioUrl = '';
    var audioClipSeconds = 0;
    if (audio is Map<String, dynamic>) {
      audioUrl = (audio['url'] ?? '').toString();
      final ad = audio['duration'];
      if (ad is int) {
        audioClipSeconds = ad;
      } else if (ad is num) {
        audioClipSeconds = ad.round();
      }
    }

    var durationSeconds = 0;
    final d = json['duration'];
    if (d is int) {
      durationSeconds = d;
    } else if (d is num) {
      durationSeconds = d.round();
    }

    return CalmJourneyStep(
      id: (json['_id'] ?? '').toString(),
      content: (json['content'] ?? '').toString(),
      durationSeconds: durationSeconds,
      audioUrl: audioUrl,
      audioClipSeconds: audioClipSeconds,
    );
  }
}

class CalmFlowJourney {
  const CalmFlowJourney({
    required this.id,
    required this.title,
    required this.description,
    required this.duration,
    required this.steps,
  });

  final String id;
  final String title;
  final String description;
  final int duration;
  final List<CalmJourneyStep> steps;

  factory CalmFlowJourney.fromJson(Map<String, dynamic> data) {
    var duration = 0;
    final dv = data['duration'];
    if (dv is int) {
      duration = dv;
    } else if (dv is num) {
      duration = dv.round();
    }

    final rawSteps = data['steps'];
    final steps = <CalmJourneyStep>[];
    if (rawSteps is List<dynamic>) {
      for (final s in rawSteps) {
        if (s is Map<String, dynamic>) {
          final step = CalmJourneyStep.fromJson(s);
          if (step.audioUrl.isNotEmpty) {
            steps.add(step);
          }
        }
      }
    }

    return CalmFlowJourney(
      id: (data['_id'] ?? '').toString(),
      title: (data['title'] ?? '').toString(),
      description: (data['desc'] ?? '').toString(),
      duration: duration,
      steps: steps,
    );
  }
}
