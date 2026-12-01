import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/app_controller.dart';
import '../theme/app_theme.dart';
import 'home_shell.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  String? _error;

  @override
  void initState() {
    super.initState();
    _go();
  }

  Future<void> _go() async {
    final c = context.read<AppController>();
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    while (c.loading) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      if (!mounted) return;
    }
    if (!mounted) return;
    if (c.error != null) {
      setState(() => _error = c.error);
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const HomeShell()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: kMainGradient),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: const [
                      BoxShadow(
                          color: Color(0x33000000), blurRadius: 24, offset: Offset(0, 10)),
                    ],
                  ),
                  child: const Icon(Icons.account_balance_wallet_rounded,
                      size: 52, color: AppColors.purple),
                ),
                const SizedBox(height: 22),
                const Text('KyWallet',
                    style: TextStyle(
                        color: Colors.white, fontSize: 36, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                const Text('Catat, rencanakan, hemat.',
                    style: TextStyle(color: Colors.white70, fontSize: 14)),
                const SizedBox(height: 30),
                if (_error == null)
                  const SizedBox(
                    width: 26,
                    height: 26,
                    child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white),
                  )
                else
                  Text('Gagal membuka database: $_error',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
