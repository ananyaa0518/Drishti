import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../data/repositories/drishti_scope.dart';
import '../shared/components/components.dart';
import 'router.dart';

/// Root Drishti application widget.
/// Checks local persistence before deciding whether to open Welcome (first-time)
/// or Home (returning user with saved profile and completed onboarding).
class DrishtiApp extends StatefulWidget {
  const DrishtiApp({
    super.key,
    this.controller,
    this.initialLocation,
  });

  final DrishtiController? controller;
  final String? initialLocation;

  @override
  State<DrishtiApp> createState() => _DrishtiAppState();
}

class _DrishtiAppState extends State<DrishtiApp> {
  late final DrishtiController _controller;
  GoRouter? _router;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? DrishtiController.createMock();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    if (!_controller.initialized) {
      await _controller.initialize();
    }
    if (!mounted) return;
    final startLocation = widget.initialLocation ??
        (_controller.isReturningUser ? '/home' : '/');
    _router = createAppRouter(initialLocation: startLocation);
    setState(() => _ready = true);
  }

  @override
  void dispose() {
    _router?.dispose();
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
          if (!_ready || _router == null) {
            return MaterialApp(
              title: AppConstants.appName,
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light(),
              darkTheme: AppTheme.highContrastDark(),
              themeMode: highContrast ? ThemeMode.dark : ThemeMode.light,
              home: const Scaffold(
                body: LoadingState(message: 'Opening Drishti...'),
              ),
            );
          }
          return MaterialApp.router(
            title: AppConstants.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.highContrastDark(),
            themeMode: highContrast ? ThemeMode.dark : ThemeMode.light,
            routerConfig: _router!,
          );
        },
      ),
    );
  }
}
