import 'package:flutter/widgets.dart';

class ChatRouteObserver extends NavigatorObserver {
  final _routes = <Route<dynamic>>[];
  int? get visibleConversation {
    final name = _routes.lastOrNull?.settings.name;
    return name != null && name.startsWith('chat/')
        ? int.tryParse(name.substring(5))
        : null;
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.add(route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.remove(route);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.remove(route);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final index = oldRoute == null ? -1 : _routes.indexOf(oldRoute);
    if (index >= 0) {
      if (newRoute == null) {
        _routes.removeAt(index);
      } else {
        _routes[index] = newRoute;
      }
    }
  }
}
