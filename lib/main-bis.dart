import 'package:flutter/material.dart';
// import './Screens/CategoriesListNewsBySection.dart'; // adapte le chemin si besoin
// import './Models/Section.dart';
import 'menu.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Mega News App',
      theme: ThemeData(
        primarySwatch: Colors.teal,
        scaffoldBackgroundColor: Colors.grey.shade100,
      ),
      home: const HomePage(),
    );
  }
}

////////////////////////////////////////////////////////////
/// 🔥 HOME PAGE
////////////////////////////////////////////////////////////
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Mega News"),
      ),
      drawer: const SideMenu(),
      body: const Center(
        child: Text(
          "Bienvenue dans Mega News 📚",
          style: TextStyle(fontSize: 18),
        ),
      ),
    );
  }
}
