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

class SideMenu extends StatelessWidget {
  const SideMenu({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Drawer(
      width: 330,
      backgroundColor: const Color(0xFFF7F8FA),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: ListView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                children: [
                  _sectionLabel("Navigation", theme),
                  _buildMenuItem(
                    context,
                    icon: Icons.home_rounded,
                    color: Colors.blue,
                    title: 'Accueil',
                    subtitle: 'Retour à la page principale',
                    onTap: () => Navigator.pop(context),
                  ),
                  const SizedBox(height: 10),
                  _sectionLabel("Mon compte", theme),
                  _buildMenuItem(
                    context,
                    icon: Icons.person_rounded,
                    color: const Color(0xFF7C3AED),
                    title: 'Mon profil',
                    subtitle: 'Gérer les informations du compte',
                    onTap: () {
                      Navigator.pop(context);
                      // Navigation vers la page profil
                    },
                  ),
                  _buildMenuItem(
                    context,
                    icon: Icons.favorite_rounded,
                    color: const Color(0xFFEC4899),
                    title: 'Articles favoris',
                    subtitle: 'Voir les articles sauvegardés',
                    badge: '12',
                    onTap: () {
                      Navigator.pop(context);
                      // Navigation vers favoris
                    },
                  ),
                  _buildMenuItem(
                    context,
                    icon: Icons.download_rounded,
                    color: const Color(0xFF0EA5A5),
                    title: 'Articles offline',
                    subtitle: 'Lire sans connexion internet',
                    badge: '4',
                    onTap: () {
                      Navigator.pop(context);
                      // Navigation vers offline
                    },
                  ),
                  _buildMenuItem(
                    context,
                    icon: Icons.notifications_rounded,
                    color: const Color(0xFFF59E0B),
                    title: 'Notifications',
                    subtitle: 'Alertes et nouveautés',
                    onTap: () {
                      Navigator.pop(context);
                    },
                  ),
                  const SizedBox(height: 10),
                  _sectionLabel("Catégories", theme),
                  ...sections.where((s) => s.activation == "1").map(
                        (section) => _buildMenuItem(
                          context,
                          icon: _getIcon(section.key),
                          color: _getColor(section.key),
                          title: section.value,
                          subtitle: "Voir les articles",
                          onTap: () {
                            Navigator.pop(context);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    CategoriesListNewsBySection(
                                  sectionKey: section.key,
                                  sectionValue: section.value,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                ],
              ),
            ),
            _buildFooter(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0F766E), Color(0xFF14B8A6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.18),
              shape: BoxShape.circle,
            ),
            child: const CircleAvatar(
              radius: 30,
              backgroundImage:
                  NetworkImage('https://i.postimg.cc/DZ0yxfQK/user.png'),
              backgroundColor: Colors.white,
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bienvenue 👋',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Gérez votre expérience de lecture',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(left: 6, bottom: 10, top: 6),
      child: Text(
        text.toUpperCase(),
        style: theme.textTheme.labelSmall?.copyWith(
          letterSpacing: 1.2,
          fontWeight: FontWeight.w700,
          color: Colors.grey.shade600,
        ),
      ),
    );
  }

  Widget _buildMenuItem(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    String? badge,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.grey.shade200),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: color, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF111827),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                if (badge != null) ...[
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      badge,
                      style: TextStyle(
                        color: color,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.grey.shade400,
                  size: 24,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFooter(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            Icon(Icons.newspaper_rounded,
                color: Colors.grey.shade700, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Lecture intelligente et navigation rapide',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey.shade700,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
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

  static Color _getColor(String key) {
    switch (key) {
      case 'international_politique':
        return const Color(0xFF2563EB);
      case 'informatique':
        return const Color(0xFF4F46E5);
      case 'science':
        return const Color(0xFF16A34A);
      case 'criminalite':
        return const Color(0xFFDC2626);
      case 'crypto_monnaie':
        return const Color(0xFFF59E0B);
      case 'News-Arabic':
        return const Color(0xFF0F766E);
      default:
        return const Color(0xFF6B7280);
    }
  }
}
