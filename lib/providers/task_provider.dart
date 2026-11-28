import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/task_model.dart';
import '../services/task_service.dart';
import 'auth_provider.dart';

enum PriorityFilter { all, low, medium, high }

enum StatusFilter { all, incomplete, completed }

final taskServiceProvider = Provider<TaskService>((ref) {
  return TaskService();
});

final priorityFilterProvider = StateProvider<PriorityFilter>((ref) {
  return PriorityFilter.all;
});

final statusFilterProvider = StateProvider<StatusFilter>((ref) {
  return StatusFilter.all;
});

class TaskController extends StateNotifier<AsyncValue<List<TaskModel>>> {
  final TaskService _taskService;
  final String? _userId;

  TaskController(this._taskService, this._userId) : super(const AsyncLoading()) {
    if (_userId != null) {
      loadTasks();
    } else {
      state = const AsyncData([]);
    }
  }

  Future<void> loadTasks() async {
    final uid = _userId;
    if (uid == null) {
      state = const AsyncData([]);
      return;
    }

    state = const AsyncLoading();
    try {
      final tasks = await _taskService.fetchTasks(uid);
      state = AsyncData(_sortByDueDate(tasks));
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<bool> addTask({
    required String id,
    required String title,
    required String description,
    required DateTime dueDate,
    required TaskPriority priority,
  }) async {
    final uid = _userId;
    if (uid == null) return false;

    final newTask = TaskModel(
      id: id,
      title: title.trim(),
      description: description.trim(),
      dueDate: dueDate,
      priority: priority,
      isCompleted: false,
    );

    try {
      await _taskService.addTask(uid, newTask);
      final current = [...(state.value ?? const <TaskModel>[])];
      current.removeWhere((t) => t.id == newTask.id);
      current.add(newTask);
      state = AsyncData(_sortByDueDate(current));
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> updateTask(TaskModel updatedTask) async {
    final uid = _userId;
    if (uid == null) return false;

    try {
      await _taskService.updateTask(uid, updatedTask);
      final current = [...(state.value ?? const <TaskModel>[])];
      final index = current.indexWhere((t) => t.id == updatedTask.id);
      if (index != -1) {
        current[index] = updatedTask;
      } else {
        current.add(updatedTask);
      }
      state = AsyncData(_sortByDueDate(current));
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> toggleTaskCompletion(TaskModel task) async {
    await updateTask(task.copyWith(isCompleted: !task.isCompleted));
  }

  Future<bool> deleteTask(String taskId) async {
    final uid = _userId;
    if (uid == null) return false;

    try {
      await _taskService.deleteTask(uid, taskId);
      final current = (state.value ?? const <TaskModel>[])
          .where((t) => t.id != taskId)
          .toList();
      state = AsyncData(_sortByDueDate(current));
      return true;
    } catch (_) {
      return false;
    }
  }

  List<TaskModel> _sortByDueDate(List<TaskModel> list) {
    final sorted = [...list];
    sorted.sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return sorted;
  }
}

final taskControllerProvider =
StateNotifierProvider<TaskController, AsyncValue<List<TaskModel>>>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  return TaskController(ref.watch(taskServiceProvider), user?.uid);
});

final filteredTasksProvider = Provider<AsyncValue<List<TaskModel>>>((ref) {
  final tasksAsync = ref.watch(taskControllerProvider);
  final priorityFilter = ref.watch(priorityFilterProvider);
  final statusFilter = ref.watch(statusFilterProvider);

  return tasksAsync.whenData((tasks) {
    final filtered = tasks.where((task) {
      final matchesPriority = switch (priorityFilter) {
        PriorityFilter.all => true,
        PriorityFilter.low => task.priority == TaskPriority.low,
        PriorityFilter.medium => task.priority == TaskPriority.medium,
        PriorityFilter.high => task.priority == TaskPriority.high,
      };

      final matchesStatus = switch (statusFilter) {
        StatusFilter.all => true,
        StatusFilter.incomplete => !task.isCompleted,
        StatusFilter.completed => task.isCompleted,
      };

      return matchesPriority && matchesStatus;
    }).toList();

    filtered.sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return filtered;
  });
});