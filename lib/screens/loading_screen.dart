import 'package:flutter/material.dart';

// This simple screen ensures a smooth visual transition
// while the app checks Firebase Auth state or profile status
class LoadingScreen extends StatelessWidget {
  const LoadingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // I'm using the Scaffold to ensure the background color matches the app theme.
    return Scaffold(
      // The background color is inherited from the main theme (dark)
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Standard loading indicator
            CircularProgressIndicator(
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 20),
            // A friendly message
            Text(
              'Loading...',
              style: Theme.of(context).textTheme.titleMedium!.copyWith(
                    color: Colors.white70,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}