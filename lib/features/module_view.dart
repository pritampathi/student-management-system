import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/app_services.dart';
import 'auth_views.dart';

const _titles = <String, String>{
  'homework': 'Homework', 'assignment': 'Assignments', 'lesson-plan': 'Lesson Plan',
  'todo': 'To-Do List', 'holiday': 'Holiday List', 'attendance': 'Attendance',
  'leave': 'Teacher Leaves', 'messages': 'Messages', 'notifications': 'Notifications',
  'exam': 'Exams', 'timetable': 'Timetable Management', 'video-room': 'Online Classes',
};

class ModuleScreen extends ConsumerStatefulWidget {
  const ModuleScreen({super.key, required this.slug});
  final String slug;
  @override
  ConsumerState<ModuleScreen> createState() => _ModuleScreenState();
}

class _ModuleScreenState extends ConsumerState<ModuleScreen> {
  String _tab = '';
  String _scope = 'My Tasks';
  String _session = 'Forenoon';
  late Future<dynamic> _future;

  @override
  void initState() { super.initState(); _future = _load(); }

  String? _endpoint() {
    switch (widget.slug) {
      case 'homework': return 'teacher/homeworks';
      case 'assignment': return _tab == 'Completed' ? 'teacher/assignments/completed' : 'teacher/assignments';
      case 'lesson-plan': return 'teacher/lessonplans';
      case 'todo':
        final group = _scope == 'My Tasks' ? 'mytasks' : 'tasks';
        return 'teacher/$group/${_tab == 'Completed' ? 'completed' : 'active'}';
      case 'holiday': return 'teacher/holidays';
      case 'attendance': return 'teacher/attendance/list';
      case 'leave': return 'teacher/myleaves';
      case 'messages': return 'teacher/messages';
      case 'notifications': return null;
      default: return null;
    }
  }

  Future<dynamic> _load() async {
    if (AppConfig.useSampleData) return _sampleRecords(widget.slug, _tab);
    if (widget.slug == 'notifications') {
      final id = await ref.read(secureStorageProvider).read(key: teacherIdStorageKey);
      if (id == null) return const [];
      return _unwrap(await ref.read(apiClientProvider).get('teacher/notifications/$id'));
    }
    final endpoint = _endpoint();
    if (endpoint == null) return const [];
    return _unwrap(await ref.read(apiClientProvider).get(endpoint));
  }

  dynamic _unwrap(dynamic response) {
    if (response is Map) return response['data'] ?? response['items'] ?? response;
    return response;
  }

  void _reload() => setState(() => _future = _load());

  @override
  Widget build(BuildContext context) {
    final title = _titles[widget.slug] ?? widget.slug;
    if (widget.slug == 'timetable') return Scaffold(appBar: AppBar(title: Text(title)), body: const Center(child: Text('Timetable Module (Premium)')));
    if (widget.slug == 'video-room') return _videoRooms(context, title);
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      floatingActionButton: _canAdd ? FloatingActionButton(onPressed: () => context.push('/module/${widget.slug}/create'), child: const Icon(Icons.add)) : null,
      body: Column(children: [
        if (widget.slug == 'homework') _tabs(['Draft', 'Today', 'Completed']),
        if (widget.slug == 'assignment') _tabs(['Draft', 'Ongoing', 'Completed']),
        if (widget.slug == 'todo') ...[
          _scopeSelector(),
          _tabs(['Active', 'Completed']),
        ],
        if (widget.slug == 'lesson-plan') _lessonDates(),
        if (widget.slug == 'attendance') _attendanceHeader(),
        Expanded(child: _moduleContent()),
      ]),
    );
  }

  bool get _canAdd => !{'messages', 'notifications'}.contains(widget.slug);

  Widget _tabs(List<String> labels) {
    if (_tab.isEmpty) _tab = labels.first;
    return Container(
      height: 58,
      color: Colors.white,
      child: Row(children: labels.map((label) => Expanded(child: InkWell(
        onTap: () => setState(() { _tab = label; _future = _load(); }),
        child: Stack(alignment: Alignment.bottomCenter, children: [
          Center(child: Text(label, style: TextStyle(color: _tab == label ? Theme.of(context).primaryColor : const Color(0xff707784), fontSize: 17, fontWeight: _tab == label ? FontWeight.w600 : FontWeight.w500))),
          if (_tab == label) Container(height: 3, color: Theme.of(context).primaryColor),
        ]),
      ))).toList()),
    );
  }

  Widget _scopeSelector() => Container(
        margin: const EdgeInsets.fromLTRB(16, 16, 16, 20),
        height: 42,
        decoration: BoxDecoration(border: Border.all(color: const Color(0xffdfe2e7)), borderRadius: BorderRadius.circular(24), color: Colors.white),
        child: Row(children: ['My Tasks', 'Others'].map((label) => Expanded(child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () => setState(() { _scope = label; _future = _load(); }),
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(color: _scope == label ? const Color(0xffcff0e9) : Colors.transparent, borderRadius: BorderRadius.circular(24)),
            child: Text(label, style: TextStyle(fontWeight: _scope == label ? FontWeight.w600 : FontWeight.normal)),
          ),
        ))).toList()),
      );

  Widget _lessonDates() => SizedBox(
        height: 75,
        child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          children: [23, 22, 21, 20, 19].asMap().entries.map((entry) => Container(
            width: 61, margin: const EdgeInsets.only(right: 8),
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                backgroundColor: entry.key == 0 ? Theme.of(context).primaryColor : Colors.white,
                foregroundColor: entry.key == 0 ? Colors.white : Colors.black87,
                side: const BorderSide(color: Color(0xffd4d8df)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                padding: EdgeInsets.zero,
              ),
              onPressed: () {},
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Text('${entry.value}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)), const Text('Dec', style: TextStyle(fontSize: 12))]),
            ),
          )).toList(),
        ),
      );

  Widget _attendanceHeader() => Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('No Class Selected', style: TextStyle(fontSize: 19, color: Color(0xff6e7582), fontWeight: FontWeight.w600)),
          const SizedBox(height: 15),
          const Text('▢  23 Dec 2026', style: TextStyle(color: Color(0xff315ce2), fontSize: 15)),
          const SizedBox(height: 12),
          Row(children: [const Text('Session:', style: TextStyle(color: Color(0xff6e7582))), const SizedBox(width: 8), ...['Forenoon', 'Afternoon'].map((label) => Expanded(child: Padding(
            padding: const EdgeInsets.only(left: 5),
            child: FilledButton(
              style: FilledButton.styleFrom(backgroundColor: _session == label ? Theme.of(context).primaryColor : const Color(0xfff0f1f3), foregroundColor: _session == label ? Colors.white : Colors.black87),
              onPressed: () => setState(() => _session = label), child: Text(label),
            ),
          )))]),
        ]),
      );

  Widget _moduleContent() {
    if (widget.slug == 'attendance') return AppConfig.useSampleData ? _sampleAttendance() : const Center(child: Text('No students available', style: TextStyle(color: Colors.red)));
    if (widget.slug == 'lesson-plan') return AppConfig.useSampleData ? ListView(padding: const EdgeInsets.all(12), children: [_recordCard({'title': 'Fractions & decimals', 'description': 'Mathematics · Grade 8A · Week 12'})]) : const Center(child: Text('No lesson plans available', style: TextStyle(color: Color(0xff727985), fontSize: 18)));
    if (widget.slug == 'exam' && !AppConfig.useSampleData) return const Center(child: Text('No exams found', style: TextStyle(color: Color(0xff727985), fontSize: 18)));
    return FutureBuilder<dynamic>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError) return _errorState(snapshot.error!);
        final records = _records(snapshot.data);
        if (records.isEmpty) return _emptyState();
        return RefreshIndicator(
          onRefresh: () async => _reload(),
          child: ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: records.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) => _recordCard(records[index]),
          ),
        );
      },
    );
  }

  List<dynamic> _records(dynamic data) {
    if (data is List) return data;
    if (data is Map) {
      for (final key in ['items', 'list', 'records', 'data']) {
        if (data[key] is List) return data[key] as List;
      }
    }
    return const [];
  }

  Widget _recordCard(dynamic record) {
    if (record is! Map) return Card(child: ListTile(title: Text(record.toString())));
    final title = record['title'] ?? record['name'] ?? record['subject'] ?? record['message'] ?? 'School item';
    final subtitle = record['description'] ?? record['standard'] ?? record['date'] ?? record['status'] ?? '';
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.menu_book_outlined)),
        title: Text(title.toString(), maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: subtitle.toString().isEmpty ? null : Text(subtitle.toString(), maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Details flow will use the selected server record.'))),
      ),
    );
  }

  Widget _emptyState() {
    final text = switch (widget.slug) {
      'homework' => 'No ${_tab.toLowerCase()} homeworks.',
      'assignment' => 'No ${_tab.toLowerCase()} assignments.',
      'holiday' => 'No Holidays Available',
      'leave' => 'No Pending Leaves',
      'messages' => 'No Messages Available',
      'notifications' => 'No Notifications Available',
      'exam' => 'No exams found',
      'todo' => _tab == 'Completed' ? 'No completed tasks.' : 'No tasks available.',
      _ => 'No items available',
    };
    if (widget.slug == 'todo' && _tab == 'Active') {
      return const Padding(
        padding: EdgeInsets.fromLTRB(20, 35, 20, 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Today (0)', style: TextStyle(color: Color(0xff315ce2), fontSize: 18)),
          SizedBox(height: 38),
          Text('Overdue (0)', style: TextStyle(color: Color(0xff315ce2), fontSize: 18)),
          SizedBox(height: 38),
          Text('Upcoming (0)', style: TextStyle(color: Color(0xff315ce2), fontSize: 18)),
        ]),
      );
    }
    if (widget.slug == 'video-room') {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.video_call, size: 48, color: Colors.grey),
        const SizedBox(height: 20), const Text('No rooms yet', style: TextStyle(fontSize: 18)),
        const SizedBox(height: 20), OutlinedButton.icon(onPressed: () => context.push('/module/${widget.slug}/create'), icon: const Icon(Icons.add), label: const Text('Create Room')),
      ]));
    }
    return Center(child: Text(text, style: const TextStyle(color: Color(0xff727985), fontSize: 18), textAlign: TextAlign.center));
  }

  Widget _sampleAttendance() => ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Grade 8A · 23 Dec 2026', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 10),
        ...['Aarav Sharma', 'Meera Patel', 'Kabir Singh'].map((name) => Card(margin: const EdgeInsets.only(bottom: 8), child: CheckboxListTile(value: true, onChanged: (_) {}, title: Text(name), subtitle: const Text('Present')))),
      ]);
  Widget _errorState(Object error) => Center(
        child: Padding(padding: const EdgeInsets.all(22), child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.cloud_off_outlined, size: 38, color: Colors.grey),
          const SizedBox(height: 12), Text(apiError(error), textAlign: TextAlign.center),
          const SizedBox(height: 12), OutlinedButton(onPressed: _reload, child: const Text('Retry')),
        ])),
      );

  Widget _videoRooms(BuildContext context, String title) => Scaffold(
        appBar: AppBar(title: Text(title)),
        floatingActionButton: FloatingActionButton(onPressed: () => context.push('/module/${widget.slug}/create'), child: const Icon(Icons.add)),
        body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.video_call, size: 48, color: Colors.grey),
          const SizedBox(height: 24), const Text('No rooms yet', style: TextStyle(fontSize: 18)),
          const SizedBox(height: 20), OutlinedButton.icon(onPressed: () => context.push('/module/${widget.slug}/create'), icon: const Icon(Icons.add), label: const Text('Create Room')),
        ])),
      );
}

List<Map<String, dynamic>> _sampleRecords(String slug, String tab) {
  final now = '23 Dec 2026';
  switch (slug) {
    case 'homework': return [{'title': 'Fractions practice', 'description': 'Grade 8A · Due 24 Dec 2026', 'status': tab}];
    case 'assignment': return [{'title': 'Term 2 mathematics project', 'description': 'Grade 8A · 18 students · Due 30 Dec 2026', 'status': tab}];
    case 'todo': return [{'title': 'Review Grade 8A submissions', 'description': '18 submissions · Due today', 'status': tab}];
    case 'holiday': return [{'title': 'Winter break', 'description': '25 Dec 2026 – 2 Jan 2027'}];
    case 'leave': return [{'title': 'Riya Sharma · Casual leave', 'description': '26 Dec 2026 · Pending approval'}];
    case 'messages': return [{'title': 'Parent message', 'description': 'Homework clarification · $now'}];
    case 'notifications': return [{'title': 'Timetable updated', 'description': 'Grade 8B · Today'}];
    case 'exam': return [{'title': 'Unit test · Mathematics', 'description': 'Grade 8A · 29 Dec 2026'}];
    default: return const [];
  }
}

class CreateFlowScreen extends ConsumerStatefulWidget {
  const CreateFlowScreen({super.key, required this.slug});
  final String slug;
  @override
  ConsumerState<CreateFlowScreen> createState() => _CreateFlowScreenState();
}

class _CreateFlowScreenState extends ConsumerState<CreateFlowScreen> {
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _marks = TextEditingController();
  final _date = TextEditingController();
  int _wizardStep = 1;
  bool _saving = false;

  @override
  void dispose() { _title.dispose(); _description.dispose(); _marks.dispose(); _date.dispose(); super.dispose(); }

  String get _screenTitle => widget.slug == 'video-room' ? 'Create Room' : switch (widget.slug) {
    'assignment' => 'Add Assignment', 'homework' => 'Add Homework', 'todo' => 'Add Task',
    'lesson-plan' => 'Add Lesson Plan', 'leave' => 'Apply for Leave', 'attendance' => 'Update Attendance',
    _ => 'Add ${_titles[widget.slug] ?? 'Item'}',
  };

  Future<void> _save() async {
    if (AppConfig.useSampleData || widget.slug == 'video-room') {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saved in sample mode.')));
      context.pop();
      return;
    }
    final path = switch (widget.slug) {
      'assignment' => 'teacher/assignment/add',
      'homework' => 'teacher/homework/add',
      'todo' => 'teacher/task/add',
      'attendance' => 'teacher/attendance/add',
      'leave' => 'teacher/leave/add',
      _ => null,
    };
    if (path == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('This flow is not connected to an API endpoint on this server yet.')));
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(apiClientProvider).post(path, data: {
        'title': _title.text.trim(),
        'description': _description.text.trim(),
        'marks': _marks.text.trim(),
        'date': _date.text.trim(),
      });
      if (mounted) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saved.'))); context.pop(); }
    } on DioException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiError(error))));
    } finally { if (mounted) setState(() => _saving = false); }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.slug == 'video-room') return _roomWizard();
    final assignment = widget.slug == 'assignment' || widget.slug == 'homework';
    return Scaffold(
      appBar: AppBar(title: Text(_screenTitle)),
      body: ListView(padding: const EdgeInsets.fromLTRB(24, 24, 24, 32), children: [
        if (assignment) ...[
          _selectField('Class', ['Grade 8A', 'Grade 8B', 'Grade 7B']),
          const SizedBox(height: 14), _selectField('Subject', ['Mathematics', 'Science', 'English']), const SizedBox(height: 14),
        ],
        TextField(controller: _title, decoration: InputDecoration(labelText: assignment ? 'Title' : 'Title')),
        const SizedBox(height: 14),
        TextField(controller: _description, maxLines: 4, decoration: const InputDecoration(labelText: 'Description')),
        if (assignment) ...[
          const SizedBox(height: 14), TextField(controller: _marks, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Marks')),
          const SizedBox(height: 14), TextField(controller: _date, decoration: const InputDecoration(labelText: 'Assigned Date')),
          const SizedBox(height: 14), TextField(decoration: const InputDecoration(labelText: 'Submission Date')),
          const SizedBox(height: 14), OutlinedButton.icon(onPressed: () {}, icon: const Icon(Icons.attach_file), label: const Text('Attach File (optional)')),
        ],
        if (widget.slug == 'todo' || widget.slug == 'leave') ...[
          const SizedBox(height: 14), TextField(controller: _date, decoration: const InputDecoration(labelText: 'Date')),
        ],
        const SizedBox(height: 20),
        FilledButton(onPressed: _saving ? null : _save, child: _saving ? const CircularProgressIndicator(color: Colors.white) : const Text('Save Draft')),
      ]),
    );
  }

  Widget _selectField(String label, List<String> options) => DropdownButtonFormField<String>(
        decoration: InputDecoration(labelText: label),
        items: options.map((item) => DropdownMenuItem(value: item, child: Text(item))).toList(),
        onChanged: (_) {},
      );

  Widget _roomWizard() {
    const steps = ['Basic Info', 'Class', 'Subject', 'Students'];
    return Scaffold(
      appBar: AppBar(title: const Text('Create Room')),
      body: ListView(padding: const EdgeInsets.fromLTRB(24, 16, 24, 28), children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: List.generate(4, (index) => CircleAvatar(
          radius: 20,
          backgroundColor: _wizardStep >= index + 1 ? Theme.of(context).primaryColor : Colors.grey.shade300,
          child: Text(_wizardStep > index + 1 ? '✓' : '${index + 1}', style: const TextStyle(color: Colors.white)),
        ))),
        const SizedBox(height: 30),
        ...steps.asMap().entries.map((entry) => Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: Row(children: [CircleAvatar(radius: 14, backgroundColor: Theme.of(context).primaryColor, child: Text('${entry.key + 1}', style: const TextStyle(color: Colors.white))), const SizedBox(width: 12), Text(entry.value, style: const TextStyle(fontSize: 18))]),
        )),
        if (_wizardStep == 1) ...[
          TextField(controller: _title, decoration: const InputDecoration(labelText: 'Room Title')),
          const SizedBox(height: 14), TextField(controller: _description, maxLines: 4, decoration: const InputDecoration(labelText: 'Description')),
          const SizedBox(height: 14), TextField(decoration: const InputDecoration(labelText: 'Date')),
          const SizedBox(height: 14), TextField(decoration: const InputDecoration(labelText: 'Time')),
          const SizedBox(height: 14), TextField(keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Duration (min)')),
        ] else if (_wizardStep == 2) ...[
          const Text('Select Class:', textAlign: TextAlign.center, style: TextStyle(fontSize: 18)), const SizedBox(height: 12), _selectField('Class', ['Grade 8A', 'Grade 8B', 'Grade 7B']),
        ] else if (_wizardStep == 3) ...[
          const Text('Select Subject:', textAlign: TextAlign.center, style: TextStyle(fontSize: 18)), const SizedBox(height: 12), _selectField('Subject', ['Mathematics', 'Science', 'English']),
        ] else ...[
          const Text('Select Students:', textAlign: TextAlign.center, style: TextStyle(fontSize: 18)),
          const SizedBox(height: 12), const CheckboxListTile(value: false, onChanged: null, title: Text('Aarav Sharma')),
          const CheckboxListTile(value: false, onChanged: null, title: Text('Meera Patel')),
          const Center(child: Text('Selected: 0')),
        ],
        const SizedBox(height: 18),
        Row(children: [
          if (_wizardStep < 4) Expanded(child: FilledButton(onPressed: () => setState(() => _wizardStep++), child: const Text('Continue')))
          else Expanded(child: FilledButton(onPressed: _save, child: const Text('Create'))),
          const SizedBox(width: 10), TextButton(onPressed: () => context.pop(), child: const Text('Cancel')),
        ]),
      ]),
    );
  }
}


