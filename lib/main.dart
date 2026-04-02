import 'package:flutter/material.dart';
import './Screens/CategoriesListNewsBySection.dart'; // adapte le chemin si besoin
import './Models/Section.dart';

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
/// 🔥 DATA (peut être remplacé par API)
////////////////////////////////////////////////////////////
final List<Section> sections = [
  Section(
      key: "international_politique",
      value: "INTERNATIONAL/POLITIQUE",
      activation: "1"),
  Section(key: "informatique", value: "INFORMATIQUE", activation: "1"),
  Section(key: "science", value: "SCIENCE", activation: "1"),
  Section(key: "criminalite", value: "CRIMINALITÉ", activation: "1"),
  Section(key: "crypto_monnaie", value: "CRYPTO MONNAIE", activation: "1"),
  Section(key: "News-Arabic", value: "أخبار و مقالات", activation: "1"),
];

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

////////////////////////////////////////////////////////////
/// 🔥 SIDE MENU DYNAMIQUE
////////////////////////////////////////////////////////////
class SideMenu extends StatelessWidget {
  const SideMenu({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: Column(
        children: [
          /// HEADER
          DrawerHeader(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.teal, Colors.green],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 40,
                  backgroundImage:
                      NetworkImage('https://i.postimg.cc/DZ0yxfQK/user.png'),
                ),
                const SizedBox(width: 16),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Bienvenue 👋',
                      style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.white),
                    ),
                    Text(
                      'Menu principal',
                      style: TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                  ],
                ),
              ],
            ),
          ),

          /// MENU
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(8),
              children: [
                /// ACCUEIL
                _buildMenuCard(
                  context,
                  icon: Icons.home,
                  color: Colors.teal,
                  title: 'Accueil',
                  onTap: () {
                    Navigator.pop(context);
                  },
                ),

                /// 🔥 SECTIONS DYNAMIQUES
                ...sections.where((s) => s.activation == "1").map((section) {
                  return _buildMenuCard(
                    context,
                    icon: _getIcon(section.key),
                    color: _getColor(section.key),
                    title: section.value,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => CategoriesListNewsBySection(
                            sectionKey: section.key,
                          ),
                        ),
                      );
                    },
                  );
                }).toList(),
              ],
            ),
          ),
        ],
      ),
    );
  }

////////////////////////////////////////////////////////////
  /// 🔥 CARD MENU
////////////////////////////////////////////////////////////
  Widget _buildMenuCard(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String title,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.2),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: color.withOpacity(0.15),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 16),
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade800,
                ),
              ),
              const Spacer(),
              Icon(Icons.arrow_forward_ios,
                  size: 18, color: Colors.grey.shade500),
            ],
          ),
        ),
      ),
    );
  }

////////////////////////////////////////////////////////////
  /// 🔥 ICONS PAR SECTION
////////////////////////////////////////////////////////////
  IconData _getIcon(String key) {
    switch (key) {
      case 'international_politique':
        return Icons.public;
      case 'informatique':
        return Icons.computer;
      case 'science':
        return Icons.science;
      case 'criminalite':
        return Icons.gavel;
      case 'crypto_monnaie':
        return Icons.currency_bitcoin;
      case 'News-Arabic':
        return Icons.language;
      default:
        return Icons.category;
    }
  }

////////////////////////////////////////////////////////////
  /// 🔥 COULEURS PAR SECTION
////////////////////////////////////////////////////////////
  Color _getColor(String key) {
    switch (key) {
      case 'international_politique':
        return Colors.blue;
      case 'informatique':
        return Colors.indigo;
      case 'science':
        return Colors.green;
      case 'criminalite':
        return Colors.red;
      case 'crypto_monnaie':
        return Colors.orange;
      case 'News-Arabic':
        return Colors.teal;
      default:
        return Colors.grey;
    }
  }
}
