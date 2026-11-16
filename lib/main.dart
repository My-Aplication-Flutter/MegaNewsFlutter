// https://www.perplexity.ai/computer/tasks/b84ae567-f33c-457d-b8c2-c980c95ad8ee
// https://chatgpt.com/c/6ae854ce-766c-83eb-9250-cccef0fdba65

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'menu.dart';
import 'Providers/app_settings.dart';
import "/Screens/article_detail_page.dart";

/// Android Emulator : http://10.0.2.2:PORT
/// Téléphone physique : http://IP_DU_PC:PORT
/// Remplace la valeur par ton URL locale ou utilise --dart-define.
const String urlLocalhost = String.fromEnvironment(
  'URL_LOCALHOST',
  defaultValue:
      'https://backend-node-js-mega-news-mobile-six.vercel.app/api/gestion_app',
);
const String lastSecurityNewsEndpoint =
    '/getLastListeNewArticlesSecuriteInformatiqueOf01Net';
const String lastMondeNewsEndpoint = '/getLastNewsMondeOfFranceTvInfo';
const String lastScienceNewsEndpoint = '/getLastNewsScienceOfFuturaScience';
const String lastIaNewsEndpoint = '/getLastListeNewArticlesIA01Net';
const String lastEconomieNewsEndpoint =
    '/getLastListeNewArticlesEconomieEuronewse';
const String lastMarcheFinancierNewsEndpoint =
    '/getLastListeNewArticlesMarcheFinancierEuronewse';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = AppSettings();
  await settings.load();
  runApp(MyApp(settings: settings));
}

class MyApp extends StatefulWidget {
  final AppSettings settings;
  const MyApp({super.key, required this.settings});

  static _MyAppState of(BuildContext context) =>
      context.findAncestorStateOfType<_MyAppState>()!;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late AppSettings settings;

  @override
  void initState() {
    super.initState();
    settings = widget.settings;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: settings,
      builder: (context, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Mega News',
        themeMode: settings.isDarkMode ? ThemeMode.dark : ThemeMode.light,
        theme: ThemeData(
          brightness: Brightness.light,
          primarySwatch: Colors.teal,
          scaffoldBackgroundColor: Colors.grey.shade100,
          useMaterial3: true,
        ),
        darkTheme: ThemeData(
          brightness: Brightness.dark,
          primarySwatch: Colors.teal,
          useMaterial3: true,
        ),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(settings.textScale)),
          child: child!,
        ),
        home: const HomePage(),
      ),
    );
  }
}

class SecurityNewsArticle {
  final String titre;
  final String subtitle;
  final String href;
  final String image;
  final String source;
  final String theme;
  final String provider;

  const SecurityNewsArticle(
      {required this.titre,
      required this.subtitle,
      required this.href,
      required this.image,
      required this.source,
      required this.theme,
      required this.provider});

  factory SecurityNewsArticle.fromJson(Map<String, dynamic> json,
      {String defaultSource = '01net.com',
      String defaultTheme = 'securite_informatique'}) {
    String clean(String value) {
      final match =
          RegExp(r'^\[.*?\]\((https?://.*?)\)$').firstMatch(value.trim());
      return match?.group(1) ?? value.trim();
    }

    // Certains providers (ex. francetvinfo) renvoient un titre vide :
    // on dérive alors un titre lisible depuis le slug de l'URL.
    String titre = clean(json['titre']?.toString() ?? '');
    if (titre.isEmpty) titre = titleFromHref(json['href']?.toString() ?? '');

    return SecurityNewsArticle(
      titre: titre,
      subtitle: clean(json['subtitle']?.toString() ?? ''),
      href: clean(json['href']?.toString() ?? ''),
      image: clean(json['image']?.toString() ?? ''),
      source: json['source']?.toString() ?? defaultSource,
      // Informations utilisées par ArticleDetailPage
      theme: json['keyCategorie']?.toString() ??
          json['categorie']?.toString() ??
          defaultTheme,

      provider: json['hostProvider']?.toString() ??
          json['source']?.toString() ??
          defaultSource,
    );
  }

  /// Construit un titre lisible à partir du slug de l'URL :
  /// ".../vrai-ou-faux-le-crash-d-un-jet-prive_8244817.html"
  /// devient "Vrai ou faux le crash d un jet prive".
  static String titleFromHref(String href) {
    final uri = Uri.tryParse(href);
    final segments = uri?.pathSegments ?? const <String>[];
    if (segments.isEmpty) return '';

    var slug = segments.last;
    // Retire l'extension (.html, .htm) et l'identifiant final (_8244817).
    slug = slug.replaceFirst(RegExp(r'\.html?$'), '');
    slug = slug.replaceFirst(RegExp(r'_\d+$'), '');

    if (slug.isEmpty) return '';

    final words = slug
        .replaceAll('-', ' ')
        .replaceAll('_', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (words.isEmpty) return '';
    return words[0].toUpperCase() + words.substring(1);
  }
}

class SecurityNewsService {
  final http.Client _client;
  SecurityNewsService({http.Client? client})
      : _client = client ?? http.Client();

  Future<List<SecurityNewsArticle>> fetchLastArticles() => _fetchArticles(
        lastSecurityNewsEndpoint,
      );

  Future<List<SecurityNewsArticle>> fetchLastMondeArticles() => _fetchArticles(
        lastMondeNewsEndpoint,
        defaultSource: 'francetvinfo.fr',
        defaultTheme: 'monde',
      );

  Future<List<SecurityNewsArticle>> fetchLastScienceArticles() =>
      _fetchArticles(
        lastScienceNewsEndpoint,
        defaultSource: 'futura-sciences.com',
        defaultTheme: 'actualite_sciences',
      );

  Future<List<SecurityNewsArticle>> fetchLastIaArticles() => _fetchArticles(
        lastIaNewsEndpoint,
        defaultSource: '01net.com',
        defaultTheme: 'ia',
      );

  Future<List<SecurityNewsArticle>> fetchLastEconomieArticles() =>
      _fetchArticles(
        lastEconomieNewsEndpoint,
        defaultSource: 'euronews.com',
        defaultTheme: 'economie',
      );

  Future<List<SecurityNewsArticle>> fetchLastMarcheFinancierArticles() =>
      _fetchArticles(
        lastMarcheFinancierNewsEndpoint,
        defaultSource: 'fr.euronews.com',
        defaultTheme: 'marche_financier',
      );

  Future<List<SecurityNewsArticle>> _fetchArticles(String endpoint,
      {String defaultSource = '01net.com',
      String defaultTheme = 'securite_informatique'}) async {
    final uri = Uri.parse('$urlLocalhost$endpoint');
    final response = await _client
        .post(
          uri,
          headers: const {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({}),
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Erreur serveur (${response.statusCode}).');
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Format de réponse API invalide.');
    }
    if (decoded['reponse'] != true) {
      throw Exception(decoded['message']?.toString() ??
          'Impossible de récupérer les actualités.');
    }

    final lastArticles = decoded['lastArticles'];
    final data =
        lastArticles is Map<String, dynamic> ? lastArticles['data'] : null;
    if (data is! List) return [];

    return data
        .whereType<Map>()
        .map((item) => SecurityNewsArticle.fromJson(
              Map<String, dynamic>.from(item),
              defaultSource: defaultSource,
              defaultTheme: defaultTheme,
            ))
        .where((article) => article.titre.isNotEmpty)
        .toList();
  }

  void dispose() => _client.close();
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final SecurityNewsService _newsService = SecurityNewsService();

  // Slider 1 : Sécurité informatique
  final PageController _pageController = PageController(viewportFraction: 0.88);
  List<SecurityNewsArticle> _articles = [];
  bool _isLoading = true;
  String? _errorMessage;
  int _currentPage = 0;
  Timer? _autoSlideTimer;

  // Slider 2 : Actualités du monde
  final PageController _mondePageController =
      PageController(viewportFraction: 0.88);
  List<SecurityNewsArticle> _mondeArticles = [];
  bool _isLoadingMonde = true;
  String? _errorMessageMonde;
  int _currentPageMonde = 0;
  Timer? _autoSlideTimerMonde;

  // Slider 3 : Actualité science
  final PageController _sciencePageController =
      PageController(viewportFraction: 0.88);
  List<SecurityNewsArticle> _scienceArticles = [];
  bool _isLoadingScience = true;
  String? _errorMessageScience;
  int _currentPageScience = 0;
  Timer? _autoSlideTimerScience;

  // Slider 4 : Actualité IA
  final PageController _iaPageController =
      PageController(viewportFraction: 0.88);
  List<SecurityNewsArticle> _iaArticles = [];
  bool _isLoadingIa = true;
  String? _errorMessageIa;
  int _currentPageIa = 0;
  Timer? _autoSlideTimerIa;

  // Slider 5 : Actualité économique
  final PageController _economiePageController =
      PageController(viewportFraction: 0.88);
  List<SecurityNewsArticle> _economieArticles = [];
  bool _isLoadingEconomie = true;
  String? _errorMessageEconomie;
  int _currentPageEconomie = 0;
  Timer? _autoSlideTimerEconomie;

  // Slider 6 : Actualité marché financier
  final PageController _marcheFinancierPageController =
      PageController(viewportFraction: 0.88);
  List<SecurityNewsArticle> _marcheFinancierArticles = [];
  bool _isLoadingMarcheFinancier = true;
  String? _errorMessageMarcheFinancier;
  int _currentPageMarcheFinancier = 0;
  Timer? _autoSlideTimerMarcheFinancier;

  @override
  void initState() {
    super.initState();
    _loadLastArticles();
    _loadMondeArticles();
    _loadScienceArticles();
    _loadIaArticles();
    _loadEconomieArticles();
    _loadMarcheFinancierArticles();
  }

  @override
  void dispose() {
    _autoSlideTimer?.cancel();
    _autoSlideTimerMonde?.cancel();
    _autoSlideTimerScience?.cancel();
    _autoSlideTimerIa?.cancel();
    _autoSlideTimerEconomie?.cancel();
    _autoSlideTimerMarcheFinancier?.cancel();
    _pageController.dispose();
    _mondePageController.dispose();
    _sciencePageController.dispose();
    _iaPageController.dispose();
    _economiePageController.dispose();
    _marcheFinancierPageController.dispose();
    _newsService.dispose();
    super.dispose();
  }

  Future<void> _refreshAll() async {
    await Future.wait([
      _loadLastArticles(),
      _loadMondeArticles(),
      _loadScienceArticles(),
      _loadIaArticles(),
      _loadEconomieArticles(),
      _loadMarcheFinancierArticles(),
    ]);
  }

  Future<void> _loadLastArticles() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final articles = await _newsService.fetchLastArticles();
      if (!mounted) return;
      setState(() {
        _articles = articles;
        _isLoading = false;
        _currentPage = 0;
      });
      if (_pageController.hasClients) _pageController.jumpToPage(0);
      _startAutoSlide();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = error.toString().replaceFirst('Exception: ', '');
      });
      _autoSlideTimer?.cancel();
    }
  }

  Future<void> _loadMondeArticles() async {
    setState(() {
      _isLoadingMonde = true;
      _errorMessageMonde = null;
    });

    try {
      final articles = await _newsService.fetchLastMondeArticles();
      if (!mounted) return;
      setState(() {
        _mondeArticles = articles;
        _isLoadingMonde = false;
        _currentPageMonde = 0;
      });
      if (_mondePageController.hasClients) {
        _mondePageController.jumpToPage(0);
      }
      _startAutoSlideMonde();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoadingMonde = false;
        _errorMessageMonde = error.toString().replaceFirst('Exception: ', '');
      });
      _autoSlideTimerMonde?.cancel();
    }
  }

  Future<void> _loadScienceArticles() async {
    setState(() {
      _isLoadingScience = true;
      _errorMessageScience = null;
    });

    try {
      final articles = await _newsService.fetchLastScienceArticles();
      if (!mounted) return;
      setState(() {
        _scienceArticles = articles;
        _isLoadingScience = false;
        _currentPageScience = 0;
      });
      if (_sciencePageController.hasClients) {
        _sciencePageController.jumpToPage(0);
      }
      _startAutoSlideScience();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoadingScience = false;
        _errorMessageScience = error.toString().replaceFirst('Exception: ', '');
      });
      _autoSlideTimerScience?.cancel();
    }
  }

  Future<void> _loadIaArticles() async {
    setState(() {
      _isLoadingIa = true;
      _errorMessageIa = null;
    });

    try {
      final articles = await _newsService.fetchLastIaArticles();
      if (!mounted) return;
      setState(() {
        _iaArticles = articles;
        _isLoadingIa = false;
        _currentPageIa = 0;
      });
      if (_iaPageController.hasClients) {
        _iaPageController.jumpToPage(0);
      }
      _startAutoSlideIa();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoadingIa = false;
        _errorMessageIa = error.toString().replaceFirst('Exception: ', '');
      });
      _autoSlideTimerIa?.cancel();
    }
  }

  Future<void> _loadEconomieArticles() async {
    setState(() {
      _isLoadingEconomie = true;
      _errorMessageEconomie = null;
    });

    try {
      final articles = await _newsService.fetchLastEconomieArticles();
      if (!mounted) return;
      setState(() {
        _economieArticles = articles;
        _isLoadingEconomie = false;
        _currentPageEconomie = 0;
      });
      if (_economiePageController.hasClients) {
        _economiePageController.jumpToPage(0);
      }
      _startAutoSlideEconomie();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoadingEconomie = false;
        _errorMessageEconomie =
            error.toString().replaceFirst('Exception: ', '');
      });
      _autoSlideTimerEconomie?.cancel();
    }
  }

  Future<void> _loadMarcheFinancierArticles() async {
    setState(() {
      _isLoadingMarcheFinancier = true;
      _errorMessageMarcheFinancier = null;
    });

    try {
      final articles = await _newsService.fetchLastMarcheFinancierArticles();
      if (!mounted) return;
      setState(() {
        _marcheFinancierArticles = articles;
        _isLoadingMarcheFinancier = false;
        _currentPageMarcheFinancier = 0;
      });
      if (_marcheFinancierPageController.hasClients) {
        _marcheFinancierPageController.jumpToPage(0);
      }
      _startAutoSlideMarcheFinancier();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoadingMarcheFinancier = false;
        _errorMessageMarcheFinancier =
            error.toString().replaceFirst('Exception: ', '');
      });
      _autoSlideTimerMarcheFinancier?.cancel();
    }
  }

  void _startAutoSlide() {
    _autoSlideTimer?.cancel();
    if (_articles.length < 2) return;

    _autoSlideTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_pageController.hasClients || _articles.isEmpty) return;
      final next = (_currentPage + 1) % _articles.length;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
  }

  void _startAutoSlideMonde() {
    _autoSlideTimerMonde?.cancel();
    if (_mondeArticles.length < 2) return;

    _autoSlideTimerMonde = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted ||
          !_mondePageController.hasClients ||
          _mondeArticles.isEmpty) {
        return;
      }
      final next = (_currentPageMonde + 1) % _mondeArticles.length;
      _mondePageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
  }

  void _startAutoSlideScience() {
    _autoSlideTimerScience?.cancel();
    if (_scienceArticles.length < 2) return;

    _autoSlideTimerScience = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted ||
          !_sciencePageController.hasClients ||
          _scienceArticles.isEmpty) {
        return;
      }
      final next = (_currentPageScience + 1) % _scienceArticles.length;
      _sciencePageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
  }

  void _startAutoSlideIa() {
    _autoSlideTimerIa?.cancel();
    if (_iaArticles.length < 2) return;

    _autoSlideTimerIa = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_iaPageController.hasClients || _iaArticles.isEmpty) {
        return;
      }
      final next = (_currentPageIa + 1) % _iaArticles.length;
      _iaPageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
  }

  void _startAutoSlideEconomie() {
    _autoSlideTimerEconomie?.cancel();
    if (_economieArticles.length < 2) return;

    _autoSlideTimerEconomie = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted ||
          !_economiePageController.hasClients ||
          _economieArticles.isEmpty) {
        return;
      }
      final next = (_currentPageEconomie + 1) % _economieArticles.length;
      _economiePageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
  }

  void _startAutoSlideMarcheFinancier() {
    _autoSlideTimerMarcheFinancier?.cancel();
    if (_marcheFinancierArticles.length < 2) return;

    _autoSlideTimerMarcheFinancier =
        Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted ||
          !_marcheFinancierPageController.hasClients ||
          _marcheFinancierArticles.isEmpty) {
        return;
      }
      final next =
          (_currentPageMarcheFinancier + 1) % _marcheFinancierArticles.length;
      _marcheFinancierPageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mega News',
            style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      drawer: const SideMenu(),
      body: RefreshIndicator(
        onRefresh: _refreshAll,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
          children: [
            const Text('Bienvenue dans Mega News',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text('Retrouve les dernières actualités qui comptent.',
                style: TextStyle(color: Theme.of(context).hintColor)),
            const SizedBox(height: 26),

            // ----- Section 1 : Sécurité informatique -----
            _buildSectionHeader(
              titre: 'Sécurité informatique',
              isLoading: _isLoading,
              onPressed: _isLoading ? null : _loadLastArticles,
            ),
            const SizedBox(height: 12),
            _buildSlider(),
            if (!_isLoading && _errorMessage == null && _articles.length > 1)
              Padding(
                padding: const EdgeInsets.only(top: 13),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(_articles.length, (index) {
                    final selected = index == _currentPage;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: selected ? 22 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: selected ? Colors.teal : Colors.grey.shade400,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    );
                  }),
                ),
              ),

            const SizedBox(height: 34),

            // ----- Section 2 : Actualités du monde -----
            _buildSectionHeader(
              titre: 'Actualités du monde',
              isLoading: _isLoadingMonde,
              onPressed: _isLoadingMonde ? null : _loadMondeArticles,
            ),
            const SizedBox(height: 12),
            _buildMondeSlider(),
            if (!_isLoadingMonde &&
                _errorMessageMonde == null &&
                _mondeArticles.length > 1)
              Padding(
                padding: const EdgeInsets.only(top: 13),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(_mondeArticles.length, (index) {
                    final selected = index == _currentPageMonde;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: selected ? 22 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: selected ? Colors.teal : Colors.grey.shade400,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    );
                  }),
                ),
              ),

            const SizedBox(height: 34),

            // ----- Section 3 : Actualité science -----
            _buildSectionHeader(
              titre: 'Actualité science',
              isLoading: _isLoadingScience,
              onPressed: _isLoadingScience ? null : _loadScienceArticles,
            ),
            const SizedBox(height: 12),
            _buildScienceSlider(),
            if (!_isLoadingScience &&
                _errorMessageScience == null &&
                _scienceArticles.length > 1)
              Padding(
                padding: const EdgeInsets.only(top: 13),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(_scienceArticles.length, (index) {
                    final selected = index == _currentPageScience;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: selected ? 22 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: selected ? Colors.teal : Colors.grey.shade400,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    );
                  }),
                ),
              ),

            const SizedBox(height: 34),

            // ----- Section 4 : Actualité IA -----
            _buildSectionHeader(
              titre: 'Actualité IA',
              isLoading: _isLoadingIa,
              onPressed: _isLoadingIa ? null : _loadIaArticles,
            ),
            const SizedBox(height: 12),
            _buildIaSlider(),
            if (!_isLoadingIa &&
                _errorMessageIa == null &&
                _iaArticles.length > 1)
              Padding(
                padding: const EdgeInsets.only(top: 13),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(_iaArticles.length, (index) {
                    final selected = index == _currentPageIa;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: selected ? 22 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: selected ? Colors.teal : Colors.grey.shade400,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    );
                  }),
                ),
              ),

            const SizedBox(height: 34),

            // ----- Section 5 : Actualité économique -----
            _buildSectionHeader(
              titre: 'Actualité économique',
              isLoading: _isLoadingEconomie,
              onPressed: _isLoadingEconomie ? null : _loadEconomieArticles,
            ),
            const SizedBox(height: 12),
            _buildEconomieSlider(),
            if (!_isLoadingEconomie &&
                _errorMessageEconomie == null &&
                _economieArticles.length > 1)
              Padding(
                padding: const EdgeInsets.only(top: 13),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(_economieArticles.length, (index) {
                    final selected = index == _currentPageEconomie;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: selected ? 22 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: selected ? Colors.teal : Colors.grey.shade400,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    );
                  }),
                ),
              ),

            const SizedBox(height: 34),

            // ----- Section 6 : Actualité marché financier -----
            _buildSectionHeader(
              titre: 'Actualité marché financier',
              isLoading: _isLoadingMarcheFinancier,
              onPressed: _isLoadingMarcheFinancier
                  ? null
                  : _loadMarcheFinancierArticles,
            ),
            const SizedBox(height: 12),
            _buildMarcheFinancierSlider(),
            if (!_isLoadingMarcheFinancier &&
                _errorMessageMarcheFinancier == null &&
                _marcheFinancierArticles.length > 1)
              Padding(
                padding: const EdgeInsets.only(top: 13),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children:
                      List.generate(_marcheFinancierArticles.length, (index) {
                    final selected = index == _currentPageMarcheFinancier;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: selected ? 22 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: selected ? Colors.teal : Colors.grey.shade400,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    );
                  }),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(
      {required String titre,
      required bool isLoading,
      required VoidCallback? onPressed}) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 25,
          decoration: BoxDecoration(
            color: Colors.teal,
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(titre,
              style:
                  const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
        ),
        IconButton(
          tooltip: 'Actualiser',
          onPressed: onPressed,
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
    );
  }

  Widget _buildSlider() {
    if (_isLoading) {
      return _statePanel(
        const CircularProgressIndicator(),
        'Chargement des dernières actualités...',
      );
    }
    if (_errorMessage != null) {
      return Container(
        height: 260,
        padding: const EdgeInsets.all(22),
        decoration: _panelDecoration(),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 42, color: Colors.orange),
            const SizedBox(height: 12),
            const Text('Actualités indisponibles',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
            const SizedBox(height: 7),
            Text(_errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey, fontSize: 13)),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _loadLastArticles,
              icon: const Icon(Icons.refresh),
              label: const Text('Réessayer'),
            ),
          ],
        ),
      );
    }
    if (_articles.isEmpty) {
      return _statePanel(
          const Icon(Icons.article_outlined, size: 42, color: Colors.grey),
          'Aucune actualité disponible.');
    }

    return SizedBox(
      height: 370,
      child: PageView.builder(
        controller: _pageController,
        itemCount: _articles.length,
        onPageChanged: (index) => setState(() => _currentPage = index),
        itemBuilder: (context, index) {
          final article = _articles[index];

          return Padding(
            padding: const EdgeInsets.only(right: 12, bottom: 5),
            child: _NewsSliderCard(
              article: article,
              badgeText: 'SÉCURITÉ',
              footerText: 'Article 01net',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ArticleDetailPage(
                      titre: article.titre,
                      subtitle: article.subtitle,
                      url: article.href,
                      image: article.image,
                      theme: article.theme,
                      provider: article.provider,
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildMondeSlider() {
    if (_isLoadingMonde) {
      return _statePanel(
        const CircularProgressIndicator(),
        'Chargement des actualités du monde...',
      );
    }
    if (_errorMessageMonde != null) {
      return Container(
        height: 260,
        padding: const EdgeInsets.all(22),
        decoration: _panelDecoration(),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 42, color: Colors.orange),
            const SizedBox(height: 12),
            const Text('Actualités indisponibles',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
            const SizedBox(height: 7),
            Text(_errorMessageMonde!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey, fontSize: 13)),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _loadMondeArticles,
              icon: const Icon(Icons.refresh),
              label: const Text('Réessayer'),
            ),
          ],
        ),
      );
    }
    if (_mondeArticles.isEmpty) {
      return _statePanel(
          const Icon(Icons.article_outlined, size: 42, color: Colors.grey),
          'Aucune actualité disponible.');
    }

    return SizedBox(
      height: 370,
      child: PageView.builder(
        controller: _mondePageController,
        itemCount: _mondeArticles.length,
        onPageChanged: (index) => setState(() => _currentPageMonde = index),
        itemBuilder: (context, index) {
          final article = _mondeArticles[index];

          return Padding(
            padding: const EdgeInsets.only(right: 12, bottom: 5),
            child: _NewsSliderCard(
              article: article,
              badgeText: 'MONDE',
              footerText: 'France TV Info',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ArticleDetailPage(
                      titre: article.titre,
                      subtitle: article.subtitle,
                      url: article.href,
                      image: article.image,
                      theme: article.theme,
                      provider: article.provider,
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildScienceSlider() {
    if (_isLoadingScience) {
      return _statePanel(
        const CircularProgressIndicator(),
        'Chargement des actualités science...',
      );
    }
    if (_errorMessageScience != null) {
      return Container(
        height: 260,
        padding: const EdgeInsets.all(22),
        decoration: _panelDecoration(),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 42, color: Colors.orange),
            const SizedBox(height: 12),
            const Text('Actualités indisponibles',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
            const SizedBox(height: 7),
            Text(_errorMessageScience!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey, fontSize: 13)),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _loadScienceArticles,
              icon: const Icon(Icons.refresh),
              label: const Text('Réessayer'),
            ),
          ],
        ),
      );
    }
    if (_scienceArticles.isEmpty) {
      return _statePanel(
          const Icon(Icons.article_outlined, size: 42, color: Colors.grey),
          'Aucune actualité disponible.');
    }

    return SizedBox(
      height: 370,
      child: PageView.builder(
        controller: _sciencePageController,
        itemCount: _scienceArticles.length,
        onPageChanged: (index) => setState(() => _currentPageScience = index),
        itemBuilder: (context, index) {
          final article = _scienceArticles[index];

          return Padding(
            padding: const EdgeInsets.only(right: 12, bottom: 5),
            child: _NewsSliderCard(
              article: article,
              badgeText: 'SCIENCE',
              footerText: 'Futura Sciences',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ArticleDetailPage(
                      titre: article.titre,
                      subtitle: article.subtitle,
                      url: article.href,
                      image: article.image,
                      theme: article.theme,
                      provider: article.provider,
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildIaSlider() {
    if (_isLoadingIa) {
      return _statePanel(
        const CircularProgressIndicator(),
        'Chargement des actualités IA...',
      );
    }
    if (_errorMessageIa != null) {
      return Container(
        height: 260,
        padding: const EdgeInsets.all(22),
        decoration: _panelDecoration(),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 42, color: Colors.orange),
            const SizedBox(height: 12),
            const Text('Actualités indisponibles',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
            const SizedBox(height: 7),
            Text(_errorMessageIa!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey, fontSize: 13)),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _loadIaArticles,
              icon: const Icon(Icons.refresh),
              label: const Text('Réessayer'),
            ),
          ],
        ),
      );
    }
    if (_iaArticles.isEmpty) {
      return _statePanel(
          const Icon(Icons.article_outlined, size: 42, color: Colors.grey),
          'Aucune actualité disponible.');
    }

    return SizedBox(
      height: 370,
      child: PageView.builder(
        controller: _iaPageController,
        itemCount: _iaArticles.length,
        onPageChanged: (index) => setState(() => _currentPageIa = index),
        itemBuilder: (context, index) {
          final article = _iaArticles[index];

          return Padding(
            padding: const EdgeInsets.only(right: 12, bottom: 5),
            child: _NewsSliderCard(
              article: article,
              badgeText: 'IA',
              footerText: 'Article 01net',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ArticleDetailPage(
                      titre: article.titre,
                      subtitle: article.subtitle,
                      url: article.href,
                      image: article.image,
                      theme: article.theme,
                      provider: article.provider,
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildEconomieSlider() {
    if (_isLoadingEconomie) {
      return _statePanel(
        const CircularProgressIndicator(),
        'Chargement des actualités économiques...',
      );
    }
    if (_errorMessageEconomie != null) {
      return Container(
        height: 260,
        padding: const EdgeInsets.all(22),
        decoration: _panelDecoration(),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 42, color: Colors.orange),
            const SizedBox(height: 12),
            const Text('Actualités indisponibles',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
            const SizedBox(height: 7),
            Text(_errorMessageEconomie!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey, fontSize: 13)),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _loadEconomieArticles,
              icon: const Icon(Icons.refresh),
              label: const Text('Réessayer'),
            ),
          ],
        ),
      );
    }
    if (_economieArticles.isEmpty) {
      return _statePanel(
          const Icon(Icons.article_outlined, size: 42, color: Colors.grey),
          'Aucune actualité disponible.');
    }

    return SizedBox(
      height: 370,
      child: PageView.builder(
        controller: _economiePageController,
        itemCount: _economieArticles.length,
        onPageChanged: (index) => setState(() => _currentPageEconomie = index),
        itemBuilder: (context, index) {
          final article = _economieArticles[index];

          return Padding(
            padding: const EdgeInsets.only(right: 12, bottom: 5),
            child: _NewsSliderCard(
              article: article,
              badgeText: 'ÉCONOMIE',
              footerText: 'Euronews',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ArticleDetailPage(
                      titre: article.titre,
                      subtitle: article.subtitle,
                      url: article.href,
                      image: article.image,
                      theme: article.theme,
                      provider: article.provider,
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildMarcheFinancierSlider() {
    if (_isLoadingMarcheFinancier) {
      return _statePanel(
        const CircularProgressIndicator(),
        'Chargement des actualités des marchés financiers...',
      );
    }
    if (_errorMessageMarcheFinancier != null) {
      return Container(
        height: 260,
        padding: const EdgeInsets.all(22),
        decoration: _panelDecoration(),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 42, color: Colors.orange),
            const SizedBox(height: 12),
            const Text('Actualités indisponibles',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
            const SizedBox(height: 7),
            Text(_errorMessageMarcheFinancier!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey, fontSize: 13)),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _loadMarcheFinancierArticles,
              icon: const Icon(Icons.refresh),
              label: const Text('Réessayer'),
            ),
          ],
        ),
      );
    }
    if (_marcheFinancierArticles.isEmpty) {
      return _statePanel(
          const Icon(Icons.article_outlined, size: 42, color: Colors.grey),
          'Aucune actualité disponible.');
    }

    return SizedBox(
      height: 370,
      child: PageView.builder(
        controller: _marcheFinancierPageController,
        itemCount: _marcheFinancierArticles.length,
        onPageChanged: (index) =>
            setState(() => _currentPageMarcheFinancier = index),
        itemBuilder: (context, index) {
          final article = _marcheFinancierArticles[index];

          return Padding(
            padding: const EdgeInsets.only(right: 12, bottom: 5),
            child: _NewsSliderCard(
              article: article,
              badgeText: 'MARCHÉS',
              footerText: 'Euronews',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ArticleDetailPage(
                      titre: article.titre,
                      subtitle: article.subtitle,
                      url: article.href,
                      image: article.image,
                      theme: article.theme,
                      provider: article.provider,
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _statePanel(Widget icon, String message) {
    return Container(
      height: 260,
      alignment: Alignment.center,
      decoration: _panelDecoration(),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          icon,
          const SizedBox(height: 14),
          Text(message, textAlign: TextAlign.center),
        ],
      ),
    );
  }

  BoxDecoration _panelDecoration() => BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(22),
      );
}

class _NewsSliderCard extends StatelessWidget {
  final SecurityNewsArticle article;
  final VoidCallback onTap;
  final String badgeText;
  final String footerText;

  const _NewsSliderCard({
    required this.article,
    required this.onTap,
    this.badgeText = 'SÉCURITÉ',
    this.footerText = 'Article 01net',
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.15 : 0.08),
                blurRadius: 16,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 6,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (article.image.isNotEmpty)
                      Image.network(
                        article.image,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _imageFallback(),
                      )
                    else
                      _imageFallback(),
                    Positioned(
                      left: 14,
                      top: 14,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 11, vertical: 7),
                        decoration: BoxDecoration(
                          color: Colors.teal.shade700,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Text(badgeText,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.7,
                            )),
                      ),
                    ),
                    Positioned(
                      right: 12,
                      bottom: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.62),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(article.source,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 5,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(15, 13, 15, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          article.titre,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 15,
                              height: 1.25,
                              fontWeight: FontWeight.w800),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Expanded(
                        child: Text(
                          article.subtitle,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 12,
                              height: 1.35,
                              color: isDark ? Colors.white70 : Colors.black54),
                        ),
                      ),
                      const SizedBox(height: 7),
                      Row(
                        children: [
                          Text(footerText,
                              style: const TextStyle(
                                  color: Colors.teal,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800)),
                          Spacer(),
                          Icon(Icons.arrow_forward_rounded,
                              size: 17, color: Colors.teal),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _imageFallback() => Container(
        color: Colors.blueGrey.shade800,
        alignment: Alignment.center,
        child:
            const Icon(Icons.security_rounded, size: 58, color: Colors.white70),
      );
}
