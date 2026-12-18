import 'package:e_presensimobile/app/router/app_page_route.dart';
import 'package:e_presensimobile/app/router/app_router.dart';
import 'package:e_presensimobile/app/theme/app_colors.dart';
import 'package:e_presensimobile/app/theme/app_theme.dart';
import 'package:e_presensimobile/features/auth/data/auth_service.dart';
import 'package:e_presensimobile/features/auth/data/password_otp_service.dart';
import 'package:e_presensimobile/features/auth/presentation/auth_validators.dart';
import 'package:e_presensimobile/features/auth/presentation/forgot_password_screen.dart';
import 'package:e_presensimobile/shared/widgets/app_backdrop.dart';
import 'package:flutter/material.dart';

class LoginScreen extends StatefulWidget {
  final AuthService? authService;
  final PasswordOtpService passwordOtpService;
  final bool passwordOtpEnabled;

  const LoginScreen({
    super.key,
    this.authService,
    this.passwordOtpService = const PasswordOtpService(),
    this.passwordOtpEnabled = ApiConstants.passwordOtpEnabled,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  late final AuthService _authService = widget.authService ?? AuthService();

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _rememberMe = false;
  bool _emailWasEdited = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _loadRememberedEmail();
  }

  Future<void> _loadRememberedEmail() async {
    try {
      final email = await _authService.readRememberedEmail();
      if (!mounted || _emailWasEdited || email == null) return;
      setState(() {
        _emailController.text = email;
        _rememberMe = true;
      });
    } on AuthException catch (error) {
      if (mounted) _showMessage(error.message);
    }
  }

  Future<void> _login() async {
    if (_isLoading || !_formKey.currentState!.validate()) {
      return;
    }

    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final rememberEmail = _rememberMe;
    setState(() => _isLoading = true);

    try {
      final session = await _authService.login(
        email: email,
        password: password,
      );

      if (!mounted) return;

      final routeName = AppRoutes.dashboardForRole(session.user.role);
      if (routeName == null) {
        _showMessage('Role akun tidak didukung: ${session.user.role}.');
        return;
      }

      await _authService.saveSession(session);
      try {
        await _authService.saveRememberedEmail(rememberEmail ? email : null);
      } on AuthException catch (error) {
        if (mounted) _showMessage(error.message);
      }

      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(
        context,
        routeName,
        (route) => false,
        arguments: DashboardRouteArgs(user: session.user),
      );
    } on AuthException catch (error) {
      if (mounted) {
        _showMessage(error.message);
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.ink),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final screenHeight = MediaQuery.sizeOf(context).height;

    return Scaffold(
      body: AppBackdrop(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset('assets/images/logo_pertamina.png', width: 245),
                    SizedBox(height: screenHeight * 0.08),
                    Text(
                      'Selamat Datang',
                      style: textTheme.headlineLarge?.copyWith(
                        color: AppColors.ink,
                      ),
                    ),
                    SizedBox(height: screenHeight * 0.01),
                    Text(
                      'Silahkan masuk untuk melanjutkan ke aplikasi e-Presensi',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyLarge?.copyWith(
                        color: AppColors.ink,
                      ),
                    ),
                    SizedBox(height: screenHeight * 0.08),
                    TextFormField(
                      controller: _emailController,
                      readOnly: _isLoading,
                      onChanged: (_) => _emailWasEdited = true,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.username],
                      autocorrect: false,
                      decoration: const InputDecoration(
                        hintText: 'Email',
                        prefixIcon: Icon(Icons.email),
                      ),
                      validator: validateEmail,
                    ),
                    SizedBox(height: screenHeight * 0.02),
                    TextFormField(
                      controller: _passwordController,
                      readOnly: _isLoading,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.password],
                      onFieldSubmitted: (_) => _login(),
                      decoration: InputDecoration(
                        hintText: 'Password',
                        prefixIcon: const Icon(Icons.lock),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                          onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Password wajib diisi';
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: screenHeight * 0.01),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Checkbox(
                              value: _rememberMe,
                              onChanged: _isLoading
                                  ? null
                                  : (value) => setState(
                                      () => _rememberMe = value ?? false,
                                    ),
                            ),
                            Text(
                              'Ingat Saya',
                              style: textTheme.bodyMedium?.copyWith(
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        TextButton(
                          onPressed: _isLoading ? null : _openForgotPassword,
                          child: Text(
                            'Lupa Password?',
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: screenHeight * 0.05),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _login,
                        style: _isLoading ? AppTheme.loadingButtonStyle : null,
                        child: _isLoading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.whitePrimary,
                                ),
                              )
                            : Text(
                                'Login',
                                style: textTheme.titleSmall?.copyWith(
                                  color: AppColors.whitePrimary,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openForgotPassword() async {
    if (!widget.passwordOtpEnabled) {
      _showForgotPasswordUnavailable();
      return;
    }

    final email = await Navigator.of(context).push<String>(
      AppPageRoute<String>(
        builder: (_) => ForgotPasswordScreen(
          initialEmail: _emailController.text.trim(),
          service: widget.passwordOtpService,
        ),
      ),
    );
    if (email == null || !mounted) return;
    setState(() {
      _emailWasEdited = true;
      _emailController.text = email;
      _passwordController.clear();
    });
    _showMessage('Password berhasil diganti. Silakan login.');
  }

  void _showForgotPasswordUnavailable() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Lupa Password'),
        content: const Text(
          'Pemulihan password belum tersedia. Hubungi administrator.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }
}
