import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:go_router/go_router.dart';

import '../features/auth_views.dart';
import '../features/assignment_view.dart';
import '../features/dashboard_view.dart';
import '../features/homework_view.dart';
import '../features/module_view.dart';

class AppConfig {
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://gegok12.home.arpa',
  );
  static const primaryColor = String.fromEnvironment(
    'SCHOOL_PRIMARY_COLOR',
    defaultValue: '315CE2',
  );
  static const accentColor = String.fromEnvironment(
    'SCHOOL_ACCENT_COLOR',
    defaultValue: '315CE2',
  );
  static const logoUrl = String.fromEnvironment('SCHOOL_LOGO_URL');
  static const useSampleData = bool.fromEnvironment('USE_SAMPLE_DATA');
}

const tokenStorageKey = 'teacher_access_token';
const domainStorageKey = 'school_domain';
const teacherIdStorageKey = 'teacher_id';
const deviceIdStorageKey = 'teacher_device_id';

final secureStorageProvider = Provider<FlutterSecureStorage>(
  (ref) => const FlutterSecureStorage(),
);

final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient(ref.watch(secureStorageProvider));
  ref.onDispose(client.close);
  return client;
});

class ApiClient {
  ApiClient(this._storage)
      : _dio = Dio(BaseOptions(
          baseUrl: _origin(AppConfig.apiBaseUrl),
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 25),
          sendTimeout: const Duration(seconds: 25),
          headers: const {'Accept': 'application/json'},
        )) {
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await _storage.read(key: tokenStorageKey);
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
    ));
  }

  final FlutterSecureStorage _storage;
  final Dio _dio;
  String get origin => _dio.options.baseUrl;

  static String _origin(String value) {
    var trimmed = value.trim().replaceAll(RegExp(r'/+$'), '');
    if (trimmed.isNotEmpty && !trimmed.contains('://')) {
      trimmed = 'https://$trimmed';
    }
    final uri = Uri.tryParse(trimmed);
    if (uri == null) {
      throw const FormatException('Enter a full school address, including https://.');
    }
    final scheme = uri.scheme.toLowerCase();
    if ((scheme != 'http' && scheme != 'https') || uri.host.isEmpty) {
      throw const FormatException('Enter a valid school address, including its https:// host.');
    }
    var path = uri.path;
    if (path.endsWith('/api')) path = path.substring(0, path.length - 4);
    final normalizedPath = path.replaceAll(RegExp(r'/+$'), '');
    return '${uri.replace(scheme: scheme, path: normalizedPath, query: null, fragment: null).toString()}/';
  }

  Future<void> setSchoolDomain(String domain) async {
    final normalized = _origin(domain);
    _dio.options.baseUrl = normalized;
    await _storage.write(key: domainStorageKey, value: normalized);
  }

  String _apiPath(String path) {
    final clean = path.replaceFirst(RegExp(r'^/+'), '');
    return clean.startsWith('api/') ? clean : 'api/$clean';
  }

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) async {
    final response = await _dio.get(_apiPath(path), queryParameters: query);
    return response.data;
  }

  Future<dynamic> post(String path, {Object? data}) async {
    final response = await _dio.post(_apiPath(path), data: data);
    return response.data;
  }

  void close() => _dio.close(force: true);
}

class SchoolBranding {
  const SchoolBranding({
    required this.schoolName,
    required this.logoUrl,
    required this.primary,
    required this.accent,
  });

  final String schoolName;
  final String? logoUrl;
  final Color primary;
  final Color accent;

  factory SchoolBranding.defaults() => SchoolBranding(
        schoolName: 'GeGoK12 Teacher',
        logoUrl: AppConfig.logoUrl.isEmpty ? null : AppConfig.logoUrl,
        primary: _parseColor(AppConfig.primaryColor, const Color(0xff315ce2)),
        accent: _parseColor(AppConfig.accentColor, const Color(0xff315ce2)),
      );

  SchoolBranding withSchoolData(Map<String, dynamic> data) => SchoolBranding(
        schoolName: _text(data['schoolName']) ?? schoolName,
        logoUrl: _text(data['schoolLogo']) ?? _text(data['school_logo']) ?? logoUrl,
        primary: _colorField(data['primaryColor'] ?? data['primary_color'], primary),
        accent: _colorField(data['accentColor'] ?? data['accent_color'], accent),
      );

  static String? _text(dynamic value) => value is String && value.trim().isNotEmpty ? value.trim() : null;
  static Color _colorField(dynamic value, Color fallback) =>
      value is String && value.trim().isNotEmpty ? _parseColor(value, fallback) : fallback;
}

Color _parseColor(String value, Color fallback) {
  var hex = value.trim().replaceFirst('#', '');
  if (hex.length == 6) hex = 'ff$hex';
  final parsed = int.tryParse(hex, radix: 16);
  return parsed == null ? fallback : Color(parsed);
}

class BrandingController extends Notifier<SchoolBranding> {
  @override
  SchoolBranding build() => SchoolBranding.defaults();

  void updateFromApi(Map<String, dynamic> data) {
    state = state.withSchoolData(data);
  }
}

final brandingProvider = NotifierProvider<BrandingController, SchoolBranding>(
  BrandingController.new,
);

final routerProvider = Provider<GoRouter>((ref) {
  final storage = ref.watch(secureStorageProvider);
  final api = ref.watch(apiClientProvider);
  final router = GoRouter(
    initialLocation: '/boot',
    redirect: (context, state) async {
      final path = state.uri.path;
      final domain = await storage.read(key: domainStorageKey);
      final token = await storage.read(key: tokenStorageKey);
      if (domain == null && path != '/setup' && path != '/scan-school') return '/setup';
      if (domain != null) {
        try {
          await api.setSchoolDomain(domain);
          final school = await api.get('school/info');
          if (school is Map<String, dynamic>) {
            final data = school['data'];
            ref.read(brandingProvider.notifier).updateFromApi(
              data is Map<String, dynamic> ? data : school,
            );
          }
        } on FormatException {
          await storage.delete(key: domainStorageKey);
          return '/setup';
        } on DioException {
          // A saved domain may be temporarily offline. Keep the configured fallback
          // branding and allow the login screen to show its connection error.
        }
      }
      if (token == null && (path == '/boot' || path == '/dashboard' || path.startsWith('/module/'))) {
        return '/login';
      }
      if (token != null && (path == '/boot' || path == '/login' || path == '/setup')) {
        return '/dashboard';
      }
      if (path == '/boot') return '/login';
      return null;
    },
    routes: [
      GoRoute(path: '/boot', builder: (context, state) => const BootScreen()),
      GoRoute(path: '/setup', builder: (context, state) => const SchoolSetupScreen()),
      GoRoute(path: '/scan-school', builder: (context, state) => const SchoolQrScreen()),
      GoRoute(path: '/login', builder: (context, state) => const TeacherLoginScreen()),
      GoRoute(path: '/forgot-password', builder: (context, state) => const ForgotPasswordScreen()),
      GoRoute(path: '/dashboard', builder: (context, state) => const DashboardScreen()),
      GoRoute(
        path: '/module/:slug',
        builder: (context, state) {
          final slug = state.pathParameters['slug']!;
          if (slug == 'homework') return const HomeworkScreen();
          if (slug == 'assignment') return const AssignmentScreen();
          return ModuleScreen(slug: slug);
        },
      ),
      GoRoute(
        path: '/module/:slug/create',
        builder: (context, state) {
          final slug = state.pathParameters['slug']!;
          if (slug == 'homework') return const HomeworkCreateScreen();
          if (slug == 'assignment') return const AssignmentCreateScreen();
          return CreateFlowScreen(slug: slug);
        },
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

ThemeData schoolTheme(SchoolBranding brand) {
  final scheme = ColorScheme.fromSeed(seedColor: brand.primary, brightness: Brightness.light)
      .copyWith(primary: brand.primary, secondary: brand.accent);
  return ThemeData(
    useMaterial3: false,
    colorScheme: scheme,
    primaryColor: brand.primary,
    scaffoldBackgroundColor: const Color(0xfff7f8fa),
    appBarTheme: AppBarTheme(
      backgroundColor: brand.primary,
      foregroundColor: Colors.white,
      elevation: 2,
      centerTitle: false,
      titleTextStyle: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: Colors.white),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: brand.primary,
      foregroundColor: Colors.white,
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      filled: true,
      fillColor: Colors.white,
    ),
  );
}
