import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';

/// Responsive, scrollable page wrapper enforcing comfortable padding,
/// max readable width on web/tablet, and SafeArea margins.
class AccessiblePageScaffold extends StatelessWidget {
  const AccessiblePageScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions,
  });

  final String title;
  final Widget body;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Semantics(header: true, child: Text(title)),
        actions: actions,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: AppConstants.maxContentWidth),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppConstants.spaceMd),
              child: body,
            ),
          ),
        ),
      ),
    );
  }
}
