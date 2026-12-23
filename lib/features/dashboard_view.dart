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
  final result = await ref.watch(apiClientProvider).get('teacher/myinfo');
  if (result is Map<String, dynamic> && result['data'] is Map<String, dynamic>) {
    return result['data'] as Map<String, dynamic>;
  }
  return result is Map<String, dynamic> ? result : <String, dynamic>{};
});

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = ref.watch(brandingProvider);
    final teacher = AppConfig.useSampleData ? const AsyncData<Map<String, dynamic>>({'fullname': 'Ananya Kapoor'}) : ref.watch(teacherInfoProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Profile and account',
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              showDragHandle: true,
              builder: (context) => SafeArea(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.person_outline)),
                    title: Text(teacher.asData?.value['fullname']?.toString() ?? 'Teacher profile'),
                    subtitle: Text(brand.schoolName),
                  ),
                  ListTile(leading: const Icon(Icons.logout), title: const Text('Log out'), onTap: () async {
                    Navigator.pop(context);
                    try { await ref.read(apiClientProvider).post('teacher/logout'); } catch (_) {}
                    await ref.read(secureStorageProvider).delete(key: tokenStorageKey);
                    await ref.read(secureStorageProvider).delete(key: teacherIdStorageKey);
                    if (context.mounted) context.go('/login');
                  }),
                ]),
              ),
            ),
            icon: const CircleAvatar(
              radius: 15,
              backgroundColor: Colors.white,
              child: Icon(Icons.person_outline, color: Color(0xffb87870), size: 21),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(10, 27, 10, 22),
        children: [
          Container(
            height: 46,
            decoration: BoxDecoration(color: Colors.white, border: Border.all(color: const Color(0xffd7dbe1)), borderRadius: BorderRadius.circular(10)),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: const Row(children: [
              Icon(Icons.info_outline, size: 16, color: Color(0xff7a808a)),
              SizedBox(width: 9),
              Text('No Notices Available', style: TextStyle(color: Color(0xff727985), fontSize: 12)),
            ]),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(2, 17, 2, 8),
            child: Text('Quick Access', style: TextStyle(color: Color(0xff747b87), fontSize: 13, fontWeight: FontWeight.w600)),
          ),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: teacherModules.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 9,
              mainAxisSpacing: 9,
              childAspectRatio: 1.03,
            ),
            itemBuilder: (context, index) => _QuickAccessTile(module: teacherModules[index]),
          ),
        ],
      ),
    );
  }
}

class _QuickAccessTile extends StatelessWidget {
  const _QuickAccessTile({required this.module});
  final TeacherModule module;

  @override
  Widget build(BuildContext context) => Material(
        color: const Color(0xfff1f2f4),
        elevation: 4,
        shadowColor: Colors.black12,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => context.push('/module/${module.slug}'),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: const Color(0xffd7dced), borderRadius: BorderRadius.circular(10)),
              child: Icon(module.icon, size: 23, color: Theme.of(context).primaryColor),
            ),
            const SizedBox(height: 6),
            Text(module.label, textAlign: TextAlign.center, maxLines: 2,
                style: const TextStyle(fontSize: 11, height: 1.1, fontWeight: FontWeight.w600)),
          ]),
        ),
      );
}

