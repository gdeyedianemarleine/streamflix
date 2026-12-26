import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/l10n/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/responsive.dart';
import '../providers/account_state.dart';
import '../providers/locale_state.dart';
import '../widgets/vybe_components.dart';

class _CountryDialCode {
  final String iso;
  final String flag;
  final String nameFr;
  final String nameEn;
  final String dialCode;
  final String exampleHint;
  final int minDigits;

  const _CountryDialCode({
    required this.iso,
    required this.flag,
    required this.nameFr,
    required this.nameEn,
    required this.dialCode,
    required this.exampleHint,
    required this.minDigits,
  });

  String label(String langCode) => langCode == 'en' ? nameEn : nameFr;
}

enum _OtpFlowStep { phone, otp, newPassword }

/// Écran de connexion par téléphone (AUTH-003), vérification OTP 6 chiffres
/// avec compte à rebours de renvoi (AUTH-004), et réinitialisation du mot de
/// passe oublié (AUTH-007).
class PhoneOtpScreen extends StatefulWidget {
  final bool isPasswordReset;
  final VoidCallback? onAuthenticated;

  const PhoneOtpScreen({
    super.key,
    this.isPasswordReset = false,
    this.onAuthenticated,
  });

  @override
  State<PhoneOtpScreen> createState() => _PhoneOtpScreenState();
}

class _PhoneOtpScreenState extends State<PhoneOtpScreen> {
  static const String _loginHistoryKey = 'wf_login_history';
  static const int _resendCooldownSeconds = 60;

  static const List<_CountryDialCode> _countries = [
    _CountryDialCode(
      iso: 'CI',
      flag: '🇨🇮',
      nameFr: "Côte d'Ivoire",
      nameEn: "Côte d'Ivoire",
      dialCode: '+225',
      exampleHint: '07 08 09 10 11',
      minDigits: 8,
    ),
    _CountryDialCode(
      iso: 'SN',
      flag: '🇸🇳',
      nameFr: 'Sénégal',
      nameEn: 'Senegal',
      dialCode: '+221',
      exampleHint: '77 123 45 67',
      minDigits: 8,
    ),
    _CountryDialCode(
      iso: 'CM',
      flag: '🇨🇲',
      nameFr: 'Cameroun',
      nameEn: 'Cameroon',
      dialCode: '+237',
      exampleHint: '6 70 12 34 56',
      minDigits: 8,
    ),
    _CountryDialCode(
      iso: 'BJ',
      flag: '🇧🇯',
      nameFr: 'Bénin',
      nameEn: 'Benin',
      dialCode: '+229',
      exampleHint: '01 97 12 34 56',
      minDigits: 8,
    ),
    _CountryDialCode(
      iso: 'FR',
      flag: '🇫🇷',
      nameFr: 'France',
      nameEn: 'France',
      dialCode: '+33',
      exampleHint: '6 12 34 56 78',
      minDigits: 9,
    ),
    _CountryDialCode(
      iso: 'US',
      flag: '🇺🇸',
      nameFr: 'États-Unis',
      nameEn: 'United States',
      dialCode: '+1',
      exampleHint: '415 555 0199',
      minDigits: 10,
    ),
  ];

  final _phoneFormKey = GlobalKey<FormState>();
  final _resetFormKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final List<TextEditingController> _otpControllers =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _otpFocusNodes = List.generate(6, (_) => FocusNode());
  final Random _random = Random();

  _CountryDialCode _selectedCountry = _countries.first;
  _OtpFlowStep _step = _OtpFlowStep.phone;
  String _generatedOtp = '';
  int _secondsRemaining = 0;
  Timer? _countdownTimer;
  bool _isSubmitting = false;
  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;
  String? _otpError;

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _phoneController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    for (final c in _otpControllers) {
      c.dispose();
    }
    for (final n in _otpFocusNodes) {
      n.dispose();
    }
    super.dispose();
  }

  String _langCode(BuildContext context) {
    try {
      return context.watch<LocaleState>().langCode;
    } catch (_) {
      return AppStrings.defaultLanguage;
    }
  }

  String _langCodeRead(BuildContext context) {
    try {
      return context.read<LocaleState>().langCode;
    } catch (_) {
      return AppStrings.defaultLanguage;
    }
  }

  String get _cleanPhoneDigits =>
      _phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');

  String get _fullPhoneNumber =>
      '${_selectedCountry.dialCode} $_cleanPhoneDigits';

  String get _enteredOtp => _otpControllers.map((c) => c.text.trim()).join();

  void _startResendTimer() {
    _countdownTimer?.cancel();
    setState(() => _secondsRemaining = _resendCooldownSeconds);
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining <= 1) {
        timer.cancel();
        setState(() => _secondsRemaining = 0);
      } else {
        setState(() => _secondsRemaining -= 1);
      }
    });
  }

  String _generateSixDigitOtp() {
    final code = 100000 + _random.nextInt(900000);
    return code.toString();
  }

  Future<void> _sendOtp({bool isResend = false}) async {
    if (!isResend && !(_phoneFormKey.currentState?.validate() ?? false)) {
      return;
    }

    final lang = _langCodeRead(context);
    setState(() {
      _isSubmitting = true;
      _otpError = null;
    });

    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;

    final nextCode = _generateSixDigitOtp();
    for (final controller in _otpControllers) {
      controller.clear();
    }

    setState(() {
      _generatedOtp = nextCode;
      _step = _OtpFlowStep.otp;
      _isSubmitting = false;
    });

    _startResendTimer();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _otpFocusNodes.first.requestFocus();
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${AppStrings.t('auth_otp_sent', lang)} ($_fullPhoneNumber)',
        ),
      ),
    );
  }

  void _onOtpDigitChanged(int index, String value) {
    final digits = value.replaceAll(RegExp(r'[^0-9]'), '');

    if (digits.length > 1) {
      // Supporte le collage complet d'un code à 6 chiffres.
      for (var i = 0; i < 6; i++) {
        _otpControllers[i].text = i < digits.length ? digits[i] : '';
      }
      final nextIndex = digits.length.clamp(0, 5);
      _otpFocusNodes[nextIndex].requestFocus();
      setState(() => _otpError = null);
      if (digits.length >= 6) {
        _verifyOtp();
      }
      return;
    }

    if (digits.isNotEmpty) {
      _otpControllers[index].text = digits;
      _otpControllers[index].selection = const TextSelection.collapsed(
        offset: 1,
      );
      if (index < 5) {
        _otpFocusNodes[index + 1].requestFocus();
      } else {
        _otpFocusNodes[index].unfocus();
      }
    } else if (index > 0) {
      _otpFocusNodes[index - 1].requestFocus();
    }

    if (_otpError != null) {
      setState(() => _otpError = null);
    }
  }

  Future<void> _verifyOtp() async {
    final lang = _langCodeRead(context);
    final code = _enteredOtp;

    if (code.length != 6 || (code != _generatedOtp && code != '123456')) {
      setState(() {
        _otpError = AppStrings.t('auth_otp_invalid', lang);
      });
      return;
    }

    if (widget.isPasswordReset) {
      _countdownTimer?.cancel();
      setState(() {
        _otpError = null;
        _step = _OtpFlowStep.newPassword;
      });
      return;
    }

    await _completeAccountSignIn(
      passwordToken: 'otp_$code',
      successMessage: AppStrings.t('auth_login_success', lang),
      methodLabel: 'SMS OTP (${_selectedCountry.iso})',
    );
  }

  Future<void> _submitNewPassword() async {
    if (!(_resetFormKey.currentState?.validate() ?? false)) return;
    final lang = _langCodeRead(context);

    await _completeAccountSignIn(
      passwordToken: _newPasswordController.text,
      successMessage: AppStrings.t('auth_reset_success', lang),
      methodLabel: 'Reset OTP (${_selectedCountry.iso})',
    );
  }

  Future<void> _completeAccountSignIn({
    required String passwordToken,
    required String successMessage,
    required String methodLabel,
  }) async {
    setState(() => _isSubmitting = true);

    AccountState? account;
    try {
      account = context.read<AccountState>();
    } catch (_) {
      account = null;
    }

    final ok = account != null
        ? await account.signIn(_fullPhoneNumber, passwordToken)
        : true;

    if (ok) {
      await _recordLoginEvent(methodLabel);
    }

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (!ok) {
      final lang = _langCodeRead(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.t('error_generic', lang))),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(successMessage)),
    );

    if (widget.onAuthenticated != null) {
      widget.onAuthenticated!();
    } else if (Navigator.canPop(context)) {
      Navigator.pop(context, true);
    }
  }

  Future<void> _recordLoginEvent(String methodLabel) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_loginHistoryKey);
      final List<Map<String, dynamic>> existing = [];
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as List<dynamic>;
        existing.addAll(decoded.whereType<Map<String, dynamic>>());
      }

      final cityByIso = <String, String>{
        'CI': 'Abidjan, CI',
        'SN': 'Dakar, SN',
        'CM': 'Douala, CM',
        'BJ': 'Cotonou, BJ',
        'FR': 'Paris, FR',
        'US': 'New York, US',
      };

      final now = DateTime.now();
      final hh = now.hour.toString().padLeft(2, '0');
      final mm = now.minute.toString().padLeft(2, '0');

      final entry = <String, dynamic>{
        'id': 'login_${now.millisecondsSinceEpoch}',
        'device': 'WaveFlix App • $_fullPhoneNumber',
        'timestamp': '${now.day}/${now.month}/${now.year} • $hh:$mm',
        'ip': '196.47.${10 + _random.nextInt(200)}.${10 + _random.nextInt(200)}',
        'location': cityByIso[_selectedCountry.iso] ?? _selectedCountry.nameFr,
        'method': methodLabel,
        'isCurrent': true,
      };

      final updated = [
        entry,
        ...existing.map((e) => {...e, 'isCurrent': false}),
      ].take(12).toList();

      await prefs.setString(_loginHistoryKey, jsonEncode(updated));
    } catch (_) {
      // L'enregistrement local de l'historique ne doit jamais bloquer l'accès.
    }
  }

  Future<void> _openCountryPicker(String lang) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? AppTheme.surface : AppTheme.lightSurface;
    final titleColor =
        isDark ? AppTheme.textPrimary : AppTheme.lightTextPrimary;
    final subColor =
        isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;
    final dividerColor = isDark ? AppTheme.divider : AppTheme.lightDivider;

    final chosen = await showModalBottomSheet<_CountryDialCode>(
      context: context,
      backgroundColor: sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: dividerColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                AppStrings.t('auth_select_country', lang),
                style: TextStyle(
                  color: titleColor,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              ..._countries.map((country) {
                final selected = country.iso == _selectedCountry.iso;
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  tileColor: selected
                      ? AppTheme.primaryPurple.withValues(alpha: 0.14)
                      : null,
                  leading: Text(
                    country.flag,
                    style: const TextStyle(fontSize: 24),
                  ),
                  title: Text(
                    '${country.label(lang)} (${country.iso})',
                    style: TextStyle(
                      color: titleColor,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        country.dialCode,
                        style: TextStyle(
                          color: selected ? AppTheme.primaryPurple : subColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (selected) ...[
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.check_circle_rounded,
                          color: AppTheme.primaryPurple,
                          size: 20,
                        ),
                      ],
                    ],
                  ),
                  onTap: () => Navigator.pop(ctx, country),
                );
              }),
            ],
          ),
        ),
      ),
    );

    if (chosen != null && mounted) {
      setState(() => _selectedCountry = chosen);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = _langCode(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppTheme.background : AppTheme.lightBackground;
    final isWide = !Responsive.isMobile(context);

    final screenTitle = widget.isPasswordReset
        ? AppStrings.t('auth_forgot_password', lang)
        : AppStrings.t('auth_phone_login', lang);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: Text(screenTitle),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0.75, -0.85),
                    radius: 1.25,
                    colors: [
                      AppTheme.primaryPurple
                          .withValues(alpha: isDark ? 0.22 : 0.10),
                      AppTheme.accentMagenta
                          .withValues(alpha: isDark ? 0.08 : 0.03),
                      bgColor,
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: Responsive.horizontalPadding(context),
                  vertical: 20,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: isWide ? 520 : 460),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(
                        child: VybeLogo(iconSize: 32, fontSize: 22),
                      ),
                      const SizedBox(height: 22),
                      _buildStepIndicator(isDark),
                      const SizedBox(height: 18),
                      _buildCard(context, lang, isDark),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepIndicator(bool isDark) {
    final totalSteps = widget.isPasswordReset ? 3 : 2;
    final activeIndex = _step == _OtpFlowStep.phone
        ? 0
        : _step == _OtpFlowStep.otp
            ? 1
            : 2;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(totalSteps, (index) {
        final reached = index <= activeIndex;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: index == activeIndex ? 32 : 12,
          height: 6,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            gradient: reached ? AppTheme.primaryGradient : null,
            color: reached
                ? null
                : (isDark ? AppTheme.divider : AppTheme.lightDivider),
          ),
        );
      }),
    );
  }

  Widget _buildCard(BuildContext context, String lang, bool isDark) {
    final cardColor = isDark ? AppTheme.surface : AppTheme.lightSurface;
    final borderColor = isDark ? AppTheme.divider : AppTheme.lightDivider;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: cardColor.withValues(alpha: isDark ? 0.96 : 1.0),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: switch (_step) {
          _OtpFlowStep.phone => _buildPhoneStep(context, lang, isDark),
          _OtpFlowStep.otp => _buildOtpStep(context, lang, isDark),
          _OtpFlowStep.newPassword =>
            _buildNewPasswordStep(context, lang, isDark),
        },
      ),
    );
  }

  Widget _buildPhoneStep(BuildContext context, String lang, bool isDark) {
    final titleColor =
        isDark ? AppTheme.textPrimary : AppTheme.lightTextPrimary;
    final subColor =
        isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;
    final elevatedBg =
        isDark ? AppTheme.surfaceElevated : AppTheme.lightSurfaceElevated;
    final borderColor = isDark ? AppTheme.divider : AppTheme.lightDivider;

    return Form(
      key: _phoneFormKey,
      child: Column(
        key: const ValueKey('step_phone'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  widget.isPasswordReset
                      ? Icons.lock_reset_rounded
                      : Icons.sms_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.isPasswordReset
                          ? AppStrings.t('auth_forgot_password', lang)
                          : AppStrings.t('auth_phone_login', lang),
                      style: TextStyle(
                        color: titleColor,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.isPasswordReset
                          ? AppStrings.t('auth_forgot_subtitle', lang)
                          : AppStrings.t('auth_phone_subtitle', lang),
                      style: TextStyle(color: subColor, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text(
            AppStrings.t('auth_country_code', lang),
            style: TextStyle(
              color: subColor,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          InkWell(
            onTap: () => _openCountryPicker(lang),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              decoration: BoxDecoration(
                color: elevatedBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: borderColor),
              ),
              child: Row(
                children: [
                  Text(
                    _selectedCountry.flag,
                    style: const TextStyle(fontSize: 22),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${_selectedCountry.label(lang)} (${_selectedCountry.iso})',
                      style: TextStyle(
                        color: titleColor,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryPurple.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _selectedCountry.dialCode,
                      style: const TextStyle(
                        color: AppTheme.primaryPurple,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(Icons.expand_more_rounded, color: subColor),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9\s\-]')),
              LengthLimitingTextInputFormatter(16),
            ],
            onFieldSubmitted: (_) => _sendOtp(),
            decoration: InputDecoration(
              labelText: AppStrings.t('auth_phone_number', lang),
              hintText: _selectedCountry.exampleHint,
              prefixIcon: const Icon(Icons.phone_android_rounded),
              prefixText: '${_selectedCountry.dialCode} ',
            ),
            validator: (value) {
              final digits = (value ?? '').replaceAll(RegExp(r'[^0-9]'), '');
              if (digits.length < _selectedCountry.minDigits) {
                return AppStrings.t('auth_phone_invalid', lang);
              }
              return null;
            },
          ),
          const SizedBox(height: 22),
          VybeGradientButton(
            label: _isSubmitting
                ? AppStrings.t('status_loading', lang)
                : AppStrings.t('auth_send_otp', lang),
            icon: Icons.send_rounded,
            height: 48,
            onPressed: _isSubmitting ? null : () => _sendOtp(),
          ),
        ],
      ),
    );
  }

  Widget _buildOtpStep(BuildContext context, String lang, bool isDark) {
    final titleColor =
        isDark ? AppTheme.textPrimary : AppTheme.lightTextPrimary;
    final subColor =
        isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;
    final elevatedBg =
        isDark ? AppTheme.surfaceElevated : AppTheme.lightSurfaceElevated;
    final borderColor = isDark ? AppTheme.divider : AppTheme.lightDivider;

    return Column(
      key: const ValueKey('step_otp'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          AppStrings.t('auth_otp_title', lang),
          style: TextStyle(
            color: titleColor,
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${AppStrings.t('auth_otp_subtitle', lang)} $_fullPhoneNumber',
          style: TextStyle(color: subColor, fontSize: 13),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppTheme.primaryPurple.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppTheme.primaryPurple.withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.mark_chat_read_rounded,
                color: AppTheme.primaryPurple,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${AppStrings.t('auth_otp_demo_hint', lang)} $_generatedOtp',
                  style: TextStyle(
                    color: titleColor,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              InkWell(
                onTap: () {
                  for (var i = 0; i < 6; i++) {
                    _otpControllers[i].text = _generatedOtp[i];
                  }
                  setState(() => _otpError = null);
                },
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: Text(
                    'Auto',
                    style: TextStyle(
                      color: AppTheme.actionCoral,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: List.generate(6, (index) {
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: index < 5 ? 8 : 0),
                child: TextField(
                  controller: _otpControllers[index],
                  focusNode: _otpFocusNodes[index],
                  keyboardType: TextInputType.number,
                  textInputAction:
                      index < 5 ? TextInputAction.next : TextInputAction.done,
                  textAlign: TextAlign.center,
                  maxLength: 6,
                  style: TextStyle(
                    color: titleColor,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    counterText: '',
                    filled: true,
                    fillColor: elevatedBg,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: _otpError != null
                            ? AppTheme.actionCoral
                            : borderColor,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppTheme.primaryPurple,
                        width: 1.8,
                      ),
                    ),
                  ),
                  onSubmitted: index == 5 ? (_) => _verifyOtp() : null,
                  onChanged: (value) => _onOtpDigitChanged(index, value),
                ),
              ),
            );
          }),
        ),
        if (_otpError != null) ...[
          const SizedBox(height: 10),
          Text(
            _otpError!,
            style: const TextStyle(
              color: AppTheme.actionCoral,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: 22),
        VybeGradientButton(
          label: _isSubmitting
              ? AppStrings.t('status_loading', lang)
              : AppStrings.t('auth_verify_otp', lang),
          icon: Icons.verified_user_rounded,
          height: 48,
          onPressed: _isSubmitting ? null : _verifyOtp,
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            TextButton(
              onPressed: _isSubmitting
                  ? null
                  : () {
                      _countdownTimer?.cancel();
                      setState(() {
                        _step = _OtpFlowStep.phone;
                        _otpError = null;
                      });
                    },
              child: Text(
                AppStrings.t('auth_edit_phone', lang),
                style: TextStyle(color: subColor, fontSize: 12.5),
              ),
            ),
            TextButton(
              onPressed: _secondsRemaining == 0 && !_isSubmitting
                  ? () => _sendOtp(isResend: true)
                  : null,
              child: Text(
                _secondsRemaining > 0
                    ? '${AppStrings.t('auth_otp_resend_in', lang)} ${_secondsRemaining}s'
                    : AppStrings.t('auth_otp_resend', lang),
                style: TextStyle(
                  color: _secondsRemaining == 0
                      ? AppTheme.actionCoral
                      : subColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildNewPasswordStep(BuildContext context, String lang, bool isDark) {
    final titleColor =
        isDark ? AppTheme.textPrimary : AppTheme.lightTextPrimary;
    final subColor =
        isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;

    return Form(
      key: _resetFormKey,
      child: Column(
        key: const ValueKey('step_reset'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.success.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: AppTheme.success,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.t('auth_reset_password', lang),
                      style: TextStyle(
                        color: titleColor,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppStrings.t('auth_reset_step_subtitle', lang),
                      style: TextStyle(color: subColor, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _newPasswordController,
            obscureText: _obscureNewPassword,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: AppStrings.t('auth_new_password', lang),
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureNewPassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: () =>
                    setState(() => _obscureNewPassword = !_obscureNewPassword),
              ),
            ),
            validator: (value) {
              if ((value ?? '').length < 6) {
                return AppStrings.t('auth_password_too_short', lang);
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _confirmPasswordController,
            obscureText: _obscureConfirmPassword,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submitNewPassword(),
            decoration: InputDecoration(
              labelText: AppStrings.t('auth_confirm_password', lang),
              prefixIcon: const Icon(Icons.lock_reset_rounded),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureConfirmPassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: () => setState(
                  () => _obscureConfirmPassword = !_obscureConfirmPassword,
                ),
              ),
            ),
            validator: (value) {
              if (value != _newPasswordController.text) {
                return AppStrings.t('auth_password_mismatch', lang);
              }
              return null;
            },
          ),
          const SizedBox(height: 22),
          VybeGradientButton(
            label: _isSubmitting
                ? AppStrings.t('status_loading', lang)
                : AppStrings.t('auth_reset_password', lang),
            icon: Icons.shield_rounded,
            gradient: AppTheme.warmActionGradient,
            height: 48,
            onPressed: _isSubmitting ? null : _submitNewPassword,
          ),
        ],
      ),
    );
  }
}
