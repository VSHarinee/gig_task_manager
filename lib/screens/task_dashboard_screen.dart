import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../models/task_model.dart';
import '../providers/auth_provider.dart';
import '../providers/task_provider.dart';
import '../widgets/task_card.dart';
import '../widgets/task_form_sheet.dart';

class TaskDashboardScreen extends ConsumerStatefulWidget {
  const TaskDashboardScreen({super.key});

  @override
  ConsumerState<TaskDashboardScreen> createState() => _TaskDashboardScreenState();
}

class _TaskDashboardScreenState extends ConsumerState<TaskDashboardScreen> {
  static const _tourSeenKey = 'has_seen_dashboard_tour_v1';

  bool _showTour = false;
  int _tourStep = 0;

  static const _tourSteps = [
    (
    icon: Icons.filter_list_rounded,
    title: '1. Filter by Status & Priority',
    body: 'Use the top chips to narrow down Incomplete or Completed tasks, or filter by Low, Medium, and High priority.',
    ),
    (
    icon: Icons.swipe_rounded,
    title: '2. Swipe or Tap to Manage',
    body: 'Swipe right to Edit a task, swipe left to Delete, or tap the checkbox to mark shifts complete.',
    ),
    (
    icon: Icons.add_task_rounded,
    title: '3. Add Tasks & Work Offline',
    body: 'Tap "+ Add Task" to schedule deadlines. Changes save locally and sync automatically when online.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadTourState();
  }

  Future<void> _loadTourState() async {
    final prefs = await SharedPreferences.getInstance();
    final seen = prefs.getBool(_tourSeenKey) ?? false;
    if (!seen && mounted) {
      setState(() => _showTour = true);
    }
  }

  Future<void> _dismissTour() async {
    setState(() => _showTour = false);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_tourSeenKey, true);
  }

  void _advanceTour() {
    if (_tourStep < _tourSteps.length - 1) {
      setState(() => _tourStep++);
    } else {
      _dismissTour();
    }
  }

  Future<void> _openAddTask(BuildContext context, WidgetRef ref) async {
    final result = await showModalBottomSheet<TaskFormResult>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const TaskFormSheet(),
    );
    if (result == null) return;

    final ok = await ref.read(taskControllerProvider.notifier).addTask(
      id: const Uuid().v4(),
      title: result.title,
      description: result.description,
      dueDate: result.dueDate,
      priority: result.priority,
    );

    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save task. Please try again.')),
      );
    }
  }

  Future<void> _openEditTask(
      BuildContext context,
      WidgetRef ref,
      TaskModel task,
      ) async {
    final result = await showModalBottomSheet<TaskFormResult>(
      context: context,
      isScrollControlled: true,
      builder: (_) => TaskFormSheet(existingTask: task),
    );
    if (result == null) return;

    final updated = task.copyWith(
      title: result.title,
      description: result.description,
      dueDate: result.dueDate,
      priority: result.priority,
    );

    final ok =
    await ref.read(taskControllerProvider.notifier).updateTask(updated);

    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update task.')),
      );
    }
  }

  Future<void> _confirmDelete(
      BuildContext context,
      WidgetRef ref,
      TaskModel task,
      ) async {
    final colorScheme = Theme.of(context).colorScheme;
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Task?'),
        content: Text('Remove "${task.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colorScheme.error,
              foregroundColor: colorScheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (shouldDelete != true) return;
    final ok =
    await ref.read(taskControllerProvider.notifier).deleteTask(task.id);

    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not delete task.')),
      );
    }
  }

  Map<String, List<TaskModel>> _groupTasksBySchedule(List<TaskModel> tasks) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final tomorrowStart = todayStart.add(const Duration(days: 1));
    final weekEnd = todayStart.add(const Duration(days: 7));

    final groups = <String, List<TaskModel>>{
      'Overdue': [],
      'Today': [],
      'Tomorrow': [],
      'This Week': [],
      'Later': [],
    };

    for (final task in tasks) {
      final due = task.dueDate;
      if (!task.isCompleted && due.isBefore(now)) {
        groups['Overdue']!.add(task);
      } else if (!due.isBefore(todayStart) && due.isBefore(tomorrowStart)) {
        groups['Today']!.add(task);
      } else if (!due.isBefore(tomorrowStart) &&
          due.isBefore(tomorrowStart.add(const Duration(days: 1)))) {
        groups['Tomorrow']!.add(task);
      } else if (!due.isBefore(tomorrowStart.add(const Duration(days: 1))) &&
          due.isBefore(weekEnd)) {
        groups['This Week']!.add(task);
      } else {
        groups['Later']!.add(task);
      }
    }

    groups.removeWhere((_, items) => items.isEmpty);
    return groups;
  }

  Widget _buildTourCard(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final step = _tourSteps[_tourStep];
    final isLast = _tourStep == _tourSteps.length - 1;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.surface.withOpacity(0.96),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: colorScheme.primary.withOpacity(0.28),
        ),
        boxShadow: [
          BoxShadow(
            color: colorScheme.onSurface.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: colorScheme.primary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  step.icon,
                  size: 20,
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  step.title,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                '${_tourStep + 1}/${_tourSteps.length}',
                style: textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            step.body,
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: _dismissTour,
                child: const Text('Skip'),
              ),
              const SizedBox(width: 6),
              FilledButton(
                onPressed: _advanceTour,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(isLast ? 'Got it' : 'Next'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).valueOrNull;
    final filteredAsync = ref.watch(filteredTasksProvider);
    final priorityFilter = ref.watch(priorityFilterProvider);
    final statusFilter = ref.watch(statusFilterProvider);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAddTask(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Add Task'),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/app_background.png',
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (_, __, ___) => ColoredBox(color: colorScheme.surface),
          ),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  children: [
                    // Header Row over background
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 12, 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Gig Tasks',
                                  style: textTheme.headlineSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                if (user?.email != null)
                                  Text(
                                    user!.email!,
                                    style: textTheme.labelMedium?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: Icon(
                              Icons.logout,
                              color: colorScheme.primary,
                            ),
                            tooltip: 'Sign out',
                            onPressed: () => ref
                                .read(authControllerProvider.notifier)
                                .signOut(),
                          ),
                        ],
                      ),
                    ),
                    // Status Filter Bar
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                      child: Row(
                        children: StatusFilter.values.map((status) {
                          final label = switch (status) {
                            StatusFilter.all => 'All Status',
                            StatusFilter.incomplete => 'Incomplete',
                            StatusFilter.completed => 'Completed',
                          };
                          final selected = statusFilter == status;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(label),
                              selected: selected,
                              selectedColor: colorScheme.primary,
                              backgroundColor:
                              colorScheme.surface.withOpacity(0.9),
                              labelStyle: TextStyle(
                                color: selected
                                    ? colorScheme.onPrimary
                                    : colorScheme.onSurface,
                                fontWeight: FontWeight.w600,
                              ),
                              onSelected: (_) {
                                ref
                                    .read(statusFilterProvider.notifier)
                                    .state = status;
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    // Priority Filter Bar
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                      child: Row(
                        children: PriorityFilter.values.map((priority) {
                          final label = switch (priority) {
                            PriorityFilter.all => 'All Priorities',
                            PriorityFilter.low => 'Low',
                            PriorityFilter.medium => 'Medium',
                            PriorityFilter.high => 'High',
                          };
                          final selected = priorityFilter == priority;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: FilterChip(
                              label: Text(label),
                              selected: selected,
                              selectedColor: colorScheme.secondary,
                              checkmarkColor: colorScheme.onSecondary,
                              backgroundColor:
                              colorScheme.surface.withOpacity(0.9),
                              labelStyle: TextStyle(
                                color: selected
                                    ? colorScheme.onSecondary
                                    : colorScheme.onSurface,
                                fontWeight: FontWeight.w600,
                              ),
                              onSelected: (_) {
                                ref
                                    .read(priorityFilterProvider.notifier)
                                    .state = priority;
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    if (_showTour) _buildTourCard(context),
                    // Task List
                    Expanded(
                      child: filteredAsync.when(
                        loading: () => const Center(
                          child: CircularProgressIndicator(),
                        ),
                        error: (err, _) => Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Unable to load tasks: $err',
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 12),
                                FilledButton(
                                  onPressed: () => ref
                                      .read(taskControllerProvider.notifier)
                                      .loadTasks(),
                                  child: const Text('Retry'),
                                ),
                              ],
                            ),
                          ),
                        ),
                        data: (tasks) {
                          if (tasks.isEmpty) {
                            final hasActiveFilter =
                                statusFilter != StatusFilter.all ||
                                    priorityFilter != PriorityFilter.all;
                            return RefreshIndicator(
                              onRefresh: () => ref
                                  .read(taskControllerProvider.notifier)
                                  .loadTasks(),
                              child: ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  24,
                                  16,
                                  92,
                                ),
                                children: [
                                  if (!hasActiveFilter)
                                    Container(
                                      padding: const EdgeInsets.all(20),
                                      decoration: BoxDecoration(
                                        color:
                                        colorScheme.surface.withOpacity(0.95),
                                        borderRadius: BorderRadius.circular(18),
                                        border: Border.all(
                                          color: colorScheme.primary
                                              .withOpacity(0.16),
                                        ),
                                      ),
                                      child: Column(
                                        children: [
                                          Icon(
                                            Icons.waving_hand_outlined,
                                            size: 32,
                                            color: colorScheme.primary,
                                          ),
                                          const SizedBox(height: 10),
                                          Text(
                                            'Welcome to Gig Tasks',
                                            style: textTheme.titleMedium
                                                ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            'Track shifts, pickups, and deadlines in one place. Tap below to add your first task.',
                                            textAlign: TextAlign.center,
                                            style: textTheme.bodyMedium
                                                ?.copyWith(
                                              color:
                                              colorScheme.onSurfaceVariant,
                                            ),
                                          ),
                                          const SizedBox(height: 14),
                                          FilledButton.icon(
                                            onPressed: () =>
                                                _openAddTask(context, ref),
                                            icon: const Icon(Icons.add),
                                            label:
                                            const Text('Create First Task'),
                                          ),
                                        ],
                                      ),
                                    )
                                  else
                                    Padding(
                                      padding: const EdgeInsets.only(top: 96),
                                      child: Center(
                                        child: Text(
                                          'No tasks match the current filters.\nTry clearing a filter or tap "Add Task".',
                                          textAlign: TextAlign.center,
                                          style: textTheme.bodyMedium?.copyWith(
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            );
                          }

                          final grouped = _groupTasksBySchedule(tasks);
                          final sectionEntries = grouped.entries.toList();

                          return RefreshIndicator(
                            onRefresh: () => ref
                                .read(taskControllerProvider.notifier)
                                .loadTasks(),
                            child: ListView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
                              itemCount: sectionEntries.length,
                              itemBuilder: (context, sectionIndex) {
                                final section = sectionEntries[sectionIndex];
                                return Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.stretch,
                                  children: [
                                    Padding(
                                      padding: EdgeInsets.fromLTRB(
                                        4,
                                        sectionIndex == 0 ? 4 : 14,
                                        4,
                                        8,
                                      ),
                                      child: Text(
                                        section.key,
                                        style: textTheme.titleSmall?.copyWith(
                                          fontWeight: FontWeight.w800,
                                          color: section.key == 'Overdue'
                                              ? colorScheme.error
                                              : colorScheme.primary,
                                        ),
                                      ),
                                    ),
                                    ...section.value.map(
                                          (task) => Padding(
                                        padding:
                                        const EdgeInsets.only(bottom: 10),
                                        child: Dismissible(
                                          key: ValueKey(task.id),
                                          direction:
                                          DismissDirection.horizontal,
                                          confirmDismiss: (direction) async {
                                            if (direction ==
                                                DismissDirection.startToEnd) {
                                              await _openEditTask(
                                                context,
                                                ref,
                                                task,
                                              );
                                              return false;
                                            }
                                            await _confirmDelete(
                                              context,
                                              ref,
                                              task,
                                            );
                                            return false;
                                          },
                                          background: Container(
                                            alignment: Alignment.centerLeft,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 20,
                                            ),
                                            decoration: BoxDecoration(
                                              color: colorScheme.primary,
                                              borderRadius:
                                              BorderRadius.circular(18),
                                            ),
                                            child: Row(
                                              children: [
                                                Icon(
                                                  Icons.edit_outlined,
                                                  color: colorScheme.onPrimary,
                                                ),
                                                const SizedBox(width: 8),
                                                Text(
                                                  'Edit',
                                                  style: textTheme.labelLarge
                                                      ?.copyWith(
                                                    color: colorScheme.onPrimary,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          secondaryBackground: Container(
                                            alignment: Alignment.centerRight,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 20,
                                            ),
                                            decoration: BoxDecoration(
                                              color: colorScheme.error,
                                              borderRadius:
                                              BorderRadius.circular(18),
                                            ),
                                            child: Row(
                                              mainAxisAlignment:
                                              MainAxisAlignment.end,
                                              children: [
                                                Text(
                                                  'Delete',
                                                  style: textTheme.labelLarge
                                                      ?.copyWith(
                                                    color: colorScheme.onError,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Icon(
                                                  Icons.delete_outline_rounded,
                                                  color: colorScheme.onError,
                                                ),
                                              ],
                                            ),
                                          ),
                                          child: TaskCard(
                                            task: task,
                                            onToggleComplete: () => ref
                                                .read(taskControllerProvider
                                                .notifier)
                                                .toggleTaskCompletion(task),
                                            onEdit: () => _openEditTask(
                                              context,
                                              ref,
                                              task,
                                            ),
                                            onDelete: () => _confirmDelete(
                                              context,
                                              ref,
                                              task,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}