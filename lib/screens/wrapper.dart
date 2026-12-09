import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:ruangpendidik/screens/login_screen.dart';
import 'package:ruangpendidik/screens/home_screen.dart'; // Asumsi Anda punya HomeScreen

class Wrapper extends StatelessWidget {
  const Wrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        final session = snapshot.data?.session;
        if (session != null) {
          return const HomeScreen(); // Jika sudah login, arahkan ke Home
        } else {
          return const LoginScreen(); // Jika belum, arahkan ke Login
        }
      },
    );
  }
}
