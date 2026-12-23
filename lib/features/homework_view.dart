import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/app_services.dart';
import 'auth_views.dart';

const _homeworkTabs = ['Draft', 'Today', 'Completed'];

class HomeworkScreen extends ConsumerStatefulWidget {
  const HomeworkScreen({super.key});

  @override
  ConsumerState<HomeworkScreen> createState() => _HomeworkScreenState();
}

class _HomeworkScreenState extends ConsumerState<HomeworkScreen> {
  String _tab = 'Draft';
  late Future<List<Map<String, dynamic>>> _records;

  @override
  void initState() {
    super.initState();
    _records = _load();
  }

  Future<List<Map<String, dynamic>>> _load() async {
    if (AppConfig.useSampleData) {
      return [
        {
          'id': 1,
          'title': 'Fractions practice',
          'description': 'Complete questions 1–12 from the workbook.',
          'standard': 'Grade 8A',
          'subject': 'Mathematics',
          'status': 'Draft',
          'submission_date': '2026-12-24',
        },
        {
          'id': 2,
          'title': 'States of matter',
          'description': 'Write short notes on the three states of matter.',
          'standard': 'Grade 7B',
          'subject': 'Science',
          'status': 'Today',
          'submission_date': '2026-12-23',
        },
        {
          'id': 3,
          'title': 'Reading comprehension',
          'description': 'Answer the questions from the assigned passage.',
          'standard': 'Grade 8B',
          'subject': 'English',
          'status': 'Completed',
          'submission_date': '2026-12-20',
        },
      ];
    }
    final response = await ref.read(apiClientProvider).get('teacher/homeworks');
    dynamic data = response;
    if (data is Map)
      data = data['data'] ?? data['items'] ?? data['homeworks'] ?? data;
    if (data is Map)
      data = data['items'] ?? data['list'] ?? data['records'] ?? const [];
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  List<Map<String, dynamic>> _visible(List<Map<String, dynamic>> all) {
    if (AppConfig.useSampleData)
      return all
          .where(
            (item) =>
                _tab.toLowerCase() == _text(item, ['status']).toLowerCase(),
          )
          .toList();
    return all.where((item) {
      final status = _text(item, [
        'status',
        'homework_status',
        'state',
      ]).toLowerCase();
      final due = _date(item);
      switch (_tab) {
        case 'Draft':
          return status.contains('draft') || status.isEmpty;
        case 'Today':
          return status.contains('today') ||
              (due != null && _sameDay(due, DateTime.now()));
        case 'Completed':
          return status.contains('complete') || status.contains('submitted');
        default:
          return true;
      }
    }).toList();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Homework')),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () async {
        final saved = await context.push<bool>('/module/homework/create');
        if (saved == true && mounted) setState(() => _records = _load());
      },
      icon: const Icon(Icons.add),
      label: const Text('Add Homework'),
    ),
    body: Column(
      children: [
        _tabs(),
        Expanded(
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _records,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting)
                return const Center(child: CircularProgressIndicator());
              if (snapshot.hasError) return _errorState(snapshot.error!);
              final items = _visible(snapshot.data ?? const []);
              if (items.isEmpty) return _emptyState();
              return RefreshIndicator(
                onRefresh: () async => setState(() => _records = _load()),
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 92),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 9),
                  itemBuilder: (context, index) => _homeworkCard(items[index]),
                ),
              );
            },
          ),
        ),
      ],
    ),
  );

  Widget _tabs() => Container(
    color: Colors.white,
    height: 56,
    child: Row(
      children: _homeworkTabs
          .map(
            (tab) => Expanded(
              child: InkWell(
                onTap: () => setState(() => _tab = tab),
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

  Widget _homeworkCard(Map<String, dynamic> item) {
    final title = _text(item, ['title', 'homework_title', 'name']).isEmpty
        ? 'Homework'
        : _text(item, ['title', 'homework_title', 'name']);
    final subject = _text(item, ['subject_name', 'subject']);
    final standard = _text(item, ['standard_name', 'standard', 'class_name']);
    final dueDate = _text(item, ['submission_date', 'due_date', 'date']);
    final status = _text(item, ['status', 'homework_status']);
    final metadata = [
      standard,
      subject,
    ].where((value) => value.isNotEmpty).join('  •  ');
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _showDetails(item),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: Theme.of(context).primaryColor
                    .withValues(alpha: .1),
                child: Icon(
                  Icons.menu_book_outlined,
                  color: Theme.of(context).primaryColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    if (metadata.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        metadata,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xff69717d),
                        ),
                      ),
                    ],
                    if (dueDate.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        'Due $dueDate',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xff69717d),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (status.isNotEmpty) _StatusPill(status: status),
            ],
          ),
        ),
      ),
    );
  }

  void _showDetails(Map<String, dynamic> item) {
    final title = _text(item, ['title', 'homework_title', 'name']);
    final description = _text(item, ['description', 'details', 'instructions']);
    final standard = _text(item, ['standard_name', 'standard', 'class_name']);
    final subject = _text(item, ['subject_name', 'subject']);
    final dueDate = _text(item, ['submission_date', 'due_date', 'date']);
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
                title.isEmpty ? 'Homework details' : title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              if (standard.isNotEmpty)
                _detailLine(Icons.groups_outlined, 'Class', standard),
              if (subject.isNotEmpty)
                _detailLine(Icons.menu_book_outlined, 'Subject', subject),
              if (dueDate.isNotEmpty)
                _detailLine(Icons.event_outlined, 'Due date', dueDate),
              if (description.isNotEmpty) ...[
                const SizedBox(height: 8),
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

  Widget _detailLine(IconData icon, String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Icon(icon, size: 19, color: Theme.of(context).primaryColor),
        const SizedBox(width: 9),
        Text('$label: ', style: const TextStyle(fontWeight: FontWeight.w600)),
        Expanded(child: Text(value)),
      ],
    ),
  );

  Widget _errorState(Object error) => Center(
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
            onPressed: () => setState(() => _records = _load()),
            icon: const Icon(Icons.refresh),
            label: const Text('Try again'),
          ),
        ],
      ),
    ),
  );

  Widget _emptyState() => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.menu_book_outlined,
            size: 48,
            color: Theme.of(context).primaryColor.withValues(alpha: .6),
          ),
          const SizedBox(height: 13),
          Text(
            'No ${_tab.toLowerCase()} homework',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 5),
          const Text(
            'Pull down to refresh or add a homework item.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xff727985)),
          ),
        ],
      ),
    ),
  );
}

class HomeworkCreateScreen extends ConsumerStatefulWidget {
  const HomeworkCreateScreen({super.key});

  @override
  ConsumerState<HomeworkCreateScreen> createState() =>
      _HomeworkCreateScreenState();
}

class _HomeworkCreateScreenState extends ConsumerState<HomeworkCreateScreen> {
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _date = TextEditingController();
  List<Map<String, dynamic>> _classes = const [];
  List<Map<String, dynamic>> _subjects = const [];
  Object? _loadError;
  dynamic _classId;
  dynamic _subjectId;
  DateTime? _dueDate;
  bool _loadingOptions = true;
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
    _date.dispose();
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
        final response = await ref
            .read(apiClientProvider)
            .get('teacher/assignment/standardLinklist');
        _classes = _asRecords(response);
      }
      if (_classes.isNotEmpty) {
        _classId = _id(_classes.first);
        await _loadSubjects();
      }
    } catch (error) {
      _loadError = error;
    } finally {
      if (mounted) setState(() => _loadingOptions = false);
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
        final response = await ref
            .read(apiClientProvider)
            .get('teacher/assignment/subjectlist/$_classId');
        _subjects = _asRecords(response);
      }
      _subjectId = _subjects.isEmpty ? null : _id(_subjects.first);
    } catch (error) {
      _loadError = error;
      _subjects = const [];
    }
    if (mounted) setState(() {});
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 3),
    );
    if (picked != null) {
      setState(() {
        _dueDate = picked;
        _date.text =
            '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      });
    }
  }

  Future<void> _save() async {
    if (_title.text.trim().isEmpty ||
        _classId == null ||
        _subjectId == null ||
        _date.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Choose a class and subject, enter a title, and set a due date.',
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
              'teacher/homework/add',
              data: {
                'title': _title.text.trim(),
                'description': _description.text.trim(),
                'standardLink_id': _classId,
                'subject_id': _subjectId,
                'submission_date': _date.text,
              },
            );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Homework saved.')));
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
    appBar: AppBar(title: const Text('Add Homework')),
    body: _loadingOptions
        ? const Center(child: CircularProgressIndicator())
        : ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            children: [
              if (_loadError != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xfffff3e0),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Some class or subject choices could not be loaded. ${apiError(_loadError!)}',
                    style: const TextStyle(color: Color(0xff775400)),
                  ),
                ),
              if (_classes.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(bottom: 15),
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
                          value: _id(item),
                          child: Text(_label(item)),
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
                            _loadingOptions = true;
                          });
                          await _loadSubjects();
                          if (mounted) setState(() => _loadingOptions = false);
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
                          value: _id(item),
                          child: Text(_label(item)),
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
                  labelText: 'Homework title',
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
                controller: _date,
                readOnly: true,
                onTap: _pickDueDate,
                decoration: const InputDecoration(
                  labelText: 'Submission date',
                  prefixIcon: Icon(Icons.calendar_today_outlined),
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
                label: Text(_saving ? 'Saving…' : 'Save Homework'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                ),
              ),
            ],
          ),
  );
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});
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

List<Map<String, dynamic>> _asRecords(dynamic response) {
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

dynamic _id(Map<String, dynamic> record) =>
    record['standardLink_id'] ??
    record['standardLinkId'] ??
    record['class_id'] ??
    record['id'] ??
    record['subject_id'];
String _label(Map<String, dynamic> record) =>
    _text(record, [
      'name',
      'label',
      'standard_name',
      'class_name',
      'subject_name',
      'subject',
    ]).isEmpty
    ? 'Select'
    : _text(record, [
        'name',
        'label',
        'standard_name',
        'class_name',
        'subject_name',
        'subject',
      ]);
String _text(Map<String, dynamic> record, List<String> keys) {
  for (final key in keys) {
    final value = record[key];
    if (value != null && value.toString().trim().isNotEmpty)
      return value.toString().trim();
  }
  return '';
}

DateTime? _date(Map<String, dynamic> record) =>
    DateTime.tryParse(_text(record, ['submission_date', 'due_date', 'date']));
bool _sameDay(DateTime first, DateTime second) =>
    first.year == second.year &&
    first.month == second.month &&
    first.day == second.day;
