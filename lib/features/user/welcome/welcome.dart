import 'package:flutter/material.dart';
import 'package:kakitravel/features/user/welcome/login.dart';

class Welcome extends StatelessWidget {
  const Welcome({super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => Login()),
        );
      },
      child: Scaffold(
        body: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          spacing: 36,
          children: [
            Container(
              alignment: Alignment.bottomCenter,
              child: Image.asset(
                'assets/images/logo.webp',
                width: 200,
                height: 200,
              ),
            ),
            Text(
              'Tap Anywhere to Begin Your Journey',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            Image.asset('assets/images/welcome.webp', width: double.infinity),
          ],
        ),
      ),
    );
  }
}
