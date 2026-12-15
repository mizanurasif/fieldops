import 'package:fieldops/core/widgets/app_bar/employee_app_bar.dart';
import 'package:fieldops/core/widgets/task_card.dart';
import 'package:fieldops/features/tasks/domain/priority.dart';
import 'package:fieldops/features/tasks/domain/task_status.dart';
import 'package:material_ui/material_ui.dart';

class TaskListScreen extends StatefulWidget {
  const new({super.key});

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  bool showAll = false;

  String _selectedFilter = 'All';
  final List<String> _filters = ['All', 'Pending', 'Completed'];

  static const _todayTasks = [
    (
      title: 'Fix water pump, Block C',
      location: 'Mirpur 10',
      due: 'Today 9:00 AM',
      priority: Priority.urgent,
      status: TaskStatus.inProgress,
      isOverdue: true,
    ),
    (
      title: 'Fix water pump, Block C',
      location: 'Mirpur 10',
      due: 'Today 9:00 AM',
      priority: Priority.urgent,
      status: TaskStatus.inProgress,
      isOverdue: true,
    ),
    (
      title: 'Fix water pump, Block C',
      location: 'Mirpur 10',
      due: 'Today 9:00 AM',
      priority: Priority.urgent,
      status: TaskStatus.inProgress,
      isOverdue: true,
    ),
    (
      title: 'Replace street light, Road 12',
      location: 'Dhanmondi',
      due: 'Today 1:00 PM',
      priority: Priority.high,
      status: TaskStatus.pending,
      isOverdue: false,
    ),
    (
      title: 'Inspect generator room',
      location: 'Gulshan 2',
      due: 'Today 4:30 PM',
      priority: Priority.medium,
      status: TaskStatus.pending,
      isOverdue: false,
    ),
    (
      title: 'Replace street light, Road 12',
      location: 'Dhanmondi',
      due: 'Today 1:00 PM',
      priority: Priority.high,
      status: TaskStatus.pending,
      isOverdue: false,
    ),
    (
      title: 'Inspect generator room',
      location: 'Gulshan 2',
      due: 'Today 4:30 PM',
      priority: Priority.medium,
      status: TaskStatus.pending,
      isOverdue: false,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Scaffold(
      backgroundColor: colors.surface,
      appBar: EmployeeAppBar(title: 'My Task'),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search tasks...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: _filters.map((filter) {
                return Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: TextButton(
                    style: TextButton.styleFrom(
                      side: const BorderSide(
                        color: Colors.blue, // Border color
                        width: 1.0, // Border thickness
                      ),

                      backgroundColor: filter == _selectedFilter
                          ? colors.primary
                          : colors.surface,
                    ),
                    onPressed: () {
                      setState(() {
                        _selectedFilter = filter;
                      });
                    },
                    child: Text(
                      filter,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: colors.onSurface,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              children: [
                for (final task in _todayTasks)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: TaskCard(
                      title: task.title,
                      location: task.location,
                      due: task.due,
                      priority: task.priority,
                      status: task.status,
                      isOverdue: task.isOverdue,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
