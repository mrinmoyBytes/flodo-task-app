import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/task.dart';
import '../providers/task_provider.dart';
import '../theme/app_theme.dart';

class TaskFormScreen extends StatefulWidget {
  final Task? task; // null = create, non-null = edit

  const TaskFormScreen({super.key, this.task});

  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descController;

  DateTime _dueDate = DateTime.now().add(const Duration(days: 1));
  TaskStatus _status = TaskStatus.todo;
  String? _blockedById;
  bool _isSaving = false;
  bool _draftLoaded = false;

  bool get isEditing => widget.task != null;

  @override
  void initState() {
    super.initState();

    if (isEditing) {
      final t = widget.task!;
      _titleController = TextEditingController(text: t.title);
      _descController = TextEditingController(text: t.description);
      _dueDate = t.dueDate;
      _status = t.status;
      _blockedById = t.blockedById;
      _draftLoaded = true;
    } else {
      _titleController = TextEditingController();
      _descController = TextEditingController();
      _loadDraft();
    }

    // Save draft on every change (create mode only)
    if (!isEditing) {
      _titleController.addListener(_saveDraft);
      _descController.addListener(_saveDraft);
    }
  }

  Future<void> _loadDraft() async {
    final provider = context.read<TaskProvider>();
    await provider.loadDraft();
    if (mounted && provider.draftTitle.isNotEmpty) {
      _titleController.text = provider.draftTitle;
      _descController.text = provider.draftDescription;
    }
    setState(() => _draftLoaded = true);
  }

  void _saveDraft() {
    if (!isEditing) {
      context.read<TaskProvider>().saveDraft(
            title: _titleController.text,
            description: _descController.text,
          );
    }
  }

  @override
  void dispose() {
    _titleController.removeListener(_saveDraft);
    _descController.removeListener(_saveDraft);
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_isSaving) return;

    setState(() => _isSaving = true);

    try {
      final provider = context.read<TaskProvider>();

      if (isEditing) {
        final updated = widget.task!.copyWith(
          title: _titleController.text.trim(),
          description: _descController.text.trim(),
          dueDate: _dueDate,
          status: _status,
          blockedById: _blockedById,
        );
        await provider.updateTask(updated);
      } else {
        await provider.addTask(
          title: _titleController.text.trim(),
          description: _descController.text.trim(),
          dueDate: _dueDate,
          status: _status,
          blockedById: _blockedById,
        );
        await provider.clearDraft();
      }

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isEditing ? 'Task updated!' : 'Task created!'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppTheme.accent,
              onPrimary: AppTheme.background,
              surface: AppTheme.surfaceElevated,
              onSurface: AppTheme.textPrimary,
            ),
            dialogBackgroundColor: AppTheme.surface,
          ),
          child: child!,
        );
      },
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  @override
  Widget build(BuildContext context) {
    final allTasks = context.watch<TaskProvider>().tasks;
    // Exclude self from blocker list
    final blockerOptions = isEditing
        ? allTasks.where((t) => t.id != widget.task!.id).toList()
        : allTasks;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppTheme.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          isEditing ? 'Edit Task' : 'New Task',
          style: const TextStyle(
            fontFamily: 'Syne',
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
            fontSize: 18,
          ),
        ),
        actions: [
          if (_isSaving)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppTheme.accent,
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: TextButton(
                onPressed: _submit,
                style: TextButton.styleFrom(
                  backgroundColor: AppTheme.accent,
                  foregroundColor: AppTheme.background,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                ),
                child: Text(
                  isEditing ? 'Update' : 'Create',
                  style: const TextStyle(
                    fontFamily: 'Syne',
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: !_draftLoaded
          ? const Center(child: CircularProgressIndicator(color: AppTheme.accent))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildLabel('Title *'),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _titleController,
                      enabled: !_isSaving,
                      style: const TextStyle(color: AppTheme.textPrimary, fontFamily: 'DMSans'),
                      decoration: const InputDecoration(
                        hintText: 'What needs to be done?',
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Title is required' : null,
                    ),
                    const SizedBox(height: 20),
                    _buildLabel('Description'),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _descController,
                      enabled: !_isSaving,
                      minLines: 3,
                      maxLines: 6,
                      style: const TextStyle(color: AppTheme.textPrimary, fontFamily: 'DMSans'),
                      decoration: const InputDecoration(
                        hintText: 'Add more details...',
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel('Due Date *'),
                              const SizedBox(height: 8),
                              _buildDatePicker(),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel('Status *'),
                              const SizedBox(height: 8),
                              _buildStatusDropdown(),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _buildLabel('Blocked By'),
                    const SizedBox(height: 4),
                    Text(
                      'Select a task that must be completed first',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    _buildBlockedByDropdown(blockerOptions),
                    const SizedBox(height: 40),
                    if (_isSaving)
                      _buildSavingIndicator()
                    else
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _submit,
                          child: Text(isEditing ? 'Update Task' : 'Create Task'),
                        ),
                      ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontFamily: 'Syne',
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppTheme.textSecondary,
        letterSpacing: 0.3,
      ),
    );
  }

  Widget _buildDatePicker() {
    return GestureDetector(
      onTap: _isSaving ? null : _pickDate,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.border),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today_rounded,
                size: 16, color: AppTheme.accent),
            const SizedBox(width: 10),
            Text(
              DateFormat('MMM d, yyyy').format(_dueDate),
              style: const TextStyle(
                  color: AppTheme.textPrimary, fontFamily: 'DMSans', fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<TaskStatus>(
          value: _status,
          isExpanded: true,
          dropdownColor: AppTheme.surfaceElevated,
          icon: const Icon(Icons.expand_more_rounded,
              color: AppTheme.textSecondary, size: 18),
          style: const TextStyle(
              color: AppTheme.textPrimary, fontFamily: 'DMSans', fontSize: 14),
          onChanged: _isSaving
              ? null
              : (val) => setState(() => _status = val!),
          items: TaskStatus.values.map((s) {
            final color = AppTheme.statusColor(s);
            return DropdownMenuItem(
              value: s,
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 8),
                  Text(s.label),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildBlockedByDropdown(List<Task> options) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String?>(
          value: _blockedById,
          isExpanded: true,
          dropdownColor: AppTheme.surfaceElevated,
          icon: const Icon(Icons.expand_more_rounded,
              color: AppTheme.textSecondary, size: 18),
          style: const TextStyle(
              color: AppTheme.textPrimary, fontFamily: 'DMSans', fontSize: 14),
          onChanged: _isSaving
              ? null
              : (val) => setState(() => _blockedById = val),
          items: [
            const DropdownMenuItem<String?>(
              value: null,
              child: Text(
                'None',
                style: TextStyle(color: AppTheme.textMuted),
              ),
            ),
            ...options.map((t) => DropdownMenuItem<String?>(
                  value: t.id,
                  child: Row(
                    children: [
                      const Icon(Icons.lock_outline_rounded,
                          size: 14, color: AppTheme.textMuted),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          t.title,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }

  Widget _buildSavingIndicator() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.accentDim,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.accent.withOpacity(0.3)),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppTheme.accent,
            ),
          ),
          SizedBox(width: 12),
          Text(
            'Saving your task...',
            style: TextStyle(
              fontFamily: 'Syne',
              fontWeight: FontWeight.w600,
              color: AppTheme.accent,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
