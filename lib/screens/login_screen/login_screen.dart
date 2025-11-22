import 'package:authentication_repository/authentication_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:formz/formz.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:scbr/screens/login_screen/bloc/login_bloc.dart';
import 'package:scbr/services/snackbar_service.dart';
import 'package:scbr/core/theme/app_colors.dart';
import 'package:url_launcher/url_launcher.dart';

// Constants
const double _inputMargin = 8;
const double _inputPadding = 8;
const double _iconSize = 22;
const _forgotUrl = "https://scootercannonball.com/forgot-password-app";

class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  static Route<void> route() {
    return MaterialPageRoute<void>(builder: (_) => const LoginPage());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false, // Add this line
      body: BlocProvider(
        create: (context) => LoginBloc(
          authenticationRepository: RepositoryProvider.of<AuthenticationRepository>(context),
        ),
        child: const _LoginForm(),
      ),
    );
  }
}

class _LoginForm extends StatelessWidget {
  const _LoginForm();

  @override
  Widget build(BuildContext context) {
    return BlocListener<LoginBloc, LoginState>(
      listener: (context, state) {
        if (state.status.isSubmissionFailure) {
          SnackBarService.showError(
            context,
            'Login failed. Please check your credentials and try again.',
          );
        }
      },
      child: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Padding(
            // Add bottom padding when keyboard is visible
            padding: EdgeInsets.fromLTRB(
              16,
              0,
              16,
              MediaQuery.of(context).viewInsets.bottom + 8,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 25),
                _buildLogo(),
                const SizedBox(height: 25),
                const Column(
                  children: [
                    _UsernameInput(),
                    _PasswordInput(),
                  ],
                ),
                _PasswordHelp(),
                const SizedBox(height: 8),
                const _LoginButton(),
                const SizedBox(height: 0),
                const _ForgotPassword(),
                const SizedBox(height: 0),
                const _AppVersion(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogo() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = MediaQuery.of(context).size.width;
        final logoWidth = screenWidth < 400 ? 165.0 : 200.0;

        return Image.asset(
          'assets/images/logo_new.png',
          width: logoWidth,
          alignment: Alignment.center,
        );
      },
    );
  }
}

class _UsernameInput extends StatefulWidget {
  const _UsernameInput();

  @override
  State<_UsernameInput> createState() => _UsernameInputState();
}

class _UsernameInputState extends State<_UsernameInput> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
    _controller.addListener(_onTextChanged);
  }

  void _onFocusChange() {
    setState(() {
      _isFocused = _focusNode.hasFocus;
    });
  }

  void _onTextChanged() {
    context.read<LoginBloc>().add(LoginUsernameChanged(_controller.text));
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _controller.removeListener(_onTextChanged);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LoginBloc, LoginState>(
      buildWhen: (previous, current) => previous.username != current.username,
      builder: (context, state) {
        return _LoginInputField(
          controller: _controller,
          focusNode: _focusNode,
          hintText: 'Email Address',
          prefixIcon: Icons.mail_outline,
          isFocused: _isFocused,
          onChanged: (username) => context.read<LoginBloc>().add(LoginUsernameChanged(username)),
          autofillHints: const [AutofillHints.username, AutofillHints.email],
        );
      },
    );
  }
}

class _PasswordInput extends StatefulWidget {
  const _PasswordInput();

  @override
  State<_PasswordInput> createState() => _PasswordInputState();
}

class _PasswordInputState extends State<_PasswordInput> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _isFocused = false;
  bool _obscureText = true;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
    _controller.addListener(_onTextChanged);
  }

  void _onFocusChange() {
    setState(() {
      _isFocused = _focusNode.hasFocus;
    });
  }

  void _onTextChanged() {
    context.read<LoginBloc>().add(LoginPasswordChanged(_controller.text));
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _controller.removeListener(_onTextChanged);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LoginBloc, LoginState>(
      buildWhen: (previous, current) => previous.password != current.password,
      builder: (context, state) {
        return _LoginInputField(
          controller: _controller,
          focusNode: _focusNode,
          hintText: 'Password',
          prefixIcon: Icons.lock_outline,
          isFocused: _isFocused,
          obscureText: _obscureText,
          onChanged: (password) => context.read<LoginBloc>().add(LoginPasswordChanged(password)),
          autofillHints: const [AutofillHints.password],
          suffixIcon: IconButton(
            icon: Icon(
              _obscureText ? Icons.visibility : Icons.visibility_off,
              color: Colors.black,
              size: _iconSize,
            ),
            onPressed: () => setState(() => _obscureText = !_obscureText),
          ),
        );
      },
    );
  }
}

class _LoginInputField extends StatelessWidget {
  const _LoginInputField({
    required this.controller,
    required this.focusNode,
    required this.hintText,
    required this.prefixIcon,
    required this.isFocused,
    required this.onChanged,
    this.obscureText = false,
    this.suffixIcon,
    this.autofillHints,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String hintText;
  final IconData prefixIcon;
  final bool isFocused;
  final Function(String) onChanged;
  final bool obscureText;
  final Widget? suffixIcon;
  final Iterable<String>? autofillHints;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: _inputMargin,
        vertical: _inputPadding,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.black),
      ),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        obscureText: obscureText,
        autocorrect: false,
        textCapitalization: TextCapitalization.none,
        autofillHints: autofillHints,
        cursorColor: Colors.black,
        style: const TextStyle(
          color: Colors.black,
          fontSize: 16,
        ),
        onChanged: onChanged,
        decoration: InputDecoration(
          prefixIcon: Icon(
            prefixIcon,
            color: Colors.black,
            size: _iconSize,
          ),
          suffixIcon: suffixIcon ??
              (controller.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(
                        Icons.clear,
                        color: Colors.black,
                        size: _iconSize,
                      ),
                      onPressed: controller.clear,
                    )
                  : null),
          hintText: isFocused ? '' : hintText,
          hintStyle: const TextStyle(
            color: Colors.black,
            fontSize: 16,
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
    );
  }
}

class _LoginButton extends StatelessWidget {
  const _LoginButton();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LoginBloc, LoginState>(
      buildWhen: (previous, current) => previous.status != current.status,
      builder: (context, state) {
        return Container(
          margin: const EdgeInsets.symmetric(
            horizontal: _inputMargin,
            vertical: _inputPadding,
          ),
          child: state.status.isSubmissionInProgress
              ? const Center(child: CircularProgressIndicator(color: AppColors.black))
              : ElevatedButton(
                  key: const Key('loginForm_continue_raisedButton'),
                  onPressed: state.status.isValidated
                      ? () {
                          context.read<LoginBloc>().add(const LoginSubmitted());
                        }
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.white,
                    foregroundColor: Colors.black,
                    minimumSize: const Size.fromHeight(50),
                    shape: RoundedRectangleBorder(
                      side: const BorderSide(color: AppColors.primaryButtonText, width: 2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Login',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.black,
                    ),
                  ),
                ),
        );
      },
    );
  }
}

class _ForgotPassword extends StatelessWidget {
  const _ForgotPassword();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: _inputMargin,
        vertical: _inputPadding,
      ),
      child: TextButton(
        onPressed: () => launchUrl(Uri.parse(_forgotUrl)),
        style: TextButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: AppColors.black,
          minimumSize: const Size.fromHeight(10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        child: const Text(
          'Forgot Password',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            fontFamily: 'Effra',
          ),
        ),
      ),
    );
  }
}

class _PasswordHelp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PackageInfo>(
      future: PackageInfo.fromPlatform(),
      builder: (context, AsyncSnapshot<PackageInfo> snapshot) => const Padding(
        padding: EdgeInsets.symmetric(horizontal: 12), // Match input padding
        child: Text(
          'Sign in using the email and password you registered with at scootercannonball.com. This is different from your Riders Forum login credentials.',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            fontFamily: 'Effra',
            color: AppColors.black,
          ),
        ),
      ),
    );
  }
}

class _AppVersion extends StatelessWidget {
  const _AppVersion();
  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PackageInfo>(
      future: PackageInfo.fromPlatform(),
      builder: (context, AsyncSnapshot<PackageInfo> snapshot) =>
          Text('Version ${snapshot.hasData ? snapshot.data!.version : "..."}',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                fontFamily: 'Effra',
                color: AppColors.black,
              )),
    );
  }
}
