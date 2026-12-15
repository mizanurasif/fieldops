import 'package:fieldops/core/widgets/app_bar/manager_app_bar.dart';
import 'package:fieldops/features/deshboard/components/manager_deshboard.dart';
import 'package:fieldops/features/deshboard/components/manager_line_graph.dart';
import 'package:fieldops/features/deshboard/components/manager_pie_chart.dart';
import 'package:fieldops/core/widgets/deadline_task_card.dart';
import 'package:fieldops/features/tasks/domain/priority.dart';
import 'package:material_ui/material_ui.dart';

class ManageDeshboardScreen extends StatefulWidget {
  const new({super.key});

  @override
  State<ManageDeshboardScreen> createState() => _ManageDeshboardScreenState();
}

class _ManageDeshboardScreenState extends State<ManageDeshboardScreen> {
  final List<String> items = [
    'Card 1',
    'Card 2',
    'Card 3',
    'Card 4',
    'Card 5',
    'Card 6',
    'Card 7',
  ];
  static const _collapsedCount = 2;
  bool _showAllDeadlines = false;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final visibleItems = _showAllDeadlines
        ? items
        : items.take(_collapsedCount).toList();
    // No bottomNavigationBar here: ManagerShell draws it around this screen.
    return Scaffold(
      appBar: ManagerAppBar(),
      backgroundColor: colorScheme.surface,
      // ListView, not Column: the cards and two charts are taller than a phone
      // screen, and a Column can't scroll (it would overflow instead).
      body: ListView(
        children: [
          const ManagerDeshboard(),
          const ManagerPieChart(),
          const ManagerLineGraph(),
          _SectionHeader(
            title: 'Needs Attention',
            expanded: _showAllDeadlines,
            onToggle: () =>
                setState(() => _showAllDeadlines = !_showAllDeadlines),
          ),
          // Spread the cards straight into this ListView. A second ListView
          // in here would get unbounded height and break the whole screen.
          ...visibleItems.map(
            (item) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: DeadlineTaskCard(
                title: item,
                employeeName: 'Md Mizanur Rahman',
                due: 'Today 9:00 AM',
                priority: Priority.urgent,
                isOverdue: true,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.expanded,
    required this.onToggle,
  });

  final String title;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        TextButton(
          onPressed: onToggle,
          child: Text(expanded ? 'See less' : 'See more'),
        ),
      ],
    );
  }
}