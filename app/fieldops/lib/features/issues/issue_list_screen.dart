import 'package:fieldops/core/network/app_exception.dart';
import 'package:fieldops/core/router/route_names.dart';
import 'package:fieldops/core/widgets/app_bar/employee_app_bar.dart';
import 'package:fieldops/core/widgets/issue_card.dart';
import 'package:fieldops/features/auth/auth_controller.dart';
import 'package:fieldops/features/issues/domain/issue.dart';
import 'package:fieldops/features/issues/domain/issue_scope.dart';
import 'package:fieldops/features/issues/presentation/issues_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// The Issues tab for both roles, with three options: All, Reported by me and
/// Assigned to me. For employees, "All" is the other two together; managers
/// see everyone's issues. Only employees get the "Report issue" button.
class IssueListScreen extends ConsumerStatefulWidget {
  const IssueListScreen({super.key});

  @override
  ConsumerState<IssueListScreen> createState() => _IssueListScreenState();
}

class _IssueListScreenState extends ConsumerState<IssueListScreen> {
  IssueScope _scope = IssueScope.all;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).value;
    final isManager = user?.isManager ?? false;
    final issues = ref.watch(issuesProvider(_scope));

    return Scaffold(
      appBar: EmployeeAppBar(title: isManager ? 'Issues' : 'My issues'),
      floatingActionButton: isManager
          ? null
          : FloatingActionButton.extended(
              onPressed: () => context.goNamed(RouteNames.reportIssue),
              icon: const Icon(Icons.add),
              label: const Text('Report issue'),
            ),
      body: Column(
        children: [
          // Scrolls sideways, so the chips never overflow a narrow phone.
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                for (final scope in IssueScope.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(scope.label),
                      selected: scope == _scope,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _scope = scope),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: issues.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      error is AppException
                          ? error.message
                          : 'Something went wrong. Please try again.',
                      textAlign: TextAlign.center,
                    ),
                    TextButton(
                      onPressed: () => ref.invalidate(issuesProvider(_scope)),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
              data: (issues) => RefreshIndicator(
                onRefresh: () => ref.refresh(issuesProvider(_scope).future),
                child: _buildList(issues, myId: user?.id),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildList(List<Issue> issues, {required String? myId}) {
    return ListView(
      // Lets you pull to refresh even when the list is too short to scroll.
      physics: const AlwaysScrollableScrollPhysics(),
      // Room at the bottom, so the button never covers the last card.
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
      children: [
        if (issues.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 80),
            child: Center(child: Text('No issues found')),
          ),
        for (final issue in issues)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: IssueCard(
              issue: issue,
              showReporter: issue.reportedById != myId,
              // Relative to this tab: /employee/issues/:id or
              // /manager/issues/:id.
              onTap: () => context.push(
                '${GoRouterState.of(context).matchedLocation}/${issue.id}',
              ),
            ),
          ),
      ],
    );
  }
}
