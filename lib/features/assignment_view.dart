import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/app_services.dart';
import 'auth_views.dart';

const _assignmentTabs = ['Draft', 'Ongoing', 'Completed'];

class AssignmentScreen extends ConsumerStatefulWidget {
  const AssignmentScreen({super.key});

  @override
  ConsumerState<AssignmentScreen> createState() => _AssignmentScreenState();
}

class _AssignmentScreenState extends ConsumerState<AssignmentScreen> {
  String _tab = 'Draft';
  late Future<List<Map<String, dynamic>>> _items;

  @override
  void initState() {
    super.initState();
    _items = _load();
  }

  Future<List<Map<String, dynamic>>> _load() async {
    if (AppConfig.useSampleData) {
      return [
        {
          'id': 11,
          'title': 'Term 2 mathematics project',
          'description':
              'Create a project showing three real-world uses of ratios.',
          'standard': 'Grade 8A',
          'subject': 'Mathematics',
          'marks': 30,
          'status': 'Draft',
          'assigned_date': '2026-12-23',
          'submission_date': '2026-12-30',
        },
        {
          'id': 12,
          'title': 'Plant cell diagram',
          'description': 'Draw and label the parts of a plant cell.',
          'standard': 'Grade 7B',
          'subject': 'Science',
          'marks': 20,
          'status': 'Ongoing',
          'assigned_date': '2026-12-20',
          'submission_date': '2026-12-27',
        },
        {
          'id': 13,
          'title': 'Poetry response',
          'description':
              'Write a short response to the poem discussed in class.',
          'standard': 'Grade 8B',
          'subject': 'English',
          'marks': 15,
          'status': 'Completed',
          'assigned_date': '2026-12-15',
          'submission_date': '2026-12-21',
        },
      ];
    }
    final path = _tab == 'Completed'
        ? 'teacher/assignments/completed'
        : 'teacher/assignments';
    final response = await ref.read(apiClientProvider).get(path);
    return _records(response);
  }

  List<Map<String, dynamic>> _visible(List<Map<String, dynamic>> items) {
    if (AppConfig.useSampleData)
      return items
          .where(
            (item) =>
                _value(item, ['status']).toLowerCase() == _tab.toLowerCase(),
          )
          .toList();
    if (_tab == 'Completed') return items;
    return items.where((item) {
      final status = _value(item, [
        'status',
        'assignment_status',
        'state',
      ]).toLowerCase();
      if (_tab == 'Draft') return status.contains('draft') || status.isEmpty;
      return status.contains('ongoing') ||
          status.contains('active') ||
          status.contains('published');
    }).toList();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Assignments')),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () async {
        final saved = await context.push<bool>('/module/assignment/create');
        if (saved == true && mounted) setState(() => _items = _load());
      },
      icon: const Icon(Icons.add),
      label: const Text('Add Assignment'),
    ),
    body: Column(
      children: [
        _tabBar(),
        Expanded(
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _items,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting)
                return const Center(child: CircularProgressIndicator());
              if (snapshot.hasError) return _error(snapshot.error!);
              final visible = _visible(snapshot.data ?? const []);
              if (visible.isEmpty) return _empty();
              return RefreshIndicator(
                onRefresh: () async => setState(() => _items = _load()),
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 92),
                  itemCount: visible.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 9),
                  itemBuilder: (context, index) => _card(visible[index]),
                ),
              );
            },
          ),
        ),
      ],
    ),
  );

  Widget _tabBar() => Container(
    height: 56,
    color: Colors.white,
    child: Row(
      children: _assignmentTabs
          .map(
            (tab) => Expanded(
              child: InkWell(
                onTap: () => setState(() {
                  _tab = tab;
                  _items = _load();
                }),
                child: Stack(
                  alignment: Alignment.bottomCenter,
                  children: [
                    Center(
                      child: Text(
                        tab,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: _tab == tab
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: _tab == tab
                              ? Theme.of(context).primaryColor
                              : const Color(0xff707784),
                        ),
                      ),
                    ),
                    if (_tab == tab)
                      Container(
                        height: 3,
                        color: Theme.of(context).primaryColor,
                      ),
                  ],
                ),
              ),
            ),
          )
          .toList(),
    ),
  );

  Widget _card(Map<String, dynamic> item) {
    final title = _value(item, ['title', 'assignment_title', 'name']);
    final className = _value(item, ['standard_name', 'standard', 'class_name']);
    final subject = _value(item, ['subject_name', 'subject']);
    final due = _value(item, ['submission_date', 'due_date']);
    final status = _value(item, ['status', 'assignment_status']);
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _details(item),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: Theme.of(context).primaryColor
                    .withValues(alpha: .1),
                child: Icon(
                  Icons.assignment_outlined,
                  color: Theme.of(context).primaryColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title.isEmpty ? 'Assignment' : title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if ([
                      className,
                      subject,
                    ].where((value) => value.isNotEmpty).isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        [
                          className,
                          subject,
                        ].where((value) => value.isNotEmpty).join('  •  '),
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xff69717d),
                        ),
                      ),
                    ],
                    if (due.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        'Due $due',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xff69717d),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (status.isNotEmpty) _AssignmentStatus(status: status),
            ],
          ),
        ),
      ),
    );
  }

  void _details(Map<String, dynamic> item) {
    final fields = <(String, String, IconData)>[
      (
        'Class',
        _value(item, ['standard_name', 'standard', 'class_name']),
        Icons.groups_outlined,
      ),
      (
        'Subject',
        _value(item, ['subject_name', 'subject']),
        Icons.menu_book_outlined,
      ),
      (
        'Total marks',
        _value(item, ['marks', 'total_marks', 'max_marks']),
        Icons.grade_outlined,
      ),
      (
        'Assigned',
        _value(item, ['assigned_date', 'date']),
        Icons.event_available_outlined,
      ),
      (
        'Due',
        _value(item, ['submission_date', 'due_date']),
        Icons.event_outlined,
      ),
    ];
    final title = _value(item, ['title', 'assignment_title', 'name']);
    final description = _value(item, [
      'description',
      'details',
      'instructions',
    ]);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title.isEmpty ? 'Assignment details' : title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              ...fields
                  .where((field) => field.$2.isNotEmpty)
                  .map(
                    (field) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          Icon(
                            field.$3,
                            size: 19,
                            color: Theme.of(context).primaryColor,
                          ),
                          const SizedBox(width: 9),
                          Text(
                            '${field.$1}: ',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Expanded(child: Text(field.$2)),
                        ],
                      ),
                    ),
                  ),
              if (description.isNotEmpty) ...[
                const SizedBox(height: 5),
                const Text(
                  'Instructions',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 5),
                Text(description, style: const TextStyle(height: 1.45)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _error(Object error) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 42,
            color: Color(0xff858c98),
          ),
          const SizedBox(height: 12),
          Text(apiError(error), textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => setState(() => _items = _load()),
            icon: const Icon(Icons.refresh),
            label: const Text('Try again'),
          ),
        ],
      ),
    ),
  );

  Widget _empty() => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.assignment_outlined,
            size: 48,
            color: Theme.of(context).primaryColor.withValues(alpha: .6),
          ),
          const SizedBox(height: 13),
          Text(
            'No ${_tab.toLowerCase()} assignments',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 5),
          const Text(
            'Pull down to refresh or add an assignment.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xff727985)),
          ),
        ],
      ),
    ),
  );
}

class AssignmentCreateScreen extends ConsumerStatefulWidget {
  const AssignmentCreateScreen({super.key});

  @override
  ConsumerState<AssignmentCreateScreen> createState() =>
      _AssignmentCreateScreenState();
}

class _AssignmentCreateScreenState
    extends ConsumerState<AssignmentCreateScreen> {
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _marks = TextEditingController();
  final _assigned = TextEditingController();
  final _due = TextEditingController();
  List<Map<String, dynamic>> _classes = const [];
  List<Map<String, dynamic>> _subjects = const [];
  dynamic _classId;
  dynamic _subjectId;
  DateTime? _assignedDate;
  DateTime? _dueDate;
  Object? _loadError;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadClasses();
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _marks.dispose();
    _assigned.dispose();
    _due.dispose();
    super.dispose();
  }

  Future<void> _loadClasses() async {
    try {
      if (AppConfig.useSampleData) {
        _classes = const [
          {'id': 8, 'name': 'Grade 8A'},
          {'id': 9, 'name': 'Grade 8B'},
          {'id': 7, 'name': 'Grade 7B'},
        ];
      } else {
        _classes = _records(
          await ref
              .read(apiClientProvider)
              .get('teacher/assignment/standardLinklist'),
        );
      }
      if (_classes.isNotEmpty) {
        _classId = _recordId(_classes.first);
        await _loadSubjects();
      }
    } catch (error) {
      _loadError = error;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadSubjects() async {
    if (_classId == null) return;
    try {
      if (AppConfig.useSampleData) {
        _subjects = const [
          {'id': 1, 'name': 'Mathematics'},
          {'id': 2, 'name': 'Science'},
          {'id': 3, 'name': 'English'},
        ];
      } else {
        _subjects = _records(
          await ref
              .read(apiClientProvider)
              .get('teacher/assignment/subjectlist/$_classId'),
        );
      }
      _subjectId = _subjects.isEmpty ? null : _recordId(_subjects.first);
    } catch (error) {
      _loadError = error;
      _subjects = const [];
    }
    if (mounted) setState(() {});
  }

  Future<void> _pickDate({required bool isDue}) async {
    final now = DateTime.now();
    final current = isDue ? _dueDate : _assignedDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
    );
    if (picked == null) return;
    final value =
        '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    setState(() {
      if (isDue) {
        _dueDate = picked;
        _due.text = value;
      } else {
        _assignedDate = picked;
        _assigned.text = value;
      }
    });
  }

  Future<void> _save() async {
    if (_title.text.trim().isEmpty ||
        _classId == null ||
        _subjectId == null ||
        _marks.text.trim().isEmpty ||
        _assigned.text.isEmpty ||
        _due.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Complete the title, class, subject, marks, and both dates.',
          ),
        ),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      if (!AppConfig.useSampleData) {
        await ref
            .read(apiClientProvider)
            .post(
              'teacher/assignment/add',
              data: {
                'title': _title.text.trim(),
                'description': _description.text.trim(),
                'standardLink_id': _classId,
                'subject_id': _subjectId,
                'marks': _marks.text.trim(),
                'assigned_date': _assigned.text,
          'date': _assigned.text,
                'submission_date': _due.text,
              },
            );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Assignment saved.')));
      context.pop(true);
    } on DioException catch (error) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(apiError(error))));
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Add Assignment')),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            children: [
              if (_loadError != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xfffff3e0),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Class or subject choices could not be fully loaded. ${apiError(_loadError!)}',
                    style: const TextStyle(color: Color(0xff775400)),
                  ),
                ),
              if (_classes.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(bottom: 14),
                  child: Text(
                    'No classes are available for this teacher.',
                    style: TextStyle(color: Color(0xff7a5260)),
                  ),
                )
              else
                DropdownButtonFormField<dynamic>(
                  value: _classId,
                  decoration: const InputDecoration(
                    labelText: 'Class / Section',
                    prefixIcon: Icon(Icons.groups_outlined),
                  ),
                  items: _classes
                      .map(
                        (item) => DropdownMenuItem(
                          value: _recordId(item),
                          child: Text(_recordLabel(item)),
                        ),
                      )
                      .toList(),
                  onChanged: _saving
                      ? null
                      : (value) async {
                          setState(() {
                            _classId = value;
                            _subjects = const [];
                            _subjectId = null;
                            _loading = true;
                          });
                          await _loadSubjects();
                          if (mounted) setState(() => _loading = false);
                        },
                ),
              const SizedBox(height: 14),
              if (_classes.isNotEmpty)
                DropdownButtonFormField<dynamic>(
                  value: _subjectId,
                  decoration: const InputDecoration(
                    labelText: 'Subject',
                    prefixIcon: Icon(Icons.menu_book_outlined),
                  ),
                  items: _subjects
                      .map(
                        (item) => DropdownMenuItem(
                          value: _recordId(item),
                          child: Text(_recordLabel(item)),
                        ),
                      )
                      .toList(),
                  onChanged: _saving
                      ? null
                      : (value) => setState(() => _subjectId = value),
                ),
              const SizedBox(height: 14),
              TextField(
                controller: _title,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Assignment title',
                  prefixIcon: Icon(Icons.title),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _description,
                textCapitalization: TextCapitalization.sentences,
                minLines: 3,
                maxLines: 6,
                decoration: const InputDecoration(
                  labelText: 'Instructions',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _marks,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Total marks',
                  prefixIcon: Icon(Icons.grade_outlined),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _assigned,
                readOnly: true,
                onTap: () => _pickDate(isDue: false),
                decoration: const InputDecoration(
                  labelText: 'Assigned date',
                  prefixIcon: Icon(Icons.event_available_outlined),
                  suffixIcon: Icon(Icons.arrow_drop_down),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _due,
                readOnly: true,
                onTap: () => _pickDate(isDue: true),
                decoration: const InputDecoration(
                  labelText: 'Submission date',
                  prefixIcon: Icon(Icons.event_outlined),
                  suffixIcon: Icon(Icons.arrow_drop_down),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(_saving ? 'Saving…' : 'Save Assignment'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                ),
              ),
            ],
          ),
  );
}

class _AssignmentStatus extends StatelessWidget {
  const _AssignmentStatus({required this.status});
  final String status;
  @override
  Widget build(BuildContext context) {
    final completed =
        status.toLowerCase().contains('complete') ||
        status.toLowerCase().contains('submit');
    final color = completed
        ? const Color(0xff20835d)
        : Theme.of(context).primaryColor;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

List<Map<String, dynamic>> _records(dynamic response) {
  dynamic value = response;
  if (value is Map)
    value =
        value['data'] ??
        value['items'] ??
        value['list'] ??
        value['records'] ??
        value;
  if (value is Map)
    value = value['items'] ?? value['list'] ?? value['records'] ?? const [];
  if (value is! List) return const [];
  return value
      .whereType<Map>()
      .map((item) => Map<String, dynamic>.from(item))
      .toList();
}

dynamic _recordId(Map<String, dynamic> item) =>
    item['standardLink_id'] ??
    item['standardLinkId'] ??
    item['class_id'] ??
    item['subject_id'] ??
    item['id'];
String _recordLabel(Map<String, dynamic> item) => _value(item, [
  'name',
  'label',
  'standard_name',
  'class_name',
  'subject_name',
  'subject',
]);
String _value(Map<String, dynamic> item, List<String> keys) {
  for (final key in keys) {
    final value = item[key];
    if (value != null && value.toString().trim().isNotEmpty)
      return value.toString().trim();
  }
  return '';
}
