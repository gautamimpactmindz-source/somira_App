import 'package:get/get.dart';

import '../../../shared/services/audio_playback_feedback.dart';
import '../models/calm_flow_item.dart';
import '../services/calm_flow_service.dart';

class CalmController extends GetxController {
  final loading = true.obs;

  final displayFlows = <CalmFlowItem>[].obs;

  @override
  void onInit() {
    super.onInit();
    AudioPlaybackFeedback.dismissIfOpen();
    loadData();
  }

  @override
  void onReady() {
    super.onReady();
    AudioPlaybackFeedback.dismissIfOpen();
  }

  Future<void> loadData() async {
    try {
      loading.value = true;

      final apiData =
          await CalmFlowService.instance.fetchCalmFlows();

      displayFlows.assignAll(apiData);

    } catch (e) {
      print(e);

      displayFlows.assignAll([]);

    } finally {
      loading.value = false;
    }
  }
}