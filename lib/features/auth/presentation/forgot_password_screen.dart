import 'dart:async';

import 'package:e_presensimobile/app/theme/app_dimensions.dart';
import 'package:e_presensimobile/app/theme/app_theme.dart';
import 'package:e_presensimobile/features/auth/data/password_otp_service.dart';
import 'package:e_presensimobile/features/auth/presentation/auth_validators.dart';
import 'package:e_presensimobile/shared/widgets/app_backdrop.dart';
import 'package:e_presensimobile/shared/widgets/app_page_header.dart';
import 'package:e_presensimobile/shared/widgets/button_loading_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum _Step { email, code, password }

/// "Lupa password": email → 6-digit code → new password, on one route.
///
/// Pops with the email once the password has been changed.
class ForgotPasswordScreen extends StatefulWidget {
  static const codeLength = 6;
  static const minPasswordLength = 8;

  final String initialEmail;
  final PasswordOtpService service;

  /// Clock source; injectable for tests.
  final DateTime Function() now;

  const ForgotPasswordScreen({
    super.key,
    this.initialEmail = '',
    this.service = const PasswordOtpService(),
    this.now = DateTime.now,
  });

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  static const double _maxContentWidth = 480;

  final _formKey = GlobalKey<FormState>();
  late final _emailController = TextEditingController(
    text: widget.initialEmail,
  );
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmationController = TextEditingController();

  _Step _step = _Step.email;
  bool _isBusy = false;
  bool _obscurePassword = true;
  String? _error;

  /// Shown after a code was re-sent.
  bool _resent = false;

  /// Offers a fresh start when the server refuses the new password, because
  /// the verification may have expired.
  bool _canRestart = false;

  /// Email the last code was sent to.
  String? _sentTo;
  String? _resetToken;
  Duration _expiresIn = Duration.zero;

  /// A deadline instead of a counter: the app is usually in the background
  /// while the user reads the email.
  DateTime? _resendAt;
  Timer? _ticker;

  String get _email => _emailController.text.trim();

  int get _resendSeconds {
    final resendAt = _resendAt;
    if (resendAt == null) return 0;
    final left = resendAt.difference(widget.now()).inMilliseconds;
    return left <= 0 ? 0 : (left / 1000).ceil();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _emailController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  void _startResendTimer(Duration wait) {
    _ticker?.cancel();
    _resendAt = widget.now().add(wait);
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_resendSeconds == 0) timer.cancel();
      setState(() {});
    });
  }

  void _goTo(_Step step) {
    _step = step;
    _error = null;
    _resent = false;
    _canRestart = false;
    _codeController.clear();
    _passwordController.clear();
    _confirmationController.clear();
    _obscurePassword = true;
    if (step != _Step.password) _resetToken = null;
  }

  /// Runs one server call with the busy state and error handling.
  Future<void> _run(Future<void> Function() action) async {
    if (_isBusy) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _isBusy = true;
      _error = null;
      _resent = false;
      _canRestart = false;
    });
    try {
      await action();
    } on PasswordOtpException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _canRestart = _step == _Step.password && error.isRejected;
      });
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _submit() async {
    if (_isBusy || !_formKey.currentState!.validate()) return;
    switch (_step) {
      case _Step.email:
        // Back from the code step with the same email: the code just sent is
        // still the valid one.
        if (_email == _sentTo && _resendSeconds > 0) {
          setState(() => _goTo(_Step.code));
          return;
        }
        await _run(_sendCode);
      case _Step.code:
        await _run(_verifyCode);
      case _Step.password:
        await _run(_savePassword);
    }
  }

  Future<void> _sendCode() async {
    final email = _email;
    final PasswordOtpTicket ticket;
    try {
      ticket = await widget.service.requestCode(email);
    } on PasswordOtpException catch (error) {
      final wait = error.retryAfter;
      if (mounted && error.isRateLimited && wait != null && email == _sentTo) {
        _startResendTimer(wait);
      }
      rethrow;
    }
    if (!mounted) return;
    setState(() {
      final isResend = _step == _Step.code;
      _sentTo = email;
      _expiresIn = ticket.expiresIn;
      _goTo(_Step.code);
      _resent = isResend;
      _startResendTimer(ticket.resendIn);
    });
  }

  Future<void> _verifyCode() async {
    final String token;
    try {
      token = await widget.service.verifyCode(
        email: _sentTo!,
        code: _codeController.text,
      );
    } on PasswordOtpException catch (error) {
      // A refused code is useless; let the user type a new one right away.
      if (mounted && (error.isRejected || error.isRateLimited)) {
        _codeController.clear();
      }
      rethrow;
    }
    if (!mounted) return;
    setState(() {
      _goTo(_Step.password);
      _resetToken = token;
    });
  }

  Future<void> _savePassword() async {
    final email = _sentTo!;
    await widget.service.resetPassword(
      email: email,
      resetToken: _resetToken!,
      password: _passwordController.text,
      confirmation: _confirmationController.text,
    );
    if (!mounted) return;
    TextInput.finishAutofillContext();
    Navigator.of(context).pop(email);
  }

  void _back() {
    if (_isBusy) return;
    if (_step == _Step.email) {
      Navigator.of(context).pop();
    } else {
      setState(() => _goTo(_Step.email));
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = switch (_step) {
      _Step.email => 'Lupa password',
      _Step.code => 'Masukkan kode',
      _Step.password => 'Password baru',
    };

    return PopScope<String>(
      canPop: _step == _Step.email && !_isBusy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        body: AppBackdrop(
          child: CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              AppPageHeader(
                title: title,
                leadingWidth: 56,
                leading: IconButton(
                  onPressed: _isBusy ? null : _back,
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  icon: const Icon(Icons.arrow_back),
                ),
              ),
              SliverToBoxAdapter(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: _maxContentWidth,
                    ),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.sm,
                        AppSpacing.lg,
                        AppSpacing.xxl + MediaQuery.paddingOf(context).bottom,
                      ),
                      child: Form(
                        key: _formKey,
                        child: AutofillGroup(child: _buildCard(context)),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCard(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    final description = switch (_step) {
      _Step.email =>
        'Masukkan email akun Anda. Kami akan mengirim kode 6 digit untuk '
            'mengganti password.',
      _Step.code =>
        'Jika $_sentTo terdaftar, kode 6 digit dikirim ke email itu. '
            'Kode berlaku ${_expiresIn.inMinutes} menit. '
            'Periksa juga folder spam.',
      _Step.password =>
        'Buat password baru, minimal '
            '${ForgotPasswordScreen.minPasswordLength} karakter. '
            'Setelah itu, login ulang di semua perangkat.',
    };

    return Card(
      semanticContainer: false,
      child: Padding(
        padding: AppSpacing.card,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Announced when the step changes.
            Semantics(
              container: true,
              liveRegion: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Langkah ${_step.index + 1} dari ${_Step.values.length}',
                    style: textTheme.labelMedium?.copyWith(
                      color: colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    description,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            ...switch (_step) {
              _Step.email => [_buildEmailField()],
              _Step.code => [_buildCodeField(context)],
              _Step.password => _buildPasswordFields(),
            },
            if (_error != null || _resent) ...[
              const SizedBox(height: AppSpacing.md),
              _Message(
                text: _error ?? 'Kode baru sudah dikirim. Pakai kode terbaru.',
                isError: _error != null,
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            _buildSubmitButton(),
            if (_step == _Step.code) ...[
              const SizedBox(height: AppSpacing.sm),
              _buildResendButton(),
            ],
            if (_canRestart) ...[
              const SizedBox(height: AppSpacing.sm),
              _FullWidthButton(
                child: TextButton(
                  onPressed: _isBusy ? null : _back,
                  child: const Text('Ulangi dari awal'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildEmailField() {
    return TextFormField(
      key: const ValueKey('otp-email'),
      controller: _emailController,
      readOnly: _isBusy,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.done,
      autofillHints: const [AutofillHints.username],
      autocorrect: false,
      decoration: const InputDecoration(
        labelText: 'Email',
        prefixIcon: Icon(Icons.email),
      ),
      validator: validateEmail,
      onFieldSubmitted: (_) => _submit(),
    );
  }

  /// One field instead of six boxes: paste, autofill, deletion and screen
  /// readers all work the standard way.
  Widget _buildCodeField(BuildContext context) {
    return TextFormField(
      key: const ValueKey('otp-code'),
      controller: _codeController,
      readOnly: _isBusy,
      autofocus: true,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.done,
      autofillHints: const [AutofillHints.oneTimeCode],
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(ForgotPasswordScreen.codeLength),
      ],
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
        letterSpacing: AppSpacing.sm,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      decoration: const InputDecoration(labelText: 'Kode 6 digit'),
      validator: (value) =>
          (value ?? '').length == ForgotPasswordScreen.codeLength
          ? null
          : 'Masukkan 6 digit kode dari email',
      onFieldSubmitted: (_) => _submit(),
    );
  }

  List<Widget> _buildPasswordFields() {
    return [
      TextFormField(
        key: const ValueKey('otp-password'),
        controller: _passwordController,
        readOnly: _isBusy,
        obscureText: _obscurePassword,
        textInputAction: TextInputAction.next,
        autofillHints: const [AutofillHints.newPassword],
        decoration: InputDecoration(
          labelText: 'Password baru',
          prefixIcon: const Icon(Icons.lock),
          suffixIcon: IconButton(
            tooltip: _obscurePassword
                ? 'Tampilkan password'
                : 'Sembunyikan password',
            icon: Icon(
              _obscurePassword ? Icons.visibility_off : Icons.visibility,
            ),
            onPressed: () =>
                setState(() => _obscurePassword = !_obscurePassword),
          ),
        ),
        validator: (value) {
          final password = value ?? '';
          if (password.isEmpty) return 'Password baru wajib diisi';
          if (password.length < ForgotPasswordScreen.minPasswordLength) {
            return 'Minimal ${ForgotPasswordScreen.minPasswordLength} karakter';
          }
          return null;
        },
      ),
      const SizedBox(height: AppSpacing.lg),
      TextFormField(
        key: const ValueKey('otp-confirmation'),
        controller: _confirmationController,
        readOnly: _isBusy,
        obscureText: _obscurePassword,
        textInputAction: TextInputAction.done,
        autofillHints: const [AutofillHints.newPassword],
        decoration: const InputDecoration(
          labelText: 'Ulangi password baru',
          prefixIcon: Icon(Icons.lock),
        ),
        validator: (value) {
          if ((value ?? '').isEmpty) return 'Ulangi password baru';
          if (value != _passwordController.text) return 'Password tidak sama';
          return null;
        },
        onFieldSubmitted: (_) => _submit(),
      ),
    ];
  }

  Widget _buildSubmitButton() {
    final (label, busyLabel) = switch (_step) {
      _Step.email => ('Kirim kode', 'Mengirim kode…'),
      _Step.code => ('Lanjutkan', 'Memproses…'),
      _Step.password => ('Simpan password', 'Menyimpan…'),
    };

    return _FullWidthButton(
      minHeight: AppSizes.buttonHeightLarge,
      child: FilledButton(
        onPressed: _isBusy ? null : _submit,
        style: _isBusy ? AppTheme.loadingButtonStyle : null,
        child: _isBusy
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox.square(
                    dimension: AppSizes.iconMd,
                    child: ButtonLoadingIndicator(),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(child: Text(busyLabel)),
                ],
              )
            : Text(label, textAlign: TextAlign.center),
      ),
    );
  }

  Widget _buildResendButton() {
    final seconds = _resendSeconds;
    return _FullWidthButton(
      child: TextButton(
        onPressed: _isBusy || seconds > 0 ? null : () => _run(_sendCode),
        child: Text(
          seconds > 0 ? 'Kirim ulang dalam $seconds detik' : 'Kirim ulang kode',
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

/// Full width with a minimum (not fixed) height, so labels wrap at large text
/// sizes.
class _FullWidthButton extends StatelessWidget {
  final double minHeight;
  final Widget child;

  const _FullWidthButton({
    this.minHeight = AppSizes.buttonHeight,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: double.infinity,
        minHeight: minHeight,
      ),
      child: child,
    );
  }
}

class _Message extends StatelessWidget {
  final String text;
  final bool isError;

  const _Message({required this.text, required this.isError});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final foreground = isError
        ? colorScheme.onErrorContainer
        : colorScheme.onTertiaryContainer;

    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: isError
              ? colorScheme.errorContainer
              : colorScheme.tertiaryContainer,
          borderRadius: AppRadius.control,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              isError
                  ? Icons.error_outline_rounded
                  : Icons.mark_email_read_outlined,
              size: AppSizes.iconMd,
              color: foreground,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                text,
                style: theme.textTheme.bodyMedium?.copyWith(color: foreground),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
