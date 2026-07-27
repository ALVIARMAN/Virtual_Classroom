import 'package:flutter/material.dart';

class NavigationService {
  NavigationService._();
  static final NavigationService instance = NavigationService._();

  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  bool _isNavigating = false;

  Future<dynamic> navigateTo(Widget page) async {
    if (navigatorKey.currentState == null) {
      debugPrint("Navigator state is null, delaying navigation...");
      await Future.delayed(const Duration(milliseconds: 500));
      return navigateTo(page);
    }
    
    if (_isNavigating) {
      debugPrint("Navigation already in progress, skipping...");
      return null;
    }

    _isNavigating = true;
    try {
      return await navigatorKey.currentState!.push(
        MaterialPageRoute(builder: (context) => page),
      );
    } finally {
      _isNavigating = false;
    }
  }

  Future<dynamic> pushReplacement(Widget page) async {
    if (navigatorKey.currentState == null) {
      debugPrint("Navigator state is null, delaying navigation...");
      await Future.delayed(const Duration(milliseconds: 500));
      return pushReplacement(page);
    }

    _isNavigating = true;
    try {
      return await navigatorKey.currentState!.pushReplacement(
        MaterialPageRoute(builder: (context) => page),
      );
    } finally {
      _isNavigating = false;
    }
  }

  Future<dynamic> pushNamed(String routeName, {Object? arguments}) {
    return navigatorKey.currentState!.pushNamed(routeName, arguments: arguments);
  }

  void goBack() {
    return navigatorKey.currentState!.pop();
  }

  void popUntil(String routeName) {
    navigatorKey.currentState!.popUntil(ModalRoute.withName(routeName));
  }
}
