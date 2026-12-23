import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/app_services.dart';

const teacherModules = <TeacherModule>[
  TeacherModule('Homework', 'homework', Icons.bookmark_outline),
  TeacherModule('Assignment', 'assignment', Icons.assignment_outlined),
  TeacherModule('Lesson Plan', 'lesson-plan', Icons.menu_book_outlined),
  TeacherModule('To-Do', 'todo', Icons.checklist),
  TeacherModule('Holiday', 'holiday', Icons.celebration_outlined),
  TeacherModule('Attendance', 'attendance', Icons.how_to_reg_outlined),
  TeacherModule('Leave', 'leave', Icons.event_available_outlined),
  TeacherModule('Messages', 'messages', Icons.chat_bubble_outline),
  TeacherModule('Notifications', 'notifications', Icons.notifications_none),
  TeacherModule('Exam', 'exam', Icons.bar_chart_outlined),
  TeacherModule('Timetable', 'timetable', Icons.calendar_month_outlined),
  TeacherModule('VideoRoom', 'video-room', Icons.video_call_outlined),
];

class TeacherModule {
  const TeacherModule(this.label, this.slug, this.icon);
  final String label;
  final String slug;
  final IconData icon;
}

final teacherInfoProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  if (AppConfig.useSampleData) {
    return const {
      'fullname': 'Ananya Kapoor',
      'designation': 'Teacher',
      'employee_code': 'T-024',
      'department': 'Mathematics',
    };
  }
  final result = await ref.watch(apiClientProvider).get('teacher/myinfo');
  if (result is Map && result['data'] is Map) {
    return Map<String, dynamic>.from(result['data'] as Map);
  }
  return result is Map ? Map<String, dynamic>.from(result) : <String, dynamic>{};
});

final noticesProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  if (AppConfig.useSampleData) {
    return const [
      {
        'title': 'Welcome to the new school term',
        'description': 'Please review the updated staff schedule.',
        'date': 'Today',
      },
    ];
  }
  final result = await ref.watch(apiClientProvider).get('teacher/notices');
  dynamic data = result;
  if (data is Map) data = data['data'] ?? data['items'] ?? data['notices'] ?? data;
  if (data is Map) data = data['items'] ?? data['list'] ?? data['records'] ?? const [];
  if (data is! List) return const [];
  return data.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList();
});

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = ref.watch(brandingProvider);
    final teacher = ref.watch(teacherInfoProvider);
    final notices = ref.watch(noticesProvider);
    final today = DateTime.now();
    final dateLabel = '${_weekday(today.weekday)}, ${today.day} ${_month(today.month)} ${today.year}';

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 14,
        title: Row(children: [
          _SchoolMark(logoUrl: brand.logoUrl),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(brand.schoolName, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
              const Text('Teacher Portal', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w400)),
            ]),
          ),
        ]),
        actions: [
          IconButton(
            tooltip: 'Profile and account',
            onPressed: () => _showAccount(context, ref, teacher.valueOrNull ?? const {}),
            icon: const CircleAvatar(
              radius: 15,
              backgroundColor: Colors.white,
              child: Icon(Icons.person_outline, color: Color(0xffb87870), size: 21),
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([
            ref.refresh(teacherInfoProvider.future),
            ref.refresh(noticesProvider.future),
          ]);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
          children: [
            _welcomeCard(context, teacher, dateLabel),
            const SizedBox(height: 20),
            _sectionHeader('School notices', onTap: () => context.push('/module/notifications')),
            const SizedBox(height: 9),
            _noticesContent(context, notices, onRetry: () => ref.invalidate(noticesProvider)),
            const SizedBox(height: 22),
            _sectionHeader('Quick Access'),
            const SizedBox(height: 10),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: teacherModules.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.03,
              ),
              itemBuilder: (context, index) => _QuickAccessTile(module: teacherModules[index]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _welcomeCard(BuildContext context, AsyncValue<Map<String, dynamic>> teacher, String dateLabel) {
    final data = teacher.valueOrNull ?? const <String, dynamic>{};
    final name = _firstText(data, ['fullname', 'full_name', 'teacherName', 'name']) ?? 'Teacher';
    final role = _firstText(data, ['designation', 'department', 'role']) ?? 'Teacher Portal';
    final primary = Theme.of(context).primaryColor;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [primary, primary.withValues(alpha: .82)]),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: primary.withValues(alpha: .14), blurRadius: 14, offset: const Offset(0, 6))],
      ),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Good ${_greeting()},', style: const TextStyle(color: Colors.white70, fontSize: 13)),
          const SizedBox(height: 3),
          Text(name, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 5),
          Text(role, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 12),
          Row(children: [
            const Icon(Icons.calendar_today_outlined, color: Colors.white70, size: 14),
            const SizedBox(width: 6),
            Text(dateLabel, style: const TextStyle(color: Colors.white, fontSize: 12)),
          ]),
        ])),
        const SizedBox(width: 8),
        const CircleAvatar(
          radius: 30,
          backgroundColor: Color(0x33ffffff),
          child: Icon(Icons.school_outlined, color: Colors.white, size: 30),
        ),
      ]),
    );
  }

  Widget _sectionHeader(String title, {VoidCallback? onTap}) => Row(children: [
        Expanded(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
        if (onTap != null)
          TextButton(onPressed: onTap, child: const Text('View all')),
      ]);

  Widget _noticesContent(BuildContext context, AsyncValue<List<Map<String, dynamic>>> notices, {required VoidCallback onRetry}) {
    return notices.when(
      loading: () => const _NoticePanel(child: LinearProgressIndicator(minHeight: 2)),
      error: (_, __) => _NoticePanel(
        child: Row(children: [
          const Icon(Icons.cloud_off_outlined, color: Color(0xff777f8d), size: 19),
          const SizedBox(width: 9),
          const Expanded(child: Text('School notices are temporarily unavailable.', style: TextStyle(fontSize: 12, color: Color(0xff727985)))),
          IconButton(tooltip: 'Retry', onPressed: onRetry, icon: const Icon(Icons.refresh, size: 19)),
        ]),
      ),
      data: (items) {
        if (items.isEmpty) {
          return const _NoticePanel(child: Row(children: [
            Icon(Icons.info_outline, size: 17, color: Color(0xff7a808a)),
            SizedBox(width: 9),
            Expanded(child: Text('No notices available', style: TextStyle(color: Color(0xff727985), fontSize: 12))),
          ]));
        }
        final item = items.first;
        final title = _firstText(item, ['title', 'name', 'subject']) ?? 'School notice';
        final description = _firstText(item, ['description', 'message', 'content', 'notice']);
        final date = _firstText(item, ['date', 'created_at', 'published_at']);
        return _NoticePanel(
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.campaign_outlined, size: 20, color: Theme.of(context).primaryColor),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              if (description != null) ...[
                const SizedBox(height: 3),
                Text(description, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Color(0xff727985))),
              ],
              if (date != null) ...[
                const SizedBox(height: 5),
                Text(date, style: const TextStyle(fontSize: 10, color: Color(0xff9298a2))),
              ],
            ])),
          ]),
        );
      },
    );
  }

  Future<void> _showAccount(BuildContext context, WidgetRef ref, Map<String, dynamic> teacher) async {
    final name = _firstText(teacher, ['fullname', 'full_name', 'teacherName', 'name']) ?? 'Teacher profile';
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person_outline)),
            title: Text(name),
            subtitle: Text(_firstText(teacher, ['designation', 'department', 'role']) ?? ref.read(brandingProvider).schoolName),
          ),
          if (_firstText(teacher, ['employee_code', 'employeeCode', 'staff_id']) case final code?)
            ListTile(leading: const Icon(Icons.badge_outlined), title: const Text('Employee ID'), trailing: Text(code)),
          if (_firstText(teacher, ['email', 'email_id']) case final email?)
            ListTile(leading: const Icon(Icons.email_outlined), title: Text(email)),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Log out'),
            onTap: () async {
              Navigator.pop(sheetContext);
              try { await ref.read(apiClientProvider).post('teacher/logout'); } catch (_) {}
              await ref.read(secureStorageProvider).delete(key: tokenStorageKey);
              await ref.read(secureStorageProvider).delete(key: teacherIdStorageKey);
              if (context.mounted) context.go('/login');
            },
          ),
        ]),
      ),
    );
  }
}

class _NoticePanel extends StatelessWidget {
  const _NoticePanel({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: const Color(0xffe1e4e9)),
          borderRadius: BorderRadius.circular(11),
        ),
        child: child,
      );
}

class _SchoolMark extends StatelessWidget {
  const _SchoolMark({required this.logoUrl});
  final String? logoUrl;
  @override
  Widget build(BuildContext context) {
    final fallback = Image.asset('assets/default_school_logo.png', fit: BoxFit.contain);
    return Container(
      width: 38,
      height: 38,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
      child: logoUrl == null || logoUrl!.isEmpty
          ? fallback
          : Image.network(logoUrl!, fit: BoxFit.contain, errorBuilder: (_, __, ___) => fallback),
    );
  }
}

class _QuickAccessTile extends StatelessWidget {
  const _QuickAccessTile({required this.module});
  final TeacherModule module;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        elevation: 1,
        shadowColor: Colors.black12,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => context.push('/module/${module.slug}'),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(color: Theme.of(context).primaryColor.withValues(alpha: .11), borderRadius: BorderRadius.circular(12)),
              child: Icon(module.icon, size: 23, color: Theme.of(context).primaryColor),
            ),
            const SizedBox(height: 8),
            Text(module.label, textAlign: TextAlign.center, maxLines: 2,
                style: const TextStyle(fontSize: 11, height: 1.1, fontWeight: FontWeight.w600)),
          ]),
        ),
      );
}

String? _firstText(Map<String, dynamic> data, List<String> keys) {
  for (final key in keys) {
    final value = data[key];
    if (value != null && value.toString().trim().isNotEmpty) return value.toString().trim();
  }
  return null;
}

String _greeting() {
  final hour = DateTime.now().hour;
  if (hour < 12) return 'morning';
  if (hour < 17) return 'afternoon';
  return 'evening';
}

String _weekday(int day) => const ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'][day - 1];
String _month(int month) => const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][month - 1];
