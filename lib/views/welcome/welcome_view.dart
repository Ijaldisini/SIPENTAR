import 'dart:math' as math;

import 'package:flutter/material.dart';

class WelcomeView extends StatelessWidget {
  const WelcomeView({super.key});

  static const Color primaryColor = Color(0xFF6E8649);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: primaryColor,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final screenWidth = constraints.maxWidth;
          final screenHeight = constraints.maxHeight;

          final media = MediaQuery.of(context);
          final bottomInset = media.viewPadding.bottom;
          final textScale = media.textScaler.scale(1.0);

          final isTablet = screenWidth >= 600;
          final isLandscape = screenWidth > screenHeight;

          final horizontalPadding = (screenWidth * 0.058)
              .clamp(20.0, 24.0)
              .toDouble();

          final heroFontSize = (screenWidth * 0.087)
              .clamp(30.0, 36.0)
              .toDouble();

          final heroDescriptionSize = (screenWidth * 0.0365)
              .clamp(13.0, 15.0)
              .toDouble();

          final panelTitleSize = (screenWidth * 0.068)
              .clamp(25.0, 28.0)
              .toDouble();

          final panelDescriptionSize = (screenWidth * 0.034)
              .clamp(12.0, 14.0)
              .toDouble();

          final buttonHeight = (screenWidth * 0.136)
              .clamp(48.0, 56.0)
              .toDouble();

          final panelRatio = isLandscape
              ? 0.43
              : screenHeight < 700
              ? 0.36
              : 0.29;

          final extraHeight = math.max(0.0, (textScale - 1.0) * 45.0);

          final panelHeight = (screenHeight * panelRatio + extraHeight)
              .clamp(screenHeight * 0.27, screenHeight * 0.46)
              .toDouble();

          final heroBottom = panelHeight + 18;

          Widget backgroundImage() {
            return Positioned.fill(
              child: Image.asset(
                'assets/images/background_welcome_page.png',
                fit: BoxFit.cover,
                alignment: Alignment.center,
              ),
            );
          }

          Widget backgroundGradient() {
            return Positioned.fill(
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
                    stops: const [0.0, 0.65, 1.0],
                  ),
                ),
              ),
            );
          }

          Widget heroContent() {
            return Positioned(
              left: horizontalPadding,
              right: horizontalPadding,
              bottom: heroBottom,
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: isTablet ? 600 : double.infinity,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Mulai menanam,\ndari rumah.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: heroFontSize,
                          fontWeight: FontWeight.w800,
                          height: 1.10,
                          fontFamily: 'Inter',
                        ),
                      ),

                      const SizedBox(height: 12),

                      Text(
                        'Pantau tanaman, simpan catatan, dan '
                        'mulai berkebun dengan lebih mudah '
                        'setiap hari.',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.90),
                          fontSize: heroDescriptionSize,
                          fontWeight: FontWeight.w400,
                          height: 1.50,
                          fontFamily: 'Inter',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          Widget panelContent() {
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sipentar',
                      style: TextStyle(
                        color: Colors.black.withValues(alpha: 0.70),
                        fontSize: panelTitleSize,
                        fontWeight: FontWeight.w800,
                        fontFamily: 'Inter',
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      'Aplikasi mobile untuk memantau tanaman, '
                      'menyimpan catatan, dan menikmati hasil panenmu.',
                      style: TextStyle(
                        color: Colors.black.withValues(alpha: 0.70),
                        fontSize: panelDescriptionSize,
                        fontWeight: FontWeight.w400,
                        height: 1.50,
                        fontFamily: 'Inter',
                      ),
                    ),

                    const SizedBox(height: 16),

                    SizedBox(
                      width: double.infinity,
                      height: buttonHeight,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pushNamed(context, '/login');
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text(
                          'Masuk',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'Inter',
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    Text.rich(
                      TextSpan(
                        style: TextStyle(
                          color: Colors.black.withValues(alpha: 0.70),
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          height: 1.40,
                          fontFamily: 'Inter',
                        ),
                        children: const [
                          TextSpan(
                            text: 'Dengan melanjutkan, kamu menyetujui ',
                          ),
                          TextSpan(
                            text: 'Kebijakan Privasi',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          TextSpan(text: ' dan '),
                          TextSpan(
                            text: 'Syarat Layanan',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          TextSpan(text: '.'),
                        ],
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }

          Widget bottomPanel() {
            return Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                width: double.infinity,
                height: panelHeight,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(28),
                    topRight: Radius.circular(28),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      horizontalPadding,
                      20,
                      horizontalPadding,
                      math.max(12.0, bottomInset > 0 ? 8.0 : 12.0),
                    ),
                    child: panelContent(),
                  ),
                ),
              ),
            );
          }

          return Stack(
            children: [
              backgroundImage(),
              backgroundGradient(),
              heroContent(),
              bottomPanel(),
            ],
          );
        },
      ),
    );
  }
}
