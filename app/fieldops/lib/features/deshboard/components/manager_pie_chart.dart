import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

class ManagerPieChart extends StatefulWidget {
  const ManagerPieChart({super.key});

  @override
  State<ManagerPieChart> createState() => _ManagerPieChartState();
}

class _ManagerPieChartState extends State<ManagerPieChart> {
  int touchedIndex = -1;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    return Container(
      padding: EdgeInsets.symmetric(vertical: 0, horizontal: 16),
      margin: EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),

      // A fixed height gives the Row a bounded box. Inside the screen's Column
      // the height is otherwise unlimited, and the pie can't size itself.
      // The pie sizes itself from the width it gets (see LayoutBuilder below).
      child: SizedBox(
        height: 220,
        child: Row(
          children: <Widget>[
            // flex 1 of 3: the pie gets one third of the row's width.
            Expanded(
              child: LayoutBuilder(
                // fl_chart radii are fixed pixels, so compute them from the
                // space this Expanded actually gives the pie.
                builder: (context, constraints) {
                  final diameter = constraints.biggest.shortestSide;
                  final hole = diameter * 0.2;
                  // A touched slice fills the box exactly; normal ones are
                  // slightly thinner.
                  final touchedRadius = diameter / 2 - hole;
                  final radius = touchedRadius * 0.85;
                  return PieChart(
                    PieChartData(
                      pieTouchData: PieTouchData(
                        touchCallback: (FlTouchEvent event, pieTouchResponse) {
                          setState(() {
                            if (!event.isInterestedForInteractions ||
                                pieTouchResponse == null ||
                                pieTouchResponse.touchedSection == null) {
                              touchedIndex = -1;
                              return;
                            }
                            touchedIndex = pieTouchResponse
                                .touchedSection!
                                .touchedSectionIndex;
                          });
                        },
                      ),
                      borderData: FlBorderData(show: false),
                      sectionsSpace: 0,
                      centerSpaceRadius: hole,
                      sections: showingSections(radius, touchedRadius),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: 16),
            // flex 2 of 3: title + legend get the other two thirds. The fixed
            // width plus stretch makes every Indicator row the same width, so
            // its spaceBetween pushes each count to the right edge.
            Expanded(
              flex: 2,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    "Tasks By status",
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Indicator(
                    color: Colors.red,
                    text: 'Pending',
                    tasks: 25,
                  ),
                  const SizedBox(height: 4),
                  const Indicator(
                    color: Colors.blue,
                    text: 'In Progress',
                    tasks: 34,
                  ),
                  const SizedBox(height: 4),
                  const Indicator(
                    color: Colors.green,
                    text: 'Completed',
                    tasks: 25,
                  ),
                  const SizedBox(height: 4),
                  const Indicator(
                    color: Colors.lightBlue,
                    text: 'Cancelled',
                    tasks: 25,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // One entry per slice, in the same order and colours as the legend.
  static const _slices = [
    (color: Colors.red, value: 40.0),
    (color: Colors.blue, value: 30.0),
    (color: Colors.green, value: 15.0),
    (color: Colors.lightBlue, value: 15.0),
  ];

  List<PieChartSectionData> showingSections(
    double radius,
    double touchedRadius,
  ) {
    const shadows = [Shadow(color: Colors.black, blurRadius: 2)];
    return List.generate(_slices.length, (i) {
      final isTouched = i == touchedIndex;
      final slice = _slices[i];
      return PieChartSectionData(
        color: slice.color,
        value: slice.value,
        title: '${slice.value.toInt()}%',
        radius: isTouched ? touchedRadius : radius,
        titleStyle: TextStyle(
          // Small text: the ring is only ~35-45 px thick.
          fontSize: isTouched ? 13 : 11,
          fontWeight: FontWeight.bold,
          color: Colors.white, // white text shows on every slice colour
          shadows: shadows,
        ),
      );
    });
  }
}

class Indicator extends StatelessWidget {
  const Indicator({
    super.key,
    required this.color,
    required this.text,
    required this.tasks,
    this.size = 16,
    this.textColor,
  });
  final Color color;
  final String text;
  final int tasks;
  final double size;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.rectangle,
                color: color,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              text,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
            const SizedBox(width: 4),
          ],
        ),
        Text(
          tasks.toString(),
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
      ],
    );
  }
}
