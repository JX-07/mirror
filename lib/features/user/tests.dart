import 'package:flutter/material.dart';

class Tests extends StatefulWidget {
  const Tests({super.key});

  @override
  State<Tests> createState() => _TestsState();
}

class _TestsState extends State<Tests> {
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
  }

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
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 26.0, vertical: 8.0),
          child: Column(
            mainAxisAlignment: .center,
            spacing: 20,
            children: [
              IconButton(onPressed: () {}, icon: const Icon(Icons.pages)),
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
              Form(
                key: _formKey,
                child: Column(
                  spacing: 16,
                  children: [
                    Column(
                      spacing: 8,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Label Text',
                          textAlign: TextAlign.left,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        TextFormField(
                          decoration: InputDecoration(
                            hintText: 'example testing hint',
                            prefixIcon: Icon(Icons.email_rounded),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Required field';
                            }
                            return null;
                          },
                          autovalidateMode: AutovalidateMode.onUnfocus,
                        ),
                      ],
                    ),
                    Column(
                      spacing: 8,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(text: 'Label Type 2 '),
                              TextSpan(text: '*', style: TextStyle(color: Theme.of(context).colorScheme.error))
                            ]
                          )
                        ),
                        TextFormField(
                          decoration: InputDecoration(
                            hintText: 'example testing hint',
                            prefixIcon: Icon(Icons.email_rounded),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Required field';
                            }
                            return null;
                          },
                          autovalidateMode: AutovalidateMode.onUnfocus,
                        ),
                      ],
                    ),
                    ElevatedButton(
                      onPressed: () {
                        if (_formKey.currentState!.validate()) {
                        }
                      },
                      child: Text('Submit'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

