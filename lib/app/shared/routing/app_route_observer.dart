import 'package:flutter/material.dart';

/// Subscribes via [RouteAware] to detect when a screen is covered or popped.
final RouteObserver<PageRoute<dynamic>> appRouteObserver =
    RouteObserver<PageRoute<dynamic>>();
