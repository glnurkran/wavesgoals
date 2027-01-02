import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'register_screen.dart';
import 'home_shell.dart';
import '../l10n/app_language.dart';
import '../models/user_session.dart';
import '../services/account_store.dart';
import '../services/demo_data.dart';
import '../utils/validators.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/content_width.dart';
import '../widgets/language_button.dart';
import '../theme.dart';
import '../widgets/password_field.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _imoController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>(); // Form validasyonu için anahtar
  bool _isLoading = false;

  /// İlk gönderimden sonra hatalar yazdıkça güncellenir.
  bool _submitted = false;

  Future<void> _login() async {
    if (_isLoading) return;
    setState(() => _submitted = true);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    final imo = _imoController.text.trim();
    final success = await AccountStore.login(imo, _passwordController.text);
    if (!mounted) return;
    setState(() => _isLoading = false);
    if (!success) {
      _showMessage(
        tr(
          'IMO numarası veya şifre hatalı, ya da bu cihazda hesap yok.',
          'Wrong IMO number or password, or no account on this device.',
        ),
      );
      return;
    }
    TextInput.finishAutofillContext();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => HomeShell(imoNumber: imo)),
    );
  }

  /// Hesap açmadan, kaydedilmeyen örnek bir gemiyle gezdirir.
  void _startDemo() {
    loadDemoSession();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => HomeShell(imoNumber: UserSession().imoNumber!),
      ),
    );
  }

  void _showMessage(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  /// Sunucu olmadığı için şifre sıfırlanamaz; hesap silinip yeniden açılabilir.
  Future<void> _forgotPassword() async {
    final imo = _imoController.text.trim();
    if (validateImo(imo) != null || !await AccountStore.exists(imo)) {
      if (!mounted) return;
      _showMessage(
        tr(
          'Önce bu cihazda hesabı olan bir IMO numarası girin.',
          'First enter an IMO number that has an account on this device.',
        ),
      );
      return;
    }
    if (!mounted) return;
    final confirmed = await confirmAccountDeletion(
      context,
      tr(
        'Şifreniz yalnızca bu cihazda olduğu için sıfırlanamaz. $imo hesabını, gemi bilgilerini ve geçmiş kayıtlarını silip yeniden kayıt olabilirsiniz. Bu işlem geri alınamaz.',
        'Your password exists only on this device, so it cannot be reset. You can delete account $imo with its ship details and history and sign up again. This cannot be undone.',
      ),
    );
    if (!confirmed) return;
    await AccountStore.delete(imo);
    if (!mounted) return;
    _showMessage(tr('Hesap silindi.', 'Account deleted.'));
  }

  @override
  void dispose() {
    _imoController.dispose();
    _passwordController.dispose();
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
          child: Column(
            children: [
              const Align(
                alignment: Alignment.centerRight,
                child: LanguageButton(),
              ),
              Expanded(
                child: Center(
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
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Center(
                                child: Container(
                                  padding: const EdgeInsets.all(20),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFF0077B6),
                                        Color(0xFF023E8A),
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(
                                          0xFF023E8A,
                                        ).withOpacity(0.4),
                                        blurRadius: 25,
                                        offset: const Offset(0, 10),
                                      ),
                                    ],
                                  ),
                                  child: ClipOval(
                                    child: Image.asset(
                                      'assets/images/marine_logo.jpeg',
                                      height: 80,
                                      width: 80,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 30),
                              Center(
                                child: Text(
                                  context.tr("Hoş Geldiniz", "Welcome"),
                                  style: TextStyle(
                                    fontSize: 32,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF023E8A),
                                  ),
                                ),
                              ),
                              Center(
                                child: Text(
                                  context.tr(
                                    "Gemi Yönetim Sistemi",
                                    "Vessel Management System",
                                  ),
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: accentText,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 50),

                              TextFormField(
                                controller: _imoController,
                                textInputAction: TextInputAction.next,
                                autofillHints: const [AutofillHints.username],
                                keyboardType: TextInputType.number,
                                validator: validateImo,
                                decoration: InputDecoration(
                                  labelText: context.tr(
                                    "IMO Numarası",
                                    "IMO Number",
                                  ),
                                  hintText: context.tr(
                                    "Örn: 9074729",
                                    "e.g. 9074729",
                                  ),
                                  prefixIcon: const Icon(
                                    Icons.directions_boat,
                                    color: Color(0xFF023E8A),
                                  ),
                                  filled: true,
                                  fillColor: Colors.white.withOpacity(0.9),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(20),
                                    borderSide: BorderSide.none,
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(20),
                                    borderSide: const BorderSide(
                                      color: Colors.transparent,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(20),
                                    borderSide: const BorderSide(
                                      color: Color(0xFF023E8A),
                                      width: 2,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),

                              PasswordField(
                                controller: _passwordController,
                                label: context.tr("Şifre", "Password"),
                                onSubmitted: _login,
                                validator: (value) =>
                                    value == null || value.isEmpty
                                    ? context.tr(
                                        'Şifre gereklidir',
                                        'Password is required',
                                      )
                                    : null,
                              ),
                              const SizedBox(height: 15),
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: _isLoading
                                      ? null
                                      : _forgotPassword,
                                  child: Text(
                                    context.tr(
                                      'Şifremi unuttum',
                                      'Forgot password',
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 15),

                              Container(
                                width: double.infinity,
                                height: 55,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(20),
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFF0077B6),
                                      Color(0xFF023E8A),
                                    ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(
                                        0xFF023E8A,
                                      ).withOpacity(0.3),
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
                                  onPressed: _isLoading ? null : _login,
                                  child: _isLoading
                                      ? const CircularProgressIndicator(
                                          color: Colors.white,
                                        )
                                      : Text(
                                          context.tr("Giriş Yap", "Log In"),
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                ),
                              ),

                              const SizedBox(height: 20),

                              Center(
                                child: TextButton(
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          const RegisterScreen(),
                                    ),
                                  ),
                                  child: Text.rich(
                                    TextSpan(
                                      text: context.tr(
                                        "Hesabınız yok mu? ",
                                        "No account yet? ",
                                      ),
                                      style: TextStyle(
                                        color: accentText,
                                        fontSize: 14,
                                      ),
                                      children: [
                                        TextSpan(
                                          text: context.tr(
                                            "Kayıt Ol",
                                            "Sign Up",
                                          ),
                                          style: TextStyle(
                                            color: Color(0xFF023E8A),
                                            fontWeight: FontWeight.bold,
                                            decoration:
                                                TextDecoration.underline,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Center(
                                child: OutlinedButton.icon(
                                  onPressed: _isLoading ? null : _startDemo,
                                  icon: const Icon(Icons.play_circle_outline),
                                  label: Text(
                                    context.tr(
                                      'Örnek veriyle dene',
                                      'Try with sample data',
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
            ],
          ),
        ),
      ),
    );
  }
}
