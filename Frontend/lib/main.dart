import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'google_sign_in_button_stub.dart'
    if (dart.library.js_interop) 'google_sign_in_button_web.dart';

part 'profile_settings_page.dart';
part 'home_dashboard_page.dart';
part 'available_tests_page.dart';
part 'study_practice_page.dart';
part 'test_history_page.dart';
part 'test_instructions_page.dart';
part 'submit_confirmation_page.dart';
part 'online_test_page.dart';
part 'results_analysis_page.dart';

const _ink = Color(0xFFF5F5F5);
const _muted = Color(0xFFA6A6A6);
const _canvas = Color(0xFF111111);
const _surface = Color(0xFF242424);
const _surfaceRaised = Color(0xFF323232);
const _line = Color(0xFF3B3B3B);
const _teal = Color(0xFFB7FF62);
const _navIndicator = Color(0xFF9FEA4F);
const _navIcon = Color(0xFF111111);
const _navIconMuted = Color(0xFF3D502E);
const _apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://online-testing-app.onrender.com',
);
const _googleWebClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
const _googleIosClientId = String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');
Future<void>? _googleSignInInitialization;

void main() {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );
  }
  runApp(const TestingApp());
}

class TestingApp extends StatelessWidget {
  const TestingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'StudySpace',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        fontFamily: 'Roboto',
        scaffoldBackgroundColor: _canvas,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _teal,
          primary: _teal,
          secondary: const Color(0xFFF05BC8),
          surface: _surface,
          brightness: Brightness.dark,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: _canvas,
          foregroundColor: _ink,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
        ),
        dividerColor: _line,
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: Colors.transparent,
          indicatorColor: _navIndicator,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
          iconTheme: WidgetStateProperty.resolveWith((states) {
            return IconThemeData(
              color: states.contains(WidgetState.selected)
                  ? _navIcon
                  : _navIconMuted,
            );
          }),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            return TextStyle(
              color: states.contains(WidgetState.selected)
                  ? _navIcon
                  : _navIconMuted,
              fontSize: 10,
              fontWeight: states.contains(WidgetState.selected)
                  ? FontWeight.w700
                  : FontWeight.w500,
            );
          }),
        ),
        textTheme: const TextTheme(
          headlineMedium: TextStyle(
            color: _ink,
            fontFamily: 'sans-serif-condensed',
            fontSize: 28,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.2,
          ),
          titleLarge: TextStyle(
            color: _ink,
            fontFamily: 'sans-serif-condensed',
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
          titleMedium: TextStyle(
            color: _ink,
            fontFamily: 'sans-serif-condensed',
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
          bodyMedium: TextStyle(color: _ink, fontSize: 14, height: 1.5),
          bodySmall: TextStyle(color: _muted, fontSize: 12, height: 1.45),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: _surface,
          hintStyle: const TextStyle(color: _muted),
          labelStyle: const TextStyle(color: _muted),
          prefixIconColor: _muted,
          suffixIconColor: _muted,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 15,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: _line),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: _line),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: _teal, width: 1.3),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: _teal,
            foregroundColor: _canvas,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            textStyle: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: _ink,
            side: const BorderSide(color: _line),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(foregroundColor: _teal),
        ),
        cardTheme: CardThemeData(
          color: _surface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: _line),
          ),
        ),
      ),
      home: const SessionGate(),
    );
  }
}

class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class Api {
  Api({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<dynamic> get(
    String path, {
    String? token,
    Map<String, String>? query,
  }) {
    return _send('GET', path, token: token, query: query);
  }

  Future<dynamic> post(
    String path, {
    String? token,
    Map<String, dynamic>? body,
  }) {
    return _send('POST', path, token: token, body: body);
  }

  Future<dynamic> patch(
    String path, {
    String? token,
    Map<String, dynamic>? body,
  }) {
    return _send('PATCH', path, token: token, body: body);
  }

  Future<dynamic> _send(
    String method,
    String path, {
    String? token,
    Map<String, String>? query,
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse('$_apiBaseUrl$path').replace(queryParameters: query);
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (token != null) headers['Authorization'] = 'Bearer $token';
    try {
      late http.Response response;
      switch (method) {
        case 'GET':
          response = await _client
              .get(uri, headers: headers)
              .timeout(const Duration(seconds: 15));
        case 'POST':
          response = await _client
              .post(
                uri,
                headers: headers,
                body: jsonEncode(body ?? const <String, dynamic>{}),
              )
              .timeout(const Duration(seconds: 15));
        case 'PATCH':
          response = await _client
              .patch(
                uri,
                headers: headers,
                body: jsonEncode(body ?? const <String, dynamic>{}),
              )
              .timeout(const Duration(seconds: 15));
      }

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          decoded['success'] != true) {
        throw ApiException(
          decoded['message']?.toString() ??
              'The request could not be completed.',
        );
      }
      return decoded['data'];
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        'The server took too long to respond. Check the API URL and connection.',
      );
    } on FormatException {
      throw const ApiException('The server returned an invalid response.');
    } on http.ClientException {
      throw const ApiException(
        'Could not reach the server. Check your connection and API address.',
      );
    }
  }
}

Map<String, dynamic> _map(dynamic value) =>
    value is Map<String, dynamic> ? value : <String, dynamic>{};

List<Map<String, dynamic>> _maps(dynamic value) {
  if (value is! List) return const [];
  return value.map(_map).toList();
}

String _shortDate(dynamic value) {
  final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
  if (date == null) return 'Date to be announced';
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${months[date.month - 1]} ${date.day}, ${date.year}';
}

String _todayLabel() {
  final now = DateTime.now();
  const weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  const months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  return '${weekdays[now.weekday - 1].toUpperCase()}, '
      '${months[now.month - 1].toUpperCase()} ${now.day}';
}

String _firstName(String name) => name.trim().split(RegExp(r'\s+')).first;

class SessionGate extends StatefulWidget {
  const SessionGate({super.key});

  @override
  State<SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<SessionGate> {
  final Api _api = Api();
  String? _token;
  Map<String, dynamic> _user = {};
  bool _checkingSession = true;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    final preferences = await SharedPreferences.getInstance();
    final token = preferences.getString('auth_token');
    if (token != null) {
      try {
        final profile = _map(await _api.get('/api/auth/profile', token: token));
        if (mounted) {
          setState(() {
            _token = token;
            _user = profile;
          });
        }
      } on ApiException {
        await preferences.remove('auth_token');
      }
    }
    if (mounted) setState(() => _checkingSession = false);
  }

  Future<void> _onAuthenticated(String token, Map<String, dynamic> user) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('auth_token', token);
    if (!mounted) return;
    setState(() {
      _token = token;
      _user = user;
    });
  }

  Future<void> _signOut() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove('auth_token');
    if (!mounted) return;
    setState(() {
      _token = null;
      _user = {};
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_checkingSession) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: _teal)),
      );
    }
    if (_token == null) {
      return AuthScreen(api: _api, onAuthenticated: _onAuthenticated);
    }
    return HomeShell(
      api: _api,
      token: _token!,
      user: _user,
      onSignOut: _signOut,
    );
  }
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    required this.api,
    required this.onAuthenticated,
    super.key,
  });

  final Api api;
  final Future<void> Function(String token, Map<String, dynamic> user)
  onAuthenticated;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _studentIdController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  StreamSubscription<GoogleSignInAuthenticationEvent>? _googleSubscription;
  bool _isRegistering = false;
  bool _isLoading = false;
  bool _googleReady = false;
  bool _handlingGoogleSignIn = false;
  bool _obscurePassword = true;
  String? _error;

  bool get _googleSignInAvailable =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  @override
  void initState() {
    super.initState();
    if (_googleSignInAvailable) unawaited(_initializeGoogleSignIn());
  }

  @override
  void dispose() {
    _googleSubscription?.cancel();
    _nameController.dispose();
    _studentIdController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _initializeGoogleSignIn() async {
    try {
      final isIos = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
      _googleSignInInitialization ??= _googleSignIn.initialize(
        clientId: kIsWeb
            ? _googleWebClientId.isEmpty
                  ? null
                  : _googleWebClientId
            : isIos
            ? _googleIosClientId.isEmpty
                  ? null
                  : _googleIosClientId
            : null,
        serverClientId: kIsWeb || _googleWebClientId.isEmpty
            ? null
            : _googleWebClientId,
      );
      await _googleSignInInitialization;
      if (!mounted) return;
      if (!_googleSignIn.supportsAuthenticate()) {
        _googleSubscription = _googleSignIn.authenticationEvents.listen(
          _handleGoogleAuthenticationEvent,
          onError: _handleGoogleAuthenticationError,
        );
      }
      setState(() => _googleReady = true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _googleReady = false;
          _error = 'Google sign-in could not be initialized. Check its setup.';
        });
      }
    }
  }

  void _handleGoogleAuthenticationEvent(GoogleSignInAuthenticationEvent event) {
    if (event is GoogleSignInAuthenticationEventSignIn) {
      unawaited(_submitGoogleAccount(event.user));
    }
  }

  void _handleGoogleAuthenticationError(Object error) {
    if (!mounted) return;
    if (error is GoogleSignInException &&
        error.code == GoogleSignInExceptionCode.canceled) {
      return;
    }
    setState(() {
      _isLoading = false;
      _error = 'Google sign-in could not be completed. Please try again.';
    });
  }

  Future<void> _signInWithGoogle() async {
    if (_isLoading || !_googleReady) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final account = await _googleSignIn.authenticate();
      await _submitGoogleAccount(account);
    } on GoogleSignInException catch (error) {
      if (mounted && error.code != GoogleSignInExceptionCode.canceled) {
        setState(() {
          _error = 'Google sign-in could not be completed. Please try again.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Google sign-in could not be completed. Please try again.';
        });
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _submitGoogleAccount(GoogleSignInAccount account) async {
    if (_handlingGoogleSignIn || !mounted) return;
    _handlingGoogleSignIn = true;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const ApiException(
          'Google did not return an ID token. Check the Google OAuth setup.',
        );
      }
      final response = _map(
        await widget.api.post('/api/auth/google', body: {'idToken': idToken}),
      );
      await widget.onAuthenticated(
        response['token'].toString(),
        _map(response['user']),
      );
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      _handlingGoogleSignIn = false;
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    final isRegistering = _isRegistering;
    try {
      final payload = <String, dynamic>{
        'email': _emailController.text.trim(),
        'password': _passwordController.text,
      };
      if (isRegistering) {
        payload
          ..['name'] = _nameController.text.trim()
          ..['studentId'] = _studentIdController.text.trim();
      }
      final response = _map(
        await widget.api.post(
          isRegistering ? '/api/auth/register' : '/api/auth/login',
          body: payload,
        ),
      );
      if (isRegistering) {
        if (mounted) {
          setState(() {
            _isRegistering = false;
            _isLoading = false;
            _passwordController.clear();
          });
          await showDialog<void>(
            context: context,
            barrierDismissible: false,
            builder: (dialogContext) => AlertDialog(
              title: const Text('Account created'),
              content: const Text(
                'Your account has been created. Please log in with the credentials you just created.',
              ),
              actions: [
                FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Continue to sign in'),
                ),
              ],
            ),
          );
        }
        return;
      }
      await widget.onAuthenticated(
        response['token'].toString(),
        _map(response['user']),
      );
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final wide = size.width > 800 && size.height > 680;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: wide
                  ? Row(
                      children: [
                        const Expanded(child: _AuthWelcome()),
                        const SizedBox(width: 56),
                        SizedBox(width: 410, child: _form()),
                      ],
                    )
                  : SingleChildScrollView(
                      child: Column(
                        children: [
                          const _AuthWelcome(compact: true),
                          const SizedBox(height: 32),
                          _form(),
                        ],
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _form() {
    return Container(
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _line),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 28,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _isRegistering ? 'Create your account' : 'Welcome back',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontSize: 23),
            ),
            const SizedBox(height: 7),
            Text(
              _isRegistering
                  ? 'Start building momentum, one test at a time.'
                  : 'Sign in to pick up where you left off.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 24),
            if (_isRegistering) ...[
              _field(
                controller: _nameController,
                label: 'Full name',
                icon: Icons.person_outline,
                validator: _required,
              ),
              const SizedBox(height: 13),
              _field(
                controller: _studentIdController,
                label: 'Student ID',
                icon: Icons.badge_outlined,
                validator: _required,
              ),
              const SizedBox(height: 13),
            ],
            _field(
              controller: _emailController,
              label: 'Email address',
              icon: Icons.mail_outline,
              keyboardType: TextInputType.emailAddress,
              validator: (value) {
                if (_required(value) != null) {
                  return 'Enter your email address.';
                }
                if (!value!.contains('@')) {
                  return 'Enter a valid email address.';
                }
                return null;
              },
            ),
            const SizedBox(height: 13),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              validator: (value) {
                if (_required(value) != null) return 'Enter your password.';
                if (_isRegistering && value!.length < 6) {
                  return 'Use at least 6 characters.';
                }
                return null;
              },
              decoration: InputDecoration(
                labelText: 'Password',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              _InlineMessage(message: _error!, isError: true),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _isLoading ? null : _submit,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(51),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
              child: _isLoading
                  ? const SizedBox(
                      width: 21,
                      height: 21,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: _canvas,
                      ),
                    )
                  : Text(_isRegistering ? 'Create account' : 'Sign in'),
            ),
            if (_googleSignInAvailable) ...[
              const SizedBox(height: 17),
              Row(
                children: [
                  const Expanded(child: Divider(color: _line)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      'OR',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  const Expanded(child: Divider(color: _line)),
                ],
              ),
              const SizedBox(height: 14),
              GoogleSignInButton(
                enabled: _googleReady && !_isLoading,
                onPressed: _signInWithGoogle,
              ),
            ],
            const SizedBox(height: 15),
            TextButton(
              onPressed: _isLoading
                  ? null
                  : () => setState(() {
                      _isRegistering = !_isRegistering;
                      _error = null;
                    }),
              child: Text(
                _isRegistering
                    ? 'Already have an account? Sign in'
                    : 'New here? Create an account',
              ),
            ),
          ],
        ),
      ),
    );
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'This field is required.' : null;

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required String? Function(String?) validator,
    TextInputType? keyboardType,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
    );
  }
}

class _AuthWelcome extends StatelessWidget {
  const _AuthWelcome({this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: compact ? double.infinity : null,
      padding: EdgeInsets.all(compact ? 20 : 44),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const _Brand(dark: true),
          SizedBox(height: compact ? 26 : 70),
          Text(
            'MAKE EVERY\nSTUDY SESSION\nCOUNT.',
            style: TextStyle(
              color: Colors.white,
              fontFamily: 'sans-serif-condensed',
              fontSize: compact ? 30 : 48,
              height: 1.1,
              fontWeight: FontWeight.w900,
              letterSpacing: .2,
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'A calmer way to prepare, practice, and see how far you’ve come.',
            style: TextStyle(
              color: Color(0xFFD8EFEE),
              fontSize: 15,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 28),
          const _WelcomePoint(
            icon: Icons.check_circle_outline,
            text: 'Keep your progress in one place',
          ),
          const SizedBox(height: 13),
          const _WelcomePoint(
            icon: Icons.timer_outlined,
            text: 'Practice at your own pace',
          ),
          if (!compact) const Spacer(),
        ],
      ),
    );
  }
}

class _WelcomePoint extends StatelessWidget {
  const _WelcomePoint({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 19, color: _teal),
        const SizedBox(width: 10),
        Text(text, style: const TextStyle(color: Colors.white, fontSize: 13)),
      ],
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand({this.dark = false});

  final bool dark;

  @override
  Widget build(BuildContext context) {
    final color = _ink;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 37,
          height: 37,
          decoration: BoxDecoration(
            color: dark ? Colors.white.withValues(alpha: .12) : _surfaceRaised,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            Icons.menu_book_rounded,
            color: _teal,
            size: 22,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          'StudySpace',
          style: TextStyle(
            color: color,
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -.4,
            fontFamily: 'sans-serif-condensed',
          ),
        ),
      ],
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({
    required this.api,
    required this.token,
    required this.user,
    required this.onSignOut,
    super.key,
  });

  final Api api;
  final String token;
  final Map<String, dynamic> user;
  final Future<void> Function() onSignOut;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;
  int _refreshSeed = 0;
  late Map<String, dynamic> _user;

  @override
  void initState() {
    super.initState();
    _user = Map<String, dynamic>.from(widget.user);
  }

  final _items = const [
    (label: 'Home', icon: Icons.grid_view_rounded),
    (label: 'Tests', icon: Icons.assignment_outlined),
    (label: 'Study Material', icon: Icons.auto_stories_outlined),
    (label: 'Results', icon: Icons.insights_outlined),
    (label: 'Profile', icon: Icons.person_outline_rounded),
  ];

  Future<void> _openExam(Map<String, dynamic> test) async {
    try {
      final instructions = _map(
        await widget.api.get(
          '/api/tests/${test['_id']}/instructions',
          token: widget.token,
        ),
      );
      if (!mounted) return;
      final action = await Navigator.of(context).push<_InstructionAction>(
        MaterialPageRoute<_InstructionAction>(
          builder: (_) => TestInstructionsScreen(test: instructions),
        ),
      );
      if (!mounted) return;
      if (action == _InstructionAction.dashboard) {
        setState(() => _selectedIndex = 0);
        return;
      }
      if (action != _InstructionAction.start) return;

      final attempt = _map(
        await widget.api.post(
          '/api/attempts/start/${test['_id']}',
          token: widget.token,
        ),
      );
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ExamScreen(
            api: widget.api,
            token: widget.token,
            attempt: attempt,
            onDashboard: () => setState(() => _selectedIndex = 0),
            onGeneratePractice: _openPracticeFromResults,
          ),
        ),
      );
      if (mounted) setState(() => _refreshSeed++);
    } on ApiException catch (error) {
      if (mounted) _showSnack(error.message);
    }
  }

  Future<void> _openPracticeSetup(List<Map<String, dynamic>> materials) async {
    final test = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute<Map<String, dynamic>>(
        builder: (_) => PracticeSetupScreen(
          api: widget.api,
          token: widget.token,
          materials: materials,
        ),
      ),
    );
    if (test != null && mounted) await _openExam(test);
  }

  void _openResult(String attemptId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ResultScreen(
          api: widget.api,
          token: widget.token,
          attemptId: attemptId,
          onDashboard: () => setState(() => _selectedIndex = 0),
          onGeneratePractice: _openPracticeFromResults,
        ),
      ),
    );
  }

  Future<void> _openPracticeFromResults() async {
    try {
      final materials = _maps(
        await widget.api.get('/api/tests/study-materials', token: widget.token),
      );
      if (mounted) await _openPracticeSetup(materials);
    } on ApiException catch (error) {
      if (mounted) _showSnack(error.message);
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final page = switch (_selectedIndex) {
      0 => DashboardScreen(
        key: ValueKey('dashboard-$_refreshSeed'),
        api: widget.api,
        token: widget.token,
        user: _user,
        onExplore: () => setState(() => _selectedIndex = 1),
        onOpenResults: () => setState(() => _selectedIndex = 3),
        onOpenStudy: () => setState(() => _selectedIndex = 2),
        onOpenTest: _openExam,
      ),
      1 => TestsScreen(
        key: ValueKey('tests-$_refreshSeed'),
        api: widget.api,
        token: widget.token,
        onOpenTest: _openExam,
        onOpenResult: _openResult,
      ),
      2 => StudyScreen(
        key: ValueKey('study-$_refreshSeed'),
        api: widget.api,
        token: widget.token,
        onGeneratePractice: _openPracticeSetup,
      ),
      3 => ResultsScreen(
        key: ValueKey('results-$_refreshSeed'),
        api: widget.api,
        token: widget.token,
        onDashboard: () => setState(() => _selectedIndex = 0),
        onGeneratePractice: _openPracticeFromResults,
      ),
      _ => ProfileScreen(
        key: ValueKey('profile-$_refreshSeed'),
        api: widget.api,
        token: widget.token,
        user: _user,
        onSignOut: widget.onSignOut,
        onUserUpdated: (user) => setState(() => _user = user),
      ),
    };

    return Scaffold(
      extendBody: !wide,
      body: SafeArea(
        bottom: wide,
        child: Row(
          children: [
            if (wide)
              _SideNavigation(
                selectedIndex: _selectedIndex,
                items: _items,
                onSelect: (index) => setState(() => _selectedIndex = index),
                user: _user,
                onSignOut: widget.onSignOut,
                onOpenProfile: () => setState(() => _selectedIndex = 4),
              ),
            Expanded(
              child: Column(
                children: [
                  _TopBar(
                    user: _user,
                    onSignOut: widget.onSignOut,
                    onRefresh: () => setState(() => _refreshSeed++),
                    onOpenProfile: () => setState(() => _selectedIndex = 4),
                  ),
                  Expanded(child: page),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: wide
          ? null
          : SafeArea(
              top: false,
              child: Container(
                margin: const EdgeInsets.fromLTRB(18, 8, 18, 10),
                decoration: BoxDecoration(
                  color: _teal,
                  borderRadius: BorderRadius.circular(34),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x55000000),
                      blurRadius: 20,
                      offset: Offset(0, 7),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(34),
                  child: NavigationBar(
                    height: 74,
                    selectedIndex: _selectedIndex,
                    onDestinationSelected: (index) =>
                        setState(() => _selectedIndex = index),
                    destinations: _items
                        .map(
                          (item) => NavigationDestination(
                            icon: Icon(item.icon),
                            label: item.label.split(' ').first,
                          ),
                        )
                        .toList(),
                  ),
                ),
              ),
            ),
    );
  }
}

class _SideNavigation extends StatelessWidget {
  const _SideNavigation({
    required this.selectedIndex,
    required this.items,
    required this.onSelect,
    required this.user,
    required this.onSignOut,
    required this.onOpenProfile,
  });

  final int selectedIndex;
  final List<({String label, IconData icon})> items;
  final ValueChanged<int> onSelect;
  final Map<String, dynamic> user;
  final Future<void> Function() onSignOut;
  final VoidCallback onOpenProfile;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 244,
      padding: const EdgeInsets.fromLTRB(19, 26, 15, 20),
      decoration: const BoxDecoration(
        color: _surface,
        border: Border(right: BorderSide(color: _line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 9, bottom: 42),
            child: _Brand(),
          ),
          const Padding(
            padding: EdgeInsets.only(left: 11, bottom: 11),
            child: Text(
              'LEARNING SPACE',
              style: TextStyle(
                color: _muted,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
              ),
            ),
          ),
          ...List.generate(items.length, (index) {
            final item = items[index];
            final selected = selectedIndex == index;
            return Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: ListTile(
                onTap: () => onSelect(index),
                selected: selected,
                selectedTileColor: _surfaceRaised,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: Icon(
                  item.icon,
                  size: 20,
                  color: selected ? _teal : _muted,
                ),
                title: Text(
                  item.label,
                  style: TextStyle(
                    color: selected ? _teal : _muted,
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                dense: true,
              ),
            );
          }),
          const Spacer(),
          const Divider(height: 24),
          ListTile(
            onTap: onOpenProfile,
            leading: CircleAvatar(
              radius: 19,
              backgroundColor: _surfaceRaised,
              child: Text(
                _initials(user['name']?.toString() ?? ''),
                style: const TextStyle(
                  color: _teal,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            title: Text(
              user['name']?.toString() ?? 'Student',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                color: _ink,
                fontWeight: FontWeight.w700,
              ),
            ),
            subtitle: Text(
              user['studentId']?.toString() ?? 'Student account',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 10, color: _muted),
            ),
            trailing: PopupMenuButton<String>(
              icon: const Icon(Icons.more_horiz, color: _muted),
              onSelected: (value) {
                if (value == 'signout') onSignOut();
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'signout', child: Text('Sign out')),
              ],
            ),
            contentPadding: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.user,
    required this.onSignOut,
    required this.onRefresh,
    required this.onOpenProfile,
  });

  final Map<String, dynamic> user;
  final Future<void> Function() onSignOut;
  final VoidCallback onRefresh;
  final VoidCallback onOpenProfile;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    return Container(
      height: 74,
      padding: EdgeInsets.symmetric(horizontal: wide ? 38 : 20),
      decoration: const BoxDecoration(color: _canvas),
      child: Row(
        children: [
          if (!wide) const _Brand(),
          if (!wide) const Spacer(),
          IconButton(
            tooltip: 'Refresh',
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh_rounded, color: _muted, size: 21),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Notification settings',
            onPressed: onOpenProfile,
            icon: const Icon(Icons.notifications_none_rounded, color: _muted),
          ),
          const SizedBox(width: 4),
          InkWell(
            onTap: onOpenProfile,
            borderRadius: BorderRadius.circular(24),
            child: CircleAvatar(
              radius: 18,
              backgroundColor: _surfaceRaised,
              child: Text(
                _initials(user['name']?.toString() ?? ''),
                style: const TextStyle(
                  color: _teal,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          if (!wide)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: _muted),
              onSelected: (value) {
                if (value == 'signout') onSignOut();
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'signout', child: Text('Sign out')),
              ],
            ),
        ],
      ),
    );
  }
}

String _initials(String value) {
  final parts = value
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty);
  return parts.take(2).map((part) => part[0].toUpperCase()).join();
}

class _PageScroll extends StatelessWidget {
  const _PageScroll({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: constraints.maxWidth < 600 ? 18 : 38,
            vertical: 28,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1080),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PageHeading extends StatelessWidget {
  const _PageHeading({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 650;
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow,
          style: const TextStyle(
            color: _teal,
            fontSize: 10,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          title.toUpperCase(),
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontSize: wide ? 27 : 23,
            height: 1.05,
          ),
        ),
        const SizedBox(height: 5),
        Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
    if (trailing == null) return heading;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(child: heading),
        if (wide) trailing!,
      ],
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    required this.subtitle,
    this.onAction,
    this.actionText,
  });

  final String title;
  final String subtitle;
  final VoidCallback? onAction;
  final String? actionText;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title.toUpperCase(),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 3),
              Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        if (onAction != null)
          TextButton(
            onPressed: onAction,
            child: Text(actionText ?? 'View all'),
          ),
      ],
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(28),
        child: CircularProgressIndicator(color: _teal),
      ),
    );
  }
}

class _PageError extends StatelessWidget {
  const _PageError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, color: _muted, size: 34),
            const SizedBox(height: 10),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 17),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(27),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          Icon(icon, color: _teal, size: 30),
          const SizedBox(height: 11),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _ink,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: _muted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _InlineMessage extends StatelessWidget {
  const _InlineMessage({required this.message, this.isError = false});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final foreground = isError ? const Color(0xFFFFA59A) : _teal;
    final background = isError
        ? const Color(0xFF3B2423)
        : const Color(0xFF252525);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isError ? Icons.error_outline : Icons.info_outline,
            size: 17,
            color: foreground,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: foreground, fontSize: 12, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

BoxDecoration _cardDecoration() => BoxDecoration(
  color: _surface,
  borderRadius: BorderRadius.circular(23),
  border: Border.all(color: _line),
);
