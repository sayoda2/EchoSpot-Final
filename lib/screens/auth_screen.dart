import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../services/firebase_service.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _register = false, _busy = false;

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (_register) {
        await FirebaseService.register(
            _name.text.trim(), _email.text.trim(), _pass.text);
      } else {
        await FirebaseService.auth.signInWithEmailAndPassword(
            email: _email.text.trim(), password: _pass.text);
      }
    } on FirebaseAuthException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message ?? e.code)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Something failed: $e')));
    }
    if (mounted) setState(() => _busy = false);
  }

  Widget _field(TextEditingController c, String label,
          String? Function(String) check, {bool hide = false}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: c,
          obscureText: hide,
          decoration: InputDecoration(labelText: label),
          validator: (v) => check(v ?? ''),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _form,
              child: Column(children: [
                Text('EchoSpot',
                    style: Theme.of(context).textTheme.displaySmall),
                const Text('Discover the stories behind places.'),
                const SizedBox(height: 24),
                if (_register)
                  _field(_name, 'Username',
                      (v) => v.trim().length < 3 ? 'At least 3 letters' : null),
                _field(_email, 'Email',
                    (v) => v.contains('@') ? null : 'Enter a valid email'),
                _field(_pass, 'Password',
                    (v) => v.length < 6 ? 'At least 6 characters' : null,
                    hide: true),
                FilledButton(
                  onPressed: _busy ? null : _submit,
                  child: Text(_busy
                      ? 'Please wait'
                      : _register ? 'Create account' : 'Log in'),
                ),
                TextButton(
                  onPressed: () => setState(() => _register = !_register),
                  child: Text(_register
                      ? 'I already have an account'
                      : 'Create a new account'),
                ),
              ]),
            ),
          ),
        ),
      );
}
