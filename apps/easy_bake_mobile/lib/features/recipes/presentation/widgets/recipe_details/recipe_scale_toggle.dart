import 'package:material_ui/material_ui.dart';

class RecipeScaleToggle extends StatelessWidget {
  const RecipeScaleToggle({
    super.key,
    required this.currentScale,
    required this.onScaleChanged,
  });

  final double currentScale;
  final ValueChanged<double> onScaleChanged;

  bool get _isPresetScale =>
      currentScale == 1 || currentScale == 2 || currentScale == 3;

  AlignmentGeometry? _getSelectionAlignment() {
    if (currentScale == 1) return AlignmentDirectional.centerStart;
    if (currentScale == 2) return AlignmentDirectional.center;
    if (currentScale == 3) return AlignmentDirectional.centerEnd;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 114,
      height: 34,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xFFEEF4FA),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: Stack(
            children: [
              if (_isPresetScale)
                AnimatedAlign(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  alignment: _getSelectionAlignment()!,
                  child: FractionallySizedBox(
                    widthFactor: 1 / 3,
                    heightFactor: 1.0,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0xFF2E4E69),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              Row(
                children: [
                  _buildScaleButton('1x', 1),
                  _buildScaleButton('2x', 2),
                  _buildScaleButton('3x', 3),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScaleButton(String label, double value) {
    final bool isSelected = currentScale == value;

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onScaleChanged(value),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: isSelected ? Colors.white : const Color(0xFF4E677D),
            ),
          ),
        ),
      ),
    );
  }
}
