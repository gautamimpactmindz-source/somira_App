import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/sleep_tab_gate_controller.dart';
import '../controllers/sleep_view_controller.dart';
import 'sleep_completion_view.dart';
import 'sleep_view.dart';

/// Registers [SleepViewController] for the Night tab so tab changes and route
/// pushes can stop sleep-session audio reliably.
class _SleepViewHost extends StatefulWidget {
  const _SleepViewHost();

  @override
  State<_SleepViewHost> createState() => _SleepViewHostState();
}

class _SleepViewHostState extends State<_SleepViewHost> {
  @override
  void initState() {
    super.initState();
    if (!Get.isRegistered<SleepViewController>()) {
      Get.put(SleepViewController());
    }
  }

  @override
  void dispose() {
    if (Get.isRegistered<SleepViewController>()) {
      unawaited(Get.find<SleepViewController>().stopSleepForNavigation());
      Get.delete<SleepViewController>();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SleepView();
}

/// Same backdrop as the sleep flows while journey completion is resolving, so
/// the Night tab never flashes the main orb UI before switching to completion.
class _SleepTabGatePlaceholder extends StatelessWidget {
  const _SleepTabGatePlaceholder();

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: Image.asset(
            'assets/images/nightbck.png',
            fit: BoxFit.cover,
          ),
        ),
        const Center(
          child: SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Color(0xCCFFFFFF),
            ),
          ),
        ),
      ],
    );
  }
}

/// Night tab body: main sleep orb after the guided journey, or completion
/// screen when “Seven Nights of Better Sleep” is finished on the server.
class SleepTabContentView extends StatelessWidget {
  const SleepTabContentView({super.key});

  @override
  Widget build(BuildContext context) {
    final gate = Get.put(SleepTabGateController(), permanent: true);
    gate.syncSevenNightsFromServer();
    return GetBuilder<SleepTabGateController>(
      builder: (gate) {
        if (gate.checkingSevenNights) {
          return const _SleepTabGatePlaceholder();
        }
        if (gate.sevenNightsComplete) {
          return const SleepCompletionView(showBottomChrome: false);
        }
        return const _SleepViewHost();
      },
    );
  }
}
