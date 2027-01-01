import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'onboarding_screen.dart';
import '../l10n/app_language.dart';
import '../models/user_session.dart';
import '../services/account_store.dart';
import '../utils/validators.dart';
import '../widgets/ship_fields.dart';
import '../widgets/content_width.dart';
import '../widgets/language_button.dart';
import '../theme.dart';
import '../widgets/password_field.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _imoController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _shipNameController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final _shipFieldsKey = GlobalKey<ShipFieldsState>();
  bool _isLoading = false;

  /// İlk gönderimden sonra hatalar yazdıkça güncellenir.
  bool _submitted = false;

  Future<void> _register() async {
    if (_isLoading) return;
    setState(() => _submitted = true);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final imo = _imoController.text.trim();
    final session = UserSession()
      ..clear()
      ..imoNumber = imo
      ..email = _emailController.text.trim()
      ..shipName = _shipNameController.text.trim();
    _shipFieldsKey.currentState!.save();

    final created = await AccountStore.register(_passwordController.text);
    if (!created) session.clear();
    if (!mounted) return;
    setState(() => _isLoading = false);
    if (!created) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'Bu IMO numarasıyla bu cihazda zaten bir hesap var.',
              'This device already has an account with this IMO number.',
            ),
          ),
        ),
      );
      return;
    }

    TextInput.finishAutofillContext();
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => OnboardingScreen(imoNumber: imo)),
      (route) => false,
    );
  }

  @override
  void dispose() {
    _imoController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _shipNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFCAF0F8), Color(0xFFF4F9FD)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(30.0),
            child: ContentWidth(
              maxWidth: 480,
              child: AutofillGroup(
                child: Form(
                  key: _formKey,
                  autovalidateMode: _submitted
                      ? AutovalidateMode.onUserInteraction
                      : AutovalidateMode.disabled,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            icon: const Icon(
                              Icons.arrow_back_ios,
                              color: Color(0xFF023E8A),
                            ),
                            onPressed: () => Navigator.pop(context),
                            tooltip: MaterialLocalizations.of(
                              context,
                            ).backButtonTooltip,
                          ),
                          const LanguageButton(),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Text(
                        context.tr("Yeni Kayıt", "New Account"),
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF023E8A),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        context.tr(
                          "Denizcilik profesyonelleri için bilgi platformu.",
                          "An information platform for maritime professionals.",
                        ),
                        style: TextStyle(color: accentText, fontSize: 16),
                      ),
                      const SizedBox(height: 40),

                      _buildInputField(
                        controller: _imoController,
                        label: context.tr("IMO Numarası", "IMO Number"),
                        icon: Icons.badge_outlined,
                        keyboardType: TextInputType.number,
                        autofillHints: const [AutofillHints.newUsername],
                        validator: validateImo,
                      ),
                      const SizedBox(height: 15),

                      _buildInputField(
                        controller: _shipNameController,
                        label: context.tr("Gemi İsmi", "Ship Name"),
                        icon: Icons.directions_boat_outlined,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return context.tr(
                              'Gemi ismi zorunludur',
                              'Ship name is required',
                            );
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 15),

                      ShipFields(key: _shipFieldsKey),
                      const SizedBox(height: 15),

                      _buildInputField(
                        controller: _emailController,
                        label: context.tr("E-posta Adresi", "Email Address"),
                        icon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        validator: validateEmail,
                      ),
                      const SizedBox(height: 15),

                      PasswordField(
                        controller: _passwordController,
                        label: context.tr(
                          "Şifre Belirleyin",
                          "Choose a Password",
                        ),
                        isNew: true,
                        onSubmitted: _register,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return context.tr(
                              'Şifre zorunludur',
                              'Password is required',
                            );
                          }
                          if (value.length < 6) {
                            return context.tr(
                              'Şifre en az 6 karakter olmalı',
                              'Password must be at least 6 characters',
                            );
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 15),
                      Text(
                        context.tr(
                          'Hesabınız yalnızca bu cihazda saklanır. Şifreniz unutulursa sıfırlanamaz.',
                          'Your account is stored only on this device. A forgotten password cannot be reset.',
                        ),
                        textAlign: TextAlign.center,
                        style: TextStyle(color: mutedText, fontSize: 12),
                      ),
                      const SizedBox(height: 25),

                      Container(
                        width: double.infinity,
                        height: 55,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          gradient: const LinearGradient(
                            colors: [Color(0xFF0077B6), Color(0xFF023E8A)],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF023E8A).withOpacity(0.3),
                              blurRadius: 10,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            foregroundColor: Colors.white,
                            shadowColor: Colors.transparent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                          onPressed: _isLoading ? null : _register,
                          child: _isLoading
                              ? const CircularProgressIndicator(
                                  color: Colors.white,
                                )
                              : Text(
                                  context.tr("Kayıt Ol", "Sign Up"),
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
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
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    List<String>? autofillHints,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      autofillHints: autofillHints,
      textInputAction: TextInputAction.next,
      keyboardType: keyboardType,
      validator: validator,
      decoration: roundedInputDecoration(label, icon),
    );
  }
}
