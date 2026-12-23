import 'dart:convert';
import 'dart:math';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../core/app_services.dart';

Map<String, dynamic> responseData(dynamic value) {
  if (value is Map<String, dynamic>) {
    final data = value['data'];
    return data is Map<String, dynamic> ? data : value;
  }
  return <String, dynamic>{};
}

String apiError(Object error) {
  if (error is DioException) {
    final body = error.response?.data;
    if (body is Map) {
      final message = body['message'];
      if (message is String && message.isNotEmpty) return message;
      final errors = body['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final first = errors.values.first;
        if (first is List && first.isNotEmpty) return first.first.toString();
      }
    }
    if (error.response?.statusCode == 401) return 'Your login has expired. Please sign in again.';
    return error.message ?? 'Could not connect to the school server.';
  }
  return error.toString();
}

class BootScreen extends StatelessWidget {
  const BootScreen({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
}

class SchoolLogo extends ConsumerWidget {
  const SchoolLogo({super.key, this.size = 104});
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logo = ref.watch(brandingProvider).logoUrl;
    final fallback = Image.asset('assets/default_school_logo.png', fit: BoxFit.contain);
    if (logo == null || logo.isEmpty) return SizedBox(width: size, height: size, child: fallback);
    return SizedBox(
      width: size,
      height: size,
      child: Image.network(logo, fit: BoxFit.contain, errorBuilder: (_, __, ___) => fallback),
    );
  }
}

class SchoolSetupScreen extends ConsumerStatefulWidget {
  const SchoolSetupScreen({super.key});
  @override
  ConsumerState<SchoolSetupScreen> createState() => _SchoolSetupScreenState();
}

class _SchoolSetupScreenState extends ConsumerState<SchoolSetupScreen> {
  final _domain = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _domain.dispose();
    super.dispose();
  }

  Future<void> _scan() async {
    final scanned = await context.push<String>('/scan-school');
    if (scanned != null && mounted) {
      _domain.text = scanned;
      await _connect(scanned);
    }
  }

  Future<void> _openSample() async {
    final api = ref.read(apiClientProvider);
    await api.setSchoolDomain(AppConfig.apiBaseUrl);
    final storage = ref.read(secureStorageProvider);
    await storage.write(key: tokenStorageKey, value: 'sample-session');
    await storage.write(key: teacherIdStorageKey, value: '1');
    ref.read(brandingProvider.notifier).updateFromApi({'schoolName': 'Greenwood Public School'});
    if (mounted) context.go('/dashboard');
  }
  Future<void> _connect(String value) async {
    setState(() { _loading = true; _error = null; });
    try {
      final api = ref.read(apiClientProvider);
      await api.setSchoolDomain(value);
      final school = responseData(await api.get('school/info'));
      ref.read(brandingProvider.notifier).updateFromApi(school);
      final storage = ref.read(secureStorageProvider);
      await storage.delete(key: tokenStorageKey);
      await storage.delete(key: teacherIdStorageKey);
      if (mounted) context.go('/login');
    } catch (error) {
      if (mounted) setState(() => _error = apiError(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final brand = ref.watch(brandingProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Setup School Domain')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          children: [
            Center(child: SchoolLogo(size: 132)),
            const SizedBox(height: 12),
            Text(brand.schoolName, textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w600)),
            const SizedBox(height: 24),
            const Text('Connect your school', textAlign: TextAlign.center,
                style: TextStyle(fontSize: 25, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            const Text('Scan the school QR code to connect this app to your school domain.',
                textAlign: TextAlign.center, style: TextStyle(color: Colors.black54, height: 1.4)),
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: _loading ? null : _scan,
              icon: const Icon(Icons.qr_code_scanner),
              label: const Text('Scan School Domain QR'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: Row(children: [Expanded(child: Divider()), Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text('or enter domain')), Expanded(child: Divider())]),
            ),
            TextField(
              controller: _domain,
              keyboardType: TextInputType.url,
              autocorrect: false,
              decoration: const InputDecoration(labelText: 'School domain', hintText: 'https://school.example.com'),
            ),
            const SizedBox(height: 12),
            if (_error != null) Text(_error!, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 8),
            if (AppConfig.useSampleData) ...[
              const SizedBox(height: 10),
              TextButton(onPressed: _loading ? null : _openSample, child: const Text('Try sample dashboard')),
            ],
            OutlinedButton(
              onPressed: _loading ? null : () => _connect(_domain.text),
              child: _loading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Connect'),
            ),
          ],
        ),
      ),
    );
  }
}

String domainFromQr(String raw) {
  var value = raw.trim();
  try {
    final decoded = jsonDecode(value);
    if (decoded is Map && decoded['domain_name'] is String) {
      value = (decoded['domain_name'] as String).trim();
    }
  } catch (_) {}
  final uri = Uri.tryParse(value.contains('://') ? value : 'https://$value');
  if (uri == null || uri.host.isEmpty || !{'http', 'https'}.contains(uri.scheme)) {
    throw const FormatException('Invalid QR code. The school domain is missing.');
  }
  return uri.replace(path: '', query: null, fragment: null).toString().replaceAll(RegExp(r'/+$'), '');
}

class SchoolQrScreen extends StatefulWidget {
  const SchoolQrScreen({super.key});
  @override
  State<SchoolQrScreen> createState() => _SchoolQrScreenState();
}

class _SchoolQrScreenState extends State<SchoolQrScreen> {
  bool _handled = false;
  String? _error;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Scan School Domain QR')),
        body: Column(children: [
          const Padding(
            padding: EdgeInsets.all(18),
            child: Text('Position the QR code inside the frame. This connects the app to your school domain.', textAlign: TextAlign.center),
          ),
          Expanded(
            child: MobileScanner(
              onDetect: (capture) {
                if (_handled) return;
                if (capture.barcodes.isEmpty) return;
                final raw = capture.barcodes.first.rawValue;
                if (raw == null) return;
                try {
                  final domain = domainFromQr(raw);
                  _handled = true;
                  context.pop(domain);
                } on FormatException catch (error) {
                  setState(() => _error = error.message);
                }
              },
            ),
          ),
          if (_error != null) Padding(padding: const EdgeInsets.all(12), child: Text(_error!, style: const TextStyle(color: Colors.red))),
        ]),
      );
}

class TeacherLoginScreen extends ConsumerStatefulWidget {
  const TeacherLoginScreen({super.key});
  @override
  ConsumerState<TeacherLoginScreen> createState() => _TeacherLoginScreenState();
}

class _TeacherLoginScreenState extends ConsumerState<TeacherLoginScreen> {
  final _mobile = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _obscure = true;

  @override
  void dispose() { _mobile.dispose(); _password.dispose(); super.dispose(); }

  Future<String> _deviceId() async {
    final storage = ref.read(secureStorageProvider);
    var value = await storage.read(key: deviceIdStorageKey);
    if (value == null) {
      final random = Random.secure();
      value = List.generate(32, (_) => random.nextInt(16).toRadixString(16)).join();
      await storage.write(key: deviceIdStorageKey, value: value);
    }
    return value;
  }

  Future<String> _deviceName() async {
    try {
      final info = await DeviceInfoPlugin().androidInfo;
      return '${info.manufacturer} ${info.model}'.trim();
    } catch (_) { return 'Android Teacher App'; }
  }

  Future<void> _login() async {
    if (_mobile.text.trim().isEmpty || _password.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter your mobile number and password.')));
      return;
    }
    setState(() => _busy = true);
    try {
      final api = ref.read(apiClientProvider);
      final result = await api.post('teacher/login', data: {
        'email': _mobile.text.trim(),
        'password': _password.text,
        'device_id': await _deviceId(),
        'device_name': await _deviceName(),
      });
      if (result is! Map || result['token'] is! String) {
        throw Exception('The server did not return a login token.');
      }
      final storage = ref.read(secureStorageProvider);
      await storage.write(key: tokenStorageKey, value: result['token'] as String);
      if (result['id'] != null) await storage.write(key: teacherIdStorageKey, value: result['id'].toString());
      try {
        final school = responseData(await api.get('teacher/school/details'));
        ref.read(brandingProvider.notifier).updateFromApi(school);
      } catch (_) {}
      if (mounted) context.go('/dashboard');
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiError(error))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final brand = ref.watch(brandingProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Teacher Login')),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(26, 30, 26, 28), children: [
          Center(child: SchoolLogo(size: 126)),
          const SizedBox(height: 12),
          Text(brand.schoolName, textAlign: TextAlign.center, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w600)),
          const SizedBox(height: 30),
          TextField(controller: _mobile, keyboardType: TextInputType.phone, autofillHints: const [AutofillHints.username], decoration: const InputDecoration(labelText: 'Email or Mobile', prefixIcon: Icon(Icons.person_outline))),
          const SizedBox(height: 16),
          TextField(
            controller: _password,
            obscureText: _obscure,
            autofillHints: const [AutofillHints.password],
            onSubmitted: (_) => _login(),
            decoration: InputDecoration(
              labelText: 'Password', prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility), onPressed: () => setState(() => _obscure = !_obscure)),
            ),
          ),
          Align(alignment: Alignment.centerRight, child: TextButton(onPressed: () => context.push('/forgot-password'), child: const Text('Forgot Password?'))),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _busy ? null : _login,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            child: _busy ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Login'),
          ),
          const SizedBox(height: 18),
          TextButton.icon(onPressed: () => context.go('/setup'), icon: const Icon(Icons.qr_code_scanner), label: const Text('Change school domain')),
        ]),
      ),
    );
  }
}

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});
  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _mobile = TextEditingController();
  final _otp = TextEditingController();
  final _password = TextEditingController();
  int _step = 0;
  bool _busy = false;
  String? _message;

  @override
  void dispose() { _mobile.dispose(); _otp.dispose(); _password.dispose(); super.dispose(); }

  Future<void> _continue() async {
    setState(() { _busy = true; _message = null; });
    try {
      final api = ref.read(apiClientProvider);
      if (_step == 0) {
        await api.post('password/reset', data: {'mobile_no': _mobile.text.trim(), 'usergroup': 5});
        setState(() => _step = 1);
      } else if (_step == 1) {
        await api.post('password/store', data: {'mobile_no': _mobile.text.trim(), 'usergroup': 5, 'otp': _otp.text.trim(), 'password': _otp.text.trim()});
        setState(() => _step = 2);
      } else {
        await api.post('reset/change/password', data: {
          'mobile_no': _mobile.text.trim(), 'usergroup': 5,
          'oldpassword': _otp.text.trim(), 'newpassword': _password.text,
        });
        if (mounted) context.go('/login');
      }
    } catch (error) {
      setState(() => _message = apiError(error));
    } finally { if (mounted) setState(() => _busy = false); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Forgot Password')),
        body: ListView(padding: const EdgeInsets.all(24), children: [
          Text('Step ${_step + 1} of 3', style: TextStyle(color: Theme.of(context).primaryColor, fontWeight: FontWeight.w600)),
          const SizedBox(height: 18),
          if (_step == 0) TextField(controller: _mobile, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Email or mobile number')),
          if (_step == 1) ...[
            const Text('Enter the reset code sent to your registered mobile number.'),
            const SizedBox(height: 12),
            TextField(controller: _otp, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'OTP')),
          ],
          if (_step == 2) TextField(controller: _password, obscureText: true, decoration: const InputDecoration(labelText: 'New Password')),
          if (_message != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_message!, style: const TextStyle(color: Colors.red))),
          const SizedBox(height: 20),
          FilledButton(onPressed: _busy ? null : _continue, child: _busy ? const CircularProgressIndicator(color: Colors.white) : Text(_step == 2 ? 'Update Password' : 'Continue')),
        ]),
      );
}






