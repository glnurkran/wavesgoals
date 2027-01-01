import 'package:flutter/material.dart';
import 'onboarding_screen.dart';
import '../models/user_session.dart';
import '../utils/validators.dart';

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
  String? _selectedShipType;
  String? _selectedFuelType;

  final List<String> _shipTypes = [
    'Yük Gemisi',
    'Tanker',
    'Yolcu Gemisi',
    'Römorkör',
    'Balıkçı Gemisi',
    'Diğer',
  ];
  final List<String> _fuelTypes = ['HFO', 'MGO / MDO', 'LNG', 'Metanol'];
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  void _register() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      // Kayıt simülasyonu
      await Future.delayed(const Duration(seconds: 1));

      if (mounted) {
        setState(() => _isLoading = false);

        // Session'a kaydet
        final session = UserSession();
        session.imoNumber = _imoController.text.trim();
        session.email = _emailController.text.trim();
        session.shipName = _shipNameController.text.trim();
        session.shipType = _selectedShipType;
        session.fuelType = _selectedFuelType;

        // Kayıt başarılı, onboarding'e gönder
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (context) =>
                OnboardingScreen(imoNumber: _imoController.text.trim()),
          ),
          (route) => false,
        );
      }
    }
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
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_back_ios,
                      color: Color(0xFF023E8A),
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    "Yeni Kayıt",
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF023E8A),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "Denizcilik profesyonelleri için bilgi platformu.",
                    style: TextStyle(color: Color(0xFF0077B6), fontSize: 16),
                  ),
                  const SizedBox(height: 40),

                  _buildInputField(
                    controller: _imoController,
                    label: "IMO Numarası",
                    icon: Icons.badge_outlined,
                    keyboardType: TextInputType.number,
                    validator: validateImo,
                  ),
                  const SizedBox(height: 15),

                  _buildInputField(
                    controller: _shipNameController,
                    label: "Gemi İsmi",
                    icon: Icons.directions_boat_outlined,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Gemi ismi zorunludur';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 15),

                  _buildDropdown(
                    label: "Gemi Türü",
                    icon: Icons.category_outlined,
                    items: _shipTypes,
                    errorText: 'Lütfen gemi türünü seçiniz',
                    onChanged: (value) => _selectedShipType = value,
                  ),
                  const SizedBox(height: 15),

                  _buildDropdown(
                    label: "Yakıt Türü",
                    icon: Icons.local_gas_station_outlined,
                    items: _fuelTypes,
                    errorText: 'Lütfen yakıt türünü seçiniz',
                    onChanged: (value) => _selectedFuelType = value,
                  ),
                  const SizedBox(height: 15),

                  _buildInputField(
                    controller: _emailController,
                    label: "E-posta Adresi",
                    icon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                    validator: validateEmail,
                  ),
                  const SizedBox(height: 15),

                  _buildInputField(
                    controller: _passwordController,
                    label: "Şifre Belirleyin",
                    icon: Icons.lock_outline,
                    obscureText: true,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Şifre zorunludur';
                      }
                      if (value.length < 6) {
                        return 'Şifre en az 6 karakter olmalı';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 40),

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
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text(
                              "Kayıt Ol",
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
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool obscureText = false,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      validator: validator,
      decoration: _inputDecoration(label, icon),
    );
  }

  Widget _buildDropdown({
    required String label,
    required IconData icon,
    required List<String> items,
    required String errorText,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      isExpanded: true,
      decoration: _inputDecoration(label, icon),
      items: items
          .map((item) => DropdownMenuItem(value: item, child: Text(item)))
          .toList(),
      onChanged: onChanged,
      validator: (value) => value == null ? errorText : null,
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: const Color(0xFF023E8A)),
      filled: true,
      fillColor: Colors.white.withOpacity(0.9),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: Colors.transparent),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: Color(0xFF023E8A), width: 2),
      ),
    );
  }
}
