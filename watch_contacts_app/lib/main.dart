import 'package:flutter/material.dart';
import 'screens/contacts_screen.dart';

void main() {
  runApp(const WatchContactsApp());
}

class WatchContactsApp extends StatelessWidget {
  const WatchContactsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Contacts',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: Colors.black,
        colorScheme: const ColorScheme.dark(
          primary: Colors.green,
          secondary: Colors.lightBlueAccent,
        ),
      ),
      home: const ContactsScreen(),
    );
  }
}