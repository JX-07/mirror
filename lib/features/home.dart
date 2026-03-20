import 'package:flutter/material.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        actions: <IconButton>[
          IconButton(
            onPressed: () {},
            icon: Icon(
              Icons.notifications_rounded,
              color: Theme.of(context).colorScheme.tertiary,
            ),
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: .center,
          spacing: 20,
          children: [
            IconButton(onPressed: () {}, icon: const Icon(Icons.pages)),
            IconButton(onPressed: () {}, icon: const Icon(Icons.delete)),
            OutlinedButton(
              onPressed: () {},
              child: Text('This is outlined button.'),
            ),
            TextButton(onPressed: () {}, child: Text('This is text button')),
            Text(
              'This is title text',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Text(
              'This is medium title text',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              'This is heading 1',
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            Text(
              'This is heading 2',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            Text(
              'This is paragraph',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            Divider(),
          ],
        ),
      ),
    );
  }
}
