import 'package:exotic/data/blocs/auth/bloc/auth_bloc.dart';
import 'package:exotic/data/domains/auth/auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class UpdatePasswordScreen extends StatelessWidget {
  const UpdatePasswordScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: UpdatePasswordController());
  }
}

class UpdatePasswordController extends StatefulWidget {
  const UpdatePasswordController({super.key});

  @override
  State<UpdatePasswordController> createState() =>
      _UpdatePasswordControllerState();
}

class _UpdatePasswordControllerState extends State<UpdatePasswordController> {
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  final _formKey =
      GlobalKey<FormState>(); // Add a GlobalKey for the form validation
  bool _saving = false;

  Future<void> onSubmit() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    try {
      final msg = await AuthService().resetPassword(_newPasswordController.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      context.go('/auth');
    } catch (e) {
      if (!mounted) return;
      final msg = e is Exception && e.toString().isNotEmpty ? _readable(e) : 'Could not update password';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _readable(Object e) {
    try {
      return (e as dynamic).message as String;
    } catch (_) {
      return 'Could not update password. Please try again.';
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listener: (context, state) {},
      builder: (context, state) {
        return Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Image.asset(
                'assets/src/login_blob_2.png',
                height: 650,
                alignment: AlignmentDirectional.topStart,
              ),
            ),
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Form(
                  // Wrap the entire form inside a Form widget
                  key: _formKey, // Assign the key to the Form
                  child: Column(
                    children: [
                      const SizedBox(height: 80),
                      CircleAvatar(
                        radius: 50,
                        backgroundColor: Colors.white,
                        child: CircleAvatar(
                          radius: 45,
                          child: Icon(Icons.person),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        "Setup New Password",
                        style: TextStyle(
                          fontFamily: 'Roboto',
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: 290,
                        height: 57,
                        child: Text(
                          "Please, setup a new password for your account",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'nunitoSans',
                            fontSize: 19,
                            fontWeight: FontWeight.w300,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                      const SizedBox(height: 30),
                      _buildTextField("New Password", _newPasswordController),
                      const SizedBox(height: 10),
                      _buildTextField(
                        "Confirm Password",
                        _confirmPasswordController,
                      ),
                      const SizedBox(height: 140),
                      ElevatedButton(
                        onPressed: _saving ? null : () => onSubmit(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF9A4DFF),
                          minimumSize: const Size(335, 61),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          "Save",
                          style: TextStyle(
                            fontFamily: 'nunitoSans',
                            fontWeight: FontWeight.w300,
                            fontSize: 22,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          context.go('/smsSendingScreen');
                        },
                        child: Text(
                          "Cancel",
                          style: TextStyle(
                            fontFamily: 'nunitoSans',
                            fontSize: 15,
                            fontWeight: FontWeight.w300,
                            color: Colors.black,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTextField(String hint, TextEditingController controller) {
    return TextFormField(
      controller: controller,
      obscureText: true,
      validator: (value) {
        if (value == null || value.isEmpty) {
          return '$hint is required';
        }

        if (hint == 'New Password' && value.length < 6) {
          return 'Password must be at least 6 characters';
        }

        if (hint == 'Confirm Password' &&
            value != _newPasswordController.text) {
          return 'Passwords do not match';
        }

        return null; // Return null if the validation is successful
      },
      decoration: InputDecoration(
        hintStyle: TextStyle(
          fontFamily: 'raleway',
          fontWeight: FontWeight.w500,
          fontSize: 17,
          color: const Color(0xFFDCDCDC),
        ),
        hintText: hint,
        filled: true,
        fillColor: const Color(0xFFF6F6F6),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
