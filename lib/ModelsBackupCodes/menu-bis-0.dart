import 'package:flutter/material.dart';
import './../Screens/CategoriesListNewsBySection.dart';
import './../Models/Section.dart';

final List<Section> sections = [
  Section(
      key: "international_politique",
      value: "MONDE / POLITIQUE",
      activation: "1"),
  Section(key: "informatique", value: "INFORMATIQUE", activation: "1"),
  Section(key: "science", value: "SCIENCE", activation: "1"),
  Section(key: "criminalite", value: "CRIMINALITÉ", activation: "1"),
  Section(key: "crypto_monnaie", value: "CRYPTO MONNAIE", activation: "1"),
  Section(key: "News-Arabic", value: "أخبار و مقالات", activation: "1"),
];

class SideMenu extends StatefulWidget {
  const SideMenu({super.key});

  @override
  State<SideMenu> createState() => _SideMenuState();
}

class _SideMenuState extends State<SideMenu> {
  int selectedIndex = 0;

  final List<_DrawerItem> _accountItems = [
    _DrawerItem(icon: Icons.person_rounded, label: 'Mon profil'),
    _DrawerItem(icon: Icons.favorite_rounded, label: 'Articles favoris'),
    _DrawerItem(icon: Icons.download_rounded, label: 'Articles offline'),
    _DrawerItem(icon: Icons.notifications_rounded, label: 'Notifications'),
  ];

  @override
  Widget build(BuildContext context) {
    final categoryItems = sections
        .where((s) => s.activation == "1")
        .map(
          (section) => _DrawerItem(
            icon: _getIcon(section.key),
            label: section.value,
            sectionKey: section.key,
            sectionValue: section.value,
          ),
        )
        .toList();

    final items = <_DrawerItem>[
      _DrawerItem(icon: Icons.home_rounded, label: 'Accueil'),
      ..._accountItems,
      ...categoryItems,
    ];

    return NavigationDrawer(
      selectedIndex: selectedIndex,
      onDestinationSelected: (index) {
        setState(() => selectedIndex = index);

        final item = items[index];
        Navigator.pop(context);

        if (item.label == 'Accueil') return;

        if (item.sectionKey != null && item.sectionValue != null) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => CategoriesListNewsBySection(
                sectionKey: item.sectionKey!,
                sectionValue: item.sectionValue!,
              ),
            ),
          );
        }
      },
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 22, 16, 18),
          child: Row(
            children: [
              const CircleAvatar(
                radius: 28,
                backgroundImage:
                    NetworkImage('https://i.postimg.cc/DZ0yxfQK/user.png'),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Bienvenue 👋',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Navigation rapide et moderne',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(indent: 16, endIndent: 16),
        const Padding(
          padding: EdgeInsets.fromLTRB(28, 8, 16, 8),
          child: Text(
            'Navigation',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              color: Colors.grey,
            ),
          ),
        ),
        const NavigationDrawerDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home_rounded),
          label: Text('Accueil'),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(28, 16, 16, 8),
          child: Text(
            'Mon compte',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              color: Colors.grey,
            ),
          ),
        ),
        const NavigationDrawerDestination(
          icon: Icon(Icons.person_outline_rounded),
          selectedIcon: Icon(Icons.person_rounded),
          label: Text('Mon profil'),
        ),
        const NavigationDrawerDestination(
          icon: Icon(Icons.favorite_outline_rounded),
          selectedIcon: Icon(Icons.favorite_rounded),
          label: Text('Articles favoris'),
        ),
        const NavigationDrawerDestination(
          icon: Icon(Icons.download_outlined),
          selectedIcon: Icon(Icons.download_rounded),
          label: Text('Articles offline'),
        ),
        const NavigationDrawerDestination(
          icon: Icon(Icons.notifications_outlined),
          selectedIcon: Icon(Icons.notifications_rounded),
          label: Text('Notifications'),
        ),
        const Divider(indent: 16, endIndent: 16),
        const Padding(
          padding: EdgeInsets.fromLTRB(28, 16, 16, 8),
          child: Text(
            'Catégories',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              color: Colors.grey,
            ),
          ),
        ),
        ...categoryItems.map(
          (item) => NavigationDrawerDestination(
            icon: Icon(item.icon),
            selectedIcon: Icon(item.icon),
            label: Text(item.label),
          ),
        ),
      ],
    );
  }

  static IconData _getIcon(String key) {
    switch (key) {
      case 'international_politique':
        return Icons.public_rounded;
      case 'informatique':
        return Icons.computer_rounded;
      case 'science':
        return Icons.science_rounded;
      case 'criminalite':
        return Icons.gavel_rounded;
      case 'crypto_monnaie':
        return Icons.currency_bitcoin_rounded;
      case 'News-Arabic':
        return Icons.language_rounded;
      default:
        return Icons.category_rounded;
    }
  }
}

class _DrawerItem {
  final IconData icon;
  final String label;
  final String? sectionKey;
  final String? sectionValue;

  _DrawerItem({
    required this.icon,
    required this.label,
    this.sectionKey,
    this.sectionValue,
  });
}
