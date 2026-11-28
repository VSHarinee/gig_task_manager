import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/task_model.dart';

class TaskService {
  final FirebaseFirestore _firestore;

  TaskService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference _tasksCollection(String userId) {
    return _firestore.collection('users').doc(userId).collection('tasks');
  }

  String _cacheKey(String userId) => 'cached_tasks_$userId';

  Future<List<TaskModel>> getCachedTasks(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cacheKey(userId));
    if (raw == null || raw.isEmpty) return [];

    final decoded = jsonDecode(raw);
    if (decoded is! List) return [];

    return decoded
        .where((item) => item is Map)
        .map((item) => TaskModel.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<void> _saveCache(String userId, List<TaskModel> tasks) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(tasks.map((t) => t.toJson()).toList());
    await prefs.setString(_cacheKey(userId), encoded);
  }

  Future<List<TaskModel>> fetchTasks(String userId) async {
    try {
      final snapshot = await _tasksCollection(userId).get();
      final tasks = snapshot.docs.map((doc) {
        final rawData = doc.data();
        final data = rawData is Map
            ? Map<String, dynamic>.from(rawData)
            : <String, dynamic>{};
        return TaskModel.fromFirestore(doc.id, data);
      }).toList();
      await _saveCache(userId, tasks);
      return tasks;
    } catch (_) {
      final cached = await getCachedTasks(userId);
      if (cached.isNotEmpty) return cached;
      rethrow;
    }
  }

  Future<void> addTask(String userId, TaskModel task) async {
    await _tasksCollection(userId).doc(task.id).set(task.toFirestore());
    final current = await getCachedTasks(userId);
    current.removeWhere((item) => item.id == task.id);
    current.add(task);
    await _saveCache(userId, current);
  }

  Future<void> updateTask(String userId, TaskModel task) async {
    await _tasksCollection(userId).doc(task.id).update(task.toFirestore());
    final current = await getCachedTasks(userId);
    final index = current.indexWhere((item) => item.id == task.id);
    if (index != -1) {
      current[index] = task;
    } else {
      current.add(task);
    }
    await _saveCache(userId, current);
  }

  Future<void> deleteTask(String userId, String taskId) async {
    await _tasksCollection(userId).doc(taskId).delete();
    final current = await getCachedTasks(userId);
    current.removeWhere((item) => item.id == taskId);
    await _saveCache(userId, current);
  }
}