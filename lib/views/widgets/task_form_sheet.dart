import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/task_viewmodel.dart';
import '../../utils/app_theme.dart';
import '../home/add_task_screen.dart';
import '../home/edit_task_screen.dart';
import '../widgets/task_card.dart';
import '../widgets/stats_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        final filters = ['all', 'active', 'completed'];
        context.read<TaskViewModel>().setFilter(filters[_tabController.index]);
      }
    });
    _initializeTasks();
  }

  Future<void> _initializeTasks() async {
    final authVM = context.read<AuthViewModel>();
    final taskVM = context.read<TaskViewModel>();
    final token = await authVM.getIdToken();
    if (authVM.currentUser != null && token != null) {
      await taskVM.initialize(authVM.currentUser!.uid, token);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _goToAddTask() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AddTaskScreen()),
    );
    if (result == true && mounted) {
      _initializeTasks();
    }
  }

  Future<void> _goToEditTask(String taskId) async {
    final taskVM = context.read<TaskViewModel>();
    final task = taskVM.allTasks.firstWhere((t) => t.id == taskId);

    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => EditTaskScreen(task: task)),
    );
    if ((result == true || result == 'deleted') && mounted) {
      _initializeTasks();
    }
  }

  Future<void> _handleSignOut() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
            ),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      context.read<TaskViewModel>().clearTasks();
      context.read<AuthViewModel>().signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authVM = context.watch<AuthViewModel>();
    final taskVM = context.watch<TaskViewModel>();

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Herody Todo'),
            Text(
              'Hi, ${authVM.currentUser?.displayName?.split(' ').first ?? 'User'}! ',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.normal,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: taskVM.isLoading ? null : _initializeTasks,
            tooltip: 'Refresh',
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: _handleSignOut,
              child: CircleAvatar(
                radius: 18,
                backgroundColor: Colors.white24,
                backgroundImage: authVM.currentUser?.photoURL != null
                    ? NetworkImage(authVM.currentUser!.photoURL!)
                    : null,
                child: authVM.currentUser?.photoURL == null
                    ? Text(
                        (authVM.currentUser?.displayName?.isNotEmpty == true
                                ? authVM.currentUser!.displayName![0]
                                : authVM.currentUser?.email[0] ?? 'U')
                            .toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      )
                    : null,
              ),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
          tabs: [
            Tab(text: 'All (${taskVM.totalTasks})'),
            Tab(text: 'Active (${taskVM.activeTasks})'),
            Tab(text: 'Done (${taskVM.completedTasks})'),
          ],
        ),
      ),
      body: Column(
        children: [
          StatsCard(
            total: taskVM.totalTasks,
            completed: taskVM.completedTasks,
            active: taskVM.activeTasks,
          ),

          if (taskVM.errorMessage != null)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.errorColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.errorColor.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: AppTheme.errorColor,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      taskVM.errorMessage!,
                      style: const TextStyle(
                        color: AppTheme.errorColor,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: taskVM.clearError,
                    icon: const Icon(
                      Icons.close,
                      size: 16,
                      color: AppTheme.errorColor,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),

          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildTaskList(taskVM, 'all'),
                _buildTaskList(taskVM, 'active'),
                _buildTaskList(taskVM, 'completed'),
              ],
            ),
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: _goToAddTask,
        icon: const Icon(Icons.add),
        label: const Text('Add Task'),
      ),
    );
  }

  Widget _buildTaskList(TaskViewModel taskVM, String filter) {
    if (taskVM.isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.primaryColor),
      );
    }

    final tasks = taskVM.tasks;

    if (tasks.isEmpty) {
      return _buildEmptyState(filter);
    }

    return RefreshIndicator(
      onRefresh: _initializeTasks,
      color: AppTheme.primaryColor,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        itemCount: tasks.length,
        itemBuilder: (context, index) {
          final task = tasks[index];
          return TaskCard(
            task: task,
            onToggle: () => taskVM.toggleTaskCompletion(task.id),
            onEdit: () => _goToEditTask(task.id),
            onDelete: () async {
              final authVM = context.read<AuthViewModel>();
              final token = await authVM.getIdToken();
              if (token != null) taskVM.refreshToken(token);

              final success = await taskVM.deleteTask(task.id);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      success ? 'Task deleted' : 'Failed to delete',
                    ),
                    backgroundColor: success
                        ? AppTheme.textPrimary
                        : AppTheme.errorColor,
                  ),
                );
              }
            },
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(String filter) {
    final messages = {
      'all': ('No tasks yet!', 'Tap the + button to add your first task'),
      'active': ('All done! 🎉', 'No active tasks. Great work!'),
      'completed': (
        'No completed tasks',
        'Complete some tasks to see them here',
      ),
    };

    final msg = messages[filter]!;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            filter == 'completed'
                ? Icons.check_circle_outline
                : Icons.task_alt_rounded,
            size: 80,
            color: AppTheme.textSecondary.withOpacity(0.3),
          ),
          const SizedBox(height: 16),
          Text(
            msg.$1,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            msg.$2,
            style: const TextStyle(fontSize: 14, color: AppTheme.textSecondary),
            textAlign: TextAlign.center,
          ),
          if (filter == 'all') ...[
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _goToAddTask,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add First Task'),
            ),
          ],
        ],
      ),
    );
  }
}
