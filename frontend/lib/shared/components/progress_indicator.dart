import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';

/// Accessible progress indicator with optional numeric/semantic percentage.
class DrishtiProgressIndicator extends StatelessWidget {
  const DrishtiProgressIndicator({
    super.key,
    required this.label,
    required this.value,
    this.showPercentage = true,
  });

  final String label;
  final double value; // 0.0 to 1.0
  final bool showPercentage;

  @override
  Widget build(BuildContext context) {
    final clamped = value.clamp(0.0, 1.0);
    final percent = (clamped * 100).round();
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      label: showPercentage ? '$label: $percent percent complete' : label,
      value: showPercentage ? '$percent%' : null,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(child: Text(label, style: textTheme.titleMedium)),
              if (showPercentage) Text('$percent%', style: textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: AppConstants.spaceXs),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppConstants.radiusSm),
            child: LinearProgressIndicator(
              value: clamped,
              minHeight: 12,
            ),
          ),
        ],
      ),
    );
  }
}
