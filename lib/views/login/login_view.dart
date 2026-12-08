import 'dart:ui';

import 'package:flutter/material.dart';

import '../../controllers/auth/auth_controller.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  static const Color primaryColor = Color(0xFF6E8649);

  late final TextEditingController _usernameController;
  late final TextEditingController _passwordController;
  late final AuthController _authController;

  bool _isPasswordVisible = false;

  @override
  void initState() {
    super.initState();

    _usernameController = TextEditingController();
    _passwordController = TextEditingController();

    _authController = AuthController();
    _authController.addListener(_onControllerChanged);
  }

  void _onControllerChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _submitLogin() async {
    final success = await _authController.login(
      username: _usernameController.text,
      password: _passwordController.text,
    );

    if (!mounted) return;

    if (success) {
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/dashboard',
        (route) => false,
      );
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();

    _authController.removeListener(_onControllerChanged);
    _authController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final screenWidth = constraints.maxWidth;
          final screenHeight = constraints.maxHeight;

          final media = MediaQuery.of(context);

          final isTablet = screenWidth >= 600;
          final isLandscape = screenWidth > screenHeight;
          final keyboardOpen = media.viewInsets.bottom > 0;

          final horizontalPadding = (screenWidth * 0.058)
              .clamp(20.0, isTablet ? 32.0 : 24.0)
              .toDouble();

          final headingFontSize = (screenWidth * 0.078)
              .clamp(28.0, isTablet ? 40.0 : 36.0)
              .toDouble();

          final descriptionFontSize = (screenWidth * 0.036)
              .clamp(13.0, 15.0)
              .toDouble();

          final inputHeight = (screenWidth * 0.136)
              .clamp(52.0, 56.0)
              .toDouble();

          final buttonHeight = (screenWidth * 0.136)
              .clamp(50.0, 56.0)
              .toDouble();

          final double panelRatio;

          if (keyboardOpen) {
            panelRatio = 0.0;
          } else if (isLandscape) {
            panelRatio = 0.30;
          } else if (screenHeight < 600) {
            panelRatio = 0.35;
          } else if (screenHeight < 720) {
            panelRatio = 0.44;
          } else {
            panelRatio = 0.62;
          }

          final panelTop = screenHeight * panelRatio;
          final panelHeight = screenHeight - panelTop;

          final panelTopPadding = (screenHeight * 0.032)
              .clamp(20.0, 32.0)
              .toDouble();

          final showHero = !keyboardOpen && !isLandscape;

          return ClipRect(
            child: Stack(
              fit: StackFit.expand,
              clipBehavior: Clip.hardEdge,
              children: [
                // Slight overscan prevents a 1–2 px seam on the device edges.
                Positioned.fill(
                  child: Transform.scale(
                    scale: 1.015,
                    child: Image.asset(
                      'assets/images/background_welcome_page.png',
                      fit: BoxFit.cover,
                      alignment: Alignment.center,
                    ),
                  ),
                ),

                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.0),
                          Colors.black.withValues(alpha: 0.40),
                          Colors.black.withValues(alpha: 0.80),
                        ],
                        stops: const [0.0, 0.60, 1.0],
                      ),
                    ),
                  ),
                ),

                if (!keyboardOpen)
                  Positioned(
                    top: media.viewPadding.top + 16,
                    left: horizontalPadding,
                    right: horizontalPadding,
                    child: Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: isTablet ? 600 : double.infinity,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _buildHeaderButton(context, 'Sipentar'),
                            _buildHeaderButton(context, 'Kembali'),
                          ],
                        ),
                      ),
                    ),
                  ),

                if (showHero)
                  Positioned(
                    left: horizontalPadding,
                    right: horizontalPadding,
                    bottom: panelHeight + 24,
                    child: Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: isTablet ? 600 : double.infinity,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Masuk untuk\nmelanjutkan.',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: headingFontSize,
                                fontWeight: FontWeight.w800,
                                height: 1.10,
                                fontFamily: 'Inter',
                              ),
                            ),

                            const SizedBox(height: 8),

                            Text(
                              'Isi data berikut untuk melanjutkan aktivitas '
                              'di Sipentar.',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.90),
                                fontSize: descriptionFontSize,
                                fontWeight: FontWeight.w400,
                                height: 1.50,
                                fontFamily: 'Inter',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                Positioned(
                  top: panelTop,
                  left: -1,
                  right: -1,
                  bottom: -1,
                  child: ClipRRect(
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(28),
                      topRight: Radius.circular(28),
                    ),
                    child: ColoredBox(
                      color: Colors.white,
                      child: SafeArea(
                        top: false,
                        bottom: !keyboardOpen,
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 560),
                            child: SingleChildScrollView(
                              physics: const ClampingScrollPhysics(),
                              keyboardDismissBehavior:
                                  ScrollViewKeyboardDismissBehavior.onDrag,
                              padding: EdgeInsets.fromLTRB(
                                horizontalPadding,
                                panelTopPadding,
                                horizontalPadding,
                                24,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _buildInputField(
                                    label: 'Username',
                                    hint: 'Masukkan username',
                                    controller: _usernameController,
                                    inputHeight: inputHeight,
                                    isPassword: false,
                                  ),

                                  const SizedBox(height: 20),

                                  _buildInputField(
                                    label: 'Password',
                                    hint: 'Masukkan password',
                                    controller: _passwordController,
                                    inputHeight: inputHeight,
                                    isPassword: true,
                                  ),

                                  if (_authController.errorMessage != null) ...[
                                    const SizedBox(height: 16),

                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFFEDEA),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: const Color(0xFFE8B9B2),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.error_outline_rounded,
                                            color: Color(0xFFAE4E3D),
                                            size: 20,
                                          ),

                                          const SizedBox(width: 8),

                                          Expanded(
                                            child: Text(
                                              _authController.errorMessage!,
                                              style: const TextStyle(
                                                color: Color(0xFFAE4E3D),
                                                fontSize: 12,
                                                fontWeight: FontWeight.w500,
                                                fontFamily: 'Inter',
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],

                                  const SizedBox(height: 20),

                                  SizedBox(
                                    width: double.infinity,
                                    height: buttonHeight,
                                    child: ElevatedButton(
                                      onPressed: _authController.isLoading
                                          ? null
                                          : _submitLogin,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: primaryColor,
                                        foregroundColor: Colors.white,
                                        disabledBackgroundColor: primaryColor,
                                        disabledForegroundColor: Colors.white,
                                        elevation: 0,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                        ),
                                      ),
                                      child: _authController.isLoading
                                          ? const SizedBox(
                                              width: 22,
                                              height: 22,
                                              child: CircularProgressIndicator(
                                                color: Colors.white,
                                                strokeWidth: 2,
                                              ),
                                            )
                                          : const Text(
                                              'Login',
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w700,
                                                fontFamily: 'Inter',
                                              ),
                                            ),
                                    ),
                                  ),

                                  const SizedBox(height: 12),

                                  Center(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                      ),
                                      child: Text(
                                        'Hubungi pemilik untuk mendapat akses.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: Colors.black.withValues(
                                            alpha: 0.65,
                                          ),
                                          fontSize: 14,
                                          height: 1.4,
                                          fontWeight: FontWeight.w400,
                                          fontFamily: 'Inter',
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
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeaderButton(BuildContext context, String title) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),

            color: Colors.white.withValues(alpha: 0.12),

            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.24),
                Colors.white.withValues(alpha: 0.08),
              ],
            ),

            border: Border.all(
              color: Colors.white.withValues(alpha: 0.30),
              width: 1,
            ),

            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                Navigator.popUntil(context, (route) => route.isFirst);
              },
              borderRadius: BorderRadius.circular(999),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Text(
                  title,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: title == 'Sipentar'
                        ? FontWeight.w700
                        : FontWeight.w600,
                    fontFamily: 'Inter',
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInputField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required double inputHeight,
    bool isPassword = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.black.withValues(alpha: 0.70),
            fontSize: 14,
            fontWeight: FontWeight.w600,
            fontFamily: 'Inter',
          ),
        ),

        const SizedBox(height: 8),

        SizedBox(
          width: double.infinity,
          height: inputHeight,
          child: TextField(
            controller: controller,

            obscureText: isPassword && !_isPasswordVisible,

            textAlignVertical: TextAlignVertical.center,

            textInputAction: isPassword
                ? TextInputAction.done
                : TextInputAction.next,

            onSubmitted: isPassword ? (_) => _submitLogin() : null,

            cursorColor: primaryColor,

            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w400,
              fontFamily: 'Inter',
            ),

            decoration: InputDecoration(
              hintText: hint,

              hintStyle: TextStyle(
                color: Colors.black.withValues(alpha: 0.65),
                fontSize: 15,
                fontWeight: FontWeight.w400,
                fontFamily: 'Inter',
              ),

              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 16,
              ),

              filled: true,
              fillColor: Colors.white,

              suffixIcon: isPassword
                  ? IconButton(
                      onPressed: () {
                        setState(() {
                          _isPasswordVisible = !_isPasswordVisible;
                        });
                      },
                      icon: Icon(
                        _isPasswordVisible
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: primaryColor,
                        size: 20,
                      ),
                    )
                  : null,

              enabledBorder: OutlineInputBorder(
                borderSide: const BorderSide(color: primaryColor, width: 1),
                borderRadius: BorderRadius.circular(16),
              ),

              focusedBorder: OutlineInputBorder(
                borderSide: const BorderSide(color: primaryColor, width: 1.5),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
