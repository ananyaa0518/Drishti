import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../data/repositories/drishti_scope.dart';
import 'router.dart';

/// Root Drishti application widget.
class DrishtiApp extends StatefulWidget {
  const DrishtiApp({
    super.key,
    this.controller,
    this.initialLocation = '/',
  });

  final DrishtiController? controller;
  final String initialLocation;

  @override
  State<DrishtiApp> createState() => _DrishtiAppState();
}

class _DrishtiAppState extends State<DrishtiApp> {
  late final DrishtiController _controller;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? DrishtiController.createMock();
    _router = createAppRouter(initialLocation: widget.initialLocation);
    if (!_controller.initialized) {
      _controller.initialize();
    }
  }

  @override
  void dispose() {
    _router.dispose();
    if (widget.controller == null) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DrishtiScope(
      controller: _controller,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final highContrast = _controller.accessibility.highContrastEnabled;
          return MaterialApp.router(
            title: AppConstants.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.highContrastDark(),
            themeMode: highContrast ? ThemeMode.dark : ThemeMode.light,
            routerConfig: _router,
          );
        },
      ),
    );
  }
}
