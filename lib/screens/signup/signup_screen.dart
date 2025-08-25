import 'package:flutter/material.dart';
import '../../widgets/custom_text_field.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../widgets/custom_button.dart';
import '../../constants/app_colors.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../widgets/custom_animation.dart';
import '../../widgets/custom_popup.dart';
import '../../services/auth_service.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  int step = 0;
  bool _isLoading = false;
  final nameController = TextEditingController();
  final mobileController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  final cnicController = TextEditingController();
  final addressController = TextEditingController();

  // FocusNodes for each field
  final nameFocus = FocusNode();
  final mobileFocus = FocusNode();
  final emailFocus = FocusNode();
  final passwordFocus = FocusNode();
  final confirmPasswordFocus = FocusNode();
  final cnicFocus = FocusNode();
  final addressFocus = FocusNode();

  bool passwordObscure = true;
  bool confirmPasswordObscure = true;

  Future<void> _handleSignup() async {
    if (!_validateAllFields()) return;

    setState(() => _isLoading = true);

    try {
      final result = await AuthService.signup(
        name: nameController.text.trim(),
        email: emailController.text.trim(),
        password: passwordController.text,
        phone: mobileController.text.trim(),
        address: addressController.text.trim(),
        cnic: cnicController.text.trim(),
      );

      if (!mounted) return;

      if (result['success'] == true) {
        _showEmailVerificationDialog(
          result['message'],
          'Account created successfully! Please verify your email before logging in.',
        );
      } else {
        final errorCode = result['error'];
        final message =
            result['message'] ?? 'Failed to create account. Please try again.';

        if (errorCode == 'email-already-in-use') {
          _showEmailExistsDialog(message);
        } else {
          CustomPopup.showError(context, 'Signup Failed', message);
        }
      }
    } catch (e) {
      if (mounted) {
        CustomPopup.showError(
          context,
          'Error',
          'An unexpected error occurred. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  bool _validateAllFields() {
    if (nameController.text.trim().isEmpty) {
      CustomPopup.showError(context, 'Validation Error', 'Name is required');
      return false;
    }
    if (mobileController.text.trim().isEmpty) {
      CustomPopup.showError(
        context,
        'Validation Error',
        'Mobile number is required',
      );
      return false;
    }
    if (!emailController.text.contains('@')) {
      CustomPopup.showError(
        context,
        'Validation Error',
        'Please enter a valid email',
      );
      return false;
    }
    if (passwordController.text.length < 6) {
      CustomPopup.showError(
        context,
        'Validation Error',
        'Password must be at least 6 characters',
      );
      return false;
    }
    if (passwordController.text != confirmPasswordController.text) {
      CustomPopup.showError(
        context,
        'Validation Error',
        'Passwords do not match',
      );
      return false;
    }
    if (cnicController.text.trim().isEmpty) {
      CustomPopup.showError(context, 'Validation Error', 'CNIC is required');
      return false;
    }
    if (addressController.text.trim().isEmpty) {
      CustomPopup.showError(context, 'Validation Error', 'Address is required');
      return false;
    }
    return true;
  }

  void _showEmailVerificationDialog(String message, String title) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.email_outlined, color: AppColors.primary),
            SizedBox(width: 8),
            Flexible(child: Text(title)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message),
            SizedBox(height: 16),
            Text(
              'Please check your email and click the verification link before logging in.',
              style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.pushReplacementNamed(context, '/login');
            },
            child: Text('OK', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              final result = await AuthService.resendEmailVerification();
              if (mounted) {
                CustomPopup.show(
                  context,
                  result['success'] ? 'Success' : 'Error',
                  result['message'],
                  result['success'] ? Icons.email : Icons.error,
                  result['success'] ? AppColors.success : AppColors.error,
                );
                if (result['success']) {
                  Future.delayed(Duration(seconds: 2), () {
                    if (mounted) {
                      Navigator.pushReplacementNamed(context, '/login');
                    }
                  });
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text('Resend Email'),
          ),
        ],
      ),
    );
  }

  void _showEmailExistsDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.person_outline, color: AppColors.primary),
            SizedBox(width: 8),
            Text('Account Already Exists'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message),
            SizedBox(height: 16),
            Text(
              'This email is already registered. Would you like to login instead?',
              style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Cancel',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.pushReplacementNamed(context, '/login');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text('Login'),
          ),
        ],
      ),
    );
  }

  List<Widget> getFields() {
    return [
      CustomTextField(
        label: 'Name',
        hint: 'Enter Name',
        controller: nameController,
        keyboardType: TextInputType.name,
        prefixIcon: Icon(
          FontAwesomeIcons.user,
          color: AppColors.textTertiary,
          size: 20,
        ),
        // FocusNode for keyboard
        key: const ValueKey('nameField'),
      ),
      CustomTextField(
        label: 'Mobile Number',
        hint: 'Enter Mobile Number',
        controller: mobileController,
        keyboardType: TextInputType.phone,
        prefixIcon: Icon(
          FontAwesomeIcons.phone,
          color: AppColors.textTertiary,
          size: 20,
        ),
        key: const ValueKey('mobileField'),
      ),
      CustomTextField(
        label: 'Email',
        hint: 'thisand@that.com',
        controller: emailController,
        keyboardType: TextInputType.emailAddress,
        prefixIcon: Icon(
          FontAwesomeIcons.envelope,
          color: AppColors.textTertiary,
          size: 20,
        ),
        key: const ValueKey('emailField'),
      ),
      CustomTextField(
        label: 'Password',
        hint: 'Enter Password',
        controller: passwordController,
        obscureText: passwordObscure,
        keyboardType: TextInputType.visiblePassword,
        prefixIcon: Icon(
          FontAwesomeIcons.lock,
          color: AppColors.textTertiary,
          size: 20,
        ),
        suffixIcon: IconButton(
          icon: Icon(
            passwordObscure ? FontAwesomeIcons.eyeSlash : FontAwesomeIcons.eye,
            color: AppColors.textTertiary,
            size: 20,
          ),
          onPressed: () {
            setState(() {
              passwordObscure = !passwordObscure;
            });
          },
        ),
        key: const ValueKey('passwordField'),
      ),
      CustomTextField(
        label: 'Confirm Password',
        hint: 'Re-enter Password',
        controller: confirmPasswordController,
        obscureText: confirmPasswordObscure,
        keyboardType: TextInputType.visiblePassword,
        prefixIcon: Icon(
          FontAwesomeIcons.lock,
          color: AppColors.textTertiary,
          size: 20,
        ),
        suffixIcon: IconButton(
          icon: Icon(
            confirmPasswordObscure
                ? FontAwesomeIcons.eyeSlash
                : FontAwesomeIcons.eye,
            color: AppColors.textTertiary,
            size: 20,
          ),
          onPressed: () {
            setState(() {
              confirmPasswordObscure = !confirmPasswordObscure;
            });
          },
        ),
        key: const ValueKey('confirmPasswordField'),
      ),
      CustomTextField(
        label: 'CNIC',
        hint: '12345-6789XXX-0',
        controller: cnicController,
        keyboardType: TextInputType.number,
        prefixIcon: Icon(
          FontAwesomeIcons.idCard,
          color: AppColors.textTertiary,
          size: 20,
        ),
        key: const ValueKey('cnicField'),
      ),
      CustomTextField(
        label: 'Address',
        hint: 'Enter Address',
        controller: addressController,
        keyboardType: TextInputType.streetAddress,
        prefixIcon: Icon(
          FontAwesomeIcons.locationDot,
          color: AppColors.textTertiary,
          size: 20,
        ),
        key: const ValueKey('addressField'),
      ),
    ];
  }
  // ...existing code...

  @override
  void dispose() {
    nameController.dispose();
    mobileController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    cnicController.dispose();
    addressController.dispose();
    nameFocus.dispose();
    mobileFocus.dispose();
    emailFocus.dispose();
    passwordFocus.dispose();
    confirmPasswordFocus.dispose();
    cnicFocus.dispose();
    addressFocus.dispose();
    super.dispose();
  }

  List<String> getFieldLabels() {
    return [
      'Name',
      'Mobile Number',
      'Email',
      'Password',
      'Confirm Password',
      'CNIC',
      'Address',
    ];
  }

  List<String> getFieldValues() {
    return [
      nameController.text,
      mobileController.text,
      emailController.text,
      passwordController.text,
      confirmPasswordController.text,
      cnicController.text,
      addressController.text,
    ];
  }

  bool validateCurrentField() {
    switch (step) {
      case 1:
        return nameController.text.trim().isNotEmpty;
      case 2:
        return mobileController.text.trim().isNotEmpty;
      case 3:
        return emailController.text.trim().isNotEmpty &&
            emailController.text.contains('@');
      case 4:
        return passwordController.text.length >= 6;
      case 5:
        return confirmPasswordController.text == passwordController.text &&
            confirmPasswordController.text.isNotEmpty;
      case 6:
        return cnicController.text.trim().isNotEmpty;
      case 7:
        return addressController.text.trim().isNotEmpty;
      default:
        return true;
    }
  }

  void nextStep() {
    if (validateCurrentField()) {
      setState(() {
        if (step < getFields().length) {
          step++;
          // Request focus for the next field
          _requestFocusForStep(step);
        }
      });
    }
  }

  void _requestFocusForStep(int step) {
    // Unfocus all first
    FocusScope.of(context).unfocus();
    switch (step) {
      case 1:
        FocusScope.of(context).requestFocus(nameFocus);
        break;
      case 2:
        FocusScope.of(context).requestFocus(mobileFocus);
        break;
      case 3:
        FocusScope.of(context).requestFocus(emailFocus);
        break;
      case 4:
        FocusScope.of(context).requestFocus(passwordFocus);
        break;
      case 5:
        FocusScope.of(context).requestFocus(confirmPasswordFocus);
        break;
      case 6:
        FocusScope.of(context).requestFocus(cnicFocus);
        break;
      case 7:
        FocusScope.of(context).requestFocus(addressFocus);
        break;
      default:
        break;
    }
  }

  void resetForm() {
    setState(() {
      step = 0;
      nameController.clear();
      mobileController.clear();
      emailController.clear();
      passwordController.clear();
      confirmPasswordController.clear();
      cnicController.clear();
      addressController.clear();
      passwordObscure = true;
      confirmPasswordObscure = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    // ignore: deprecated_member_use
    return WillPopScope(
      onWillPop: () async {
        Navigator.pushReplacementNamed(context, '/login');
        return false;
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Center(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: constraints.maxWidth > 500
                          ? constraints.maxWidth * 0.2
                          : 24.0,
                      vertical: 20,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        SvgPicture.asset(
                          'assets/images/logo.svg',
                          width: size.width * 0.60,
                          height: size.width * 0.60,
                        ),
                        Transform(
                          transform: Matrix4.translationValues(0, -50, 0),
                          child: Text(
                            'Book & Relax',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (step == 0) ...[
                          FadeSlideAnimation(
                            beginOffset: const Offset(0, 0.2),
                            child: Column(
                              children: [
                                Container(
                                  width: 80,
                                  height: 80,
                                  decoration: BoxDecoration(
                                    // ignore: deprecated_member_use
                                    color: AppColors.primary.withOpacity(0.1),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.primary,
                                      width: 2,
                                    ),
                                  ),
                                  child: Center(
                                    child: Icon(
                                      FontAwesomeIcons.userLarge,
                                      size: 40,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                CustomButton(
                                  text: 'Sign Up',
                                  onPressed: () {
                                    nextStep();
                                    _requestFocusForStep(1);
                                  },
                                ),
                              ],
                            ),
                          ),
                        ] else if (step > 0 && step <= getFields().length) ...[
                          FadeSlideAnimation(
                            beginOffset: const Offset(0, 0.2),
                            child: Focus(
                              focusNode: [
                                nameFocus,
                                mobileFocus,
                                emailFocus,
                                passwordFocus,
                                confirmPasswordFocus,
                                cnicFocus,
                                addressFocus,
                              ][step - 1],
                              child: getFields()[step - 1],
                            ),
                          ),
                          const SizedBox(height: 20),
                          CustomButton(
                            text: step == getFields().length
                                ? 'Review'
                                : 'Next',
                            onPressed: () {
                              if (step < getFields().length) {
                                nextStep();
                              } else {
                                setState(() {
                                  step++;
                                });
                              }
                            },
                            enabled: validateCurrentField(),
                          ),
                        ] else if (step > getFields().length) ...[
                          FadeSlideAnimation(
                            beginOffset: const Offset(0, 0.2),
                            child: Center(
                              child: Card(
                                elevation: 6,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                color: Colors.white,
                                child: Padding(
                                  padding: const EdgeInsets.all(24.0),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            FontAwesomeIcons.clipboardList,
                                            color: AppColors.primary,
                                            size: 22,
                                          ),
                                          const SizedBox(width: 10),
                                          const Text(
                                            'Review your details:',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 18,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 16),
                                      ...List.generate(getFields().length, (i) {
                                        return Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: 10,
                                          ),
                                          child: Row(
                                            children: [
                                              Text(
                                                '${getFieldLabels()[i]}: ',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w600,
                                                  color: AppColors.textTertiary,
                                                ),
                                              ),
                                              Expanded(
                                                child: Text(
                                                  getFieldLabels()[i] ==
                                                          'Password'
                                                      ? '*' *
                                                            getFieldValues()[i]
                                                                .length
                                                      : getFieldValues()[i],
                                                  style: const TextStyle(
                                                    color:
                                                        AppColors.textPrimary,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      }),
                                      const SizedBox(height: 24),
                                      CustomButton(
                                        text: _isLoading
                                            ? 'Creating Account...'
                                            : 'Create Account',
                                        onPressed: _isLoading
                                            ? () {}
                                            : () => _handleSignup(),
                                      ),
                                      const SizedBox(height: 12),
                                      Center(
                                        child: ElevatedButton.icon(
                                          onPressed: resetForm,
                                          icon: Icon(
                                            FontAwesomeIcons.penToSquare,
                                            color: AppColors.primary,
                                            size: 18,
                                          ),
                                          label: const Text(
                                            'Edit',
                                            style: TextStyle(
                                              color: AppColors.primary,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor:
                                                AppColors.background,
                                            foregroundColor: AppColors.primary,
                                            elevation: 0,
                                            side: const BorderSide(
                                              color: AppColors.primary,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 24,
                                              vertical: 10,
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
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
