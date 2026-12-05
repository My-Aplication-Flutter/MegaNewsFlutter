import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import './../Models/ArticleDetail.dart';
import './../Services/api_service.dart';
import './../Services/tts_service.dart';
import './../Widgets/article_skeleton.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';

class ArticleDetailPage extends StatefulWidget {
  final String titre;
  final String subtitle;
  final String url;
  final String image;
  final String theme;
  final String provider;

  const ArticleDetailPage({
    super.key,
    required this.titre,
    required this.subtitle,
    required this.url,
    required this.image,
    required this.theme,
    required this.provider,
  });

  @override
  State<ArticleDetailPage> createState() => _ArticleDetailPageState();
}

class _ArticleDetailPageState extends State<ArticleDetailPage> {
  ArticleDetail? article;
  bool isLoading = true;
  String? errorMessage;

  /// 🔥 TTS STATE
  bool isSpeaking = false;

  bool isFavorite = false;
  final String favKey = "favorites_articles";

  // CHAT
  bool isLoadingChat = false;
  List<Map<String, String>> chatMessages = [];
  TextEditingController chatController = TextEditingController();

  // ================= RÉSUMÉ IA =================
  bool isLoadingSummary = false;
  String? articleSummary;

  List<String> models = [];
  String? selectedModel;
  bool isLoadingModels = true;

  late String storageKey;

  String? selectedText;
  final MethodChannel _translateChannel = const MethodChannel(
    'com.example.newsapp/google_translate',
  );

  double fontScale = 1.0; // 🔥 facteur global (1 = normal)
  final String fontKey = "font_scale";
  // double baseFont = MediaQuery.of(context).size.width < 600 ? 14 : 16;
  // fontSize: baseFont * fontScale;

////////////////////////////////////////////////////////////
  /// INIT
////////////////////////////////////////////////////////////
  @override
  void initState() {
    super.initState();
    storageKey = "chat_${widget.theme}";
    fetchArticle();
    fetchModels();
    loadFavoriteStatus();
    TTSService.init();
    loadChatHistory();
    loadFontSize();
  }

  @override
  void dispose() {
    chatController.dispose();
    super.dispose();
  }

  ////////////////////////////////////////////////////////////

  Future<void> loadFontSize() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      fontScale = prefs.getDouble(fontKey) ?? 1.0;
    });
  }

  Future<void> saveFontSize() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(fontKey, fontScale);
  }

  void openFontSizeModal() {
    showModalBottomSheet(
      context: context,
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    "Taille du texte",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 20),

                  ////////////////////////////////////////////////////////////
                  /// BOUTONS A- / A+
                  ////////////////////////////////////////////////////////////
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove),
                        onPressed: () {
                          setModalState(() {
                            fontScale = (fontScale - 0.1).clamp(0.8, 1.8);
                          });
                          setState(() {});
                          saveFontSize();
                        },
                      ),
                      Text(
                        "${(fontScale * 100).toInt()}%",
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add),
                        onPressed: () {
                          setModalState(() {
                            fontScale = (fontScale + 0.1).clamp(0.8, 1.8);
                          });
                          setState(() {});
                          saveFontSize();
                        },
                      ),
                    ],
                  ),

                  ////////////////////////////////////////////////////////////
                  /// SLIDER
                  ////////////////////////////////////////////////////////////
                  Slider(
                    value: fontScale,
                    min: 0.8,
                    max: 1.8,
                    divisions: 10,
                    label: "${(fontScale * 100).toInt()}%",
                    onChanged: (value) {
                      setModalState(() {
                        fontScale = value;
                      });
                      setState(() {});
                      saveFontSize();
                    },
                  ),

                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        );
      },
    );
  }

  ////////////////////////////////////////////////////////////

  Future<void> openGoogleTranslate(String text) async {
    if (text.trim().isEmpty) return;

    try {
      await _translateChannel.invokeMethod('openGoogleTranslate', {
        'text': text,
      });
    } on PlatformException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Erreur Google Translate: ${e.message}")),
      );
    }
  }

  ////////////////////////////////////////////////////////////
  /// Gestion favoris article
////////////////////////////////////////////////////////////

  Future<void> loadFavoriteStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final favorites = prefs.getStringList(favKey) ?? [];

    final exists = favorites.any((item) {
      final decoded = jsonDecode(item);
      return decoded['url'] == widget.url;
    });

    setState(() {
      isFavorite = exists;
    });
  }

  Future<void> toggleFavorite() async {
    final prefs = await SharedPreferences.getInstance();
    List<String> favorites = prefs.getStringList(favKey) ?? [];

    final index = favorites.indexWhere((item) {
      final decoded = jsonDecode(item);
      return decoded['url'] == widget.url;
    });

    ////////////////////////////////////////////////////////////
    /// REMOVE
    ////////////////////////////////////////////////////////////
    if (index != -1) {
      favorites.removeAt(index);
      isFavorite = false;
    }
    ////////////////////////////////////////////////////////////
    /// ADD
    ////////////////////////////////////////////////////////////
    else {
      favorites.add(jsonEncode({
        'titre': widget.titre,
        'url': widget.url,
        'image': article?.image,
        'theme': widget.theme,
        'provider': widget.provider,
      }));

      isFavorite = true;
    }

    await prefs.setStringList(favKey, favorites);

    setState(() {});

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isFavorite ? "Ajouté aux favoris ❤️" : "Supprimé des favoris 🗑️",
        ),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  // ================= CHAT =================
  Future<void> fetchModels() async {
    try {
      final response = await http.post(
        Uri.parse(
          'https://backend-node-js-mega-news-mobile-six.vercel.app/api/gestion_app/list_models_ollama_cloud',
        ),
      );

      final decoded = json.decode(response.body);

      if (decoded["state"] == true) {
        final fetchedModels = List<String>.from(decoded["listModels"]);

        final uniqueModels = fetchedModels.toSet().toList();

        setState(() {
          models = uniqueModels;
          selectedModel = uniqueModels.isNotEmpty ? uniqueModels.first : null;
          isLoadingModels = false;
        });
      } else {
        throw Exception("Erreur API models");
      }
    } catch (e) {
      setState(() {
        models = [];
        selectedModel = null;
        isLoadingModels = false;
      });
    }
  }

  Future<void> sendMessageToChat() async {
    final text = chatController.text.trim();
    if (text.isEmpty || isLoadingChat || selectedModel == null) return;

    // 🔥 Ajoute message utilisateur
    final userMessage = {"role": "user", "content": text};

    setState(() {
      chatMessages.add(userMessage);
      isLoadingChat = true;
    });

    chatController.clear();

    try {
      ////////////////////////////////////////////////////////////
      /// 🔥 CONTEXTE (HISTORIQUE LIMITÉ POUR PERF)
      ////////////////////////////////////////////////////////////
      final systemPrompt = {
        "role": "system",
        "content": "Tu es un assistant qui répond brièvement et clairement."
      };

      final contextMessages = [
        systemPrompt,
        ...(chatMessages.length > 10
            ? chatMessages.sublist(chatMessages.length - 10)
            : chatMessages)
      ];

      ////////////////////////////////////////////////////////////
      /// 🔥 CALL API AVEC CONTEXTE
      ////////////////////////////////////////////////////////////
      final response = await http.post(
        Uri.parse(
          'https://backend-node-js-mega-news-mobile-six.vercel.app/api/gestion_app/chat_bot_llm',
        ),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          "messages": contextMessages,
          "model": selectedModel,
        }),
      );

      final decoded = json.decode(response.body);

      final String provider =
          (decoded['provider'] ?? '').toString().toLowerCase();

      dynamic reply;

      if (provider == 'groq' || provider == 'gemeni') {
        // Groq / Gemini : content est déjà présent dans la réponse.
        reply = decoded['content'];
      } else if (provider == 'ollama cloud') {
        // OllamaCloud : content est dans message.content.
        reply = decoded['message']?['content'];
      }

      ////////////////////////////////////////////////////////////
      /// 🔥 AJOUT RÉPONSE IA
      ////////////////////////////////////////////////////////////
      setState(() {
        chatMessages.add({
          "role": "assistant",
          "content": reply,
        });
      });
    } catch (e) {
      setState(() {
        chatMessages.add({
          "role": "assistant",
          "content": "Erreur réseau 😢",
        });
      });
    } finally {
      setState(() {
        isLoadingChat = false;
      });
    }
  }

  ////////////////////////////////////////////////////////////
  /// 🔥 RÉSUMER UN ARTICLE AVEC L'IA
////////////////////////////////////////////////////////////

  Future<void> summarizeArticle() async {
    if (isLoadingSummary || article == null || selectedModel == null) {
      return;
    }

    // Récupération du contenu intégral
    final articleText = getFullArticleText().trim();

    if (articleText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Le contenu de l'article est indisponible."),
        ),
      );
      return;
    }

    setState(() {
      isLoadingSummary = true;
      articleSummary = null;
    });

    try {
      ////////////////////////////////////////////////////////////
      /// 🔥 PROMPT SYSTEM
      ////////////////////////////////////////////////////////////

      final systemPrompt = {
        "role": "system",
        "content": """
                                      Tu es un assistant spécialisé dans la synthèse d'articles.

                                      Ta mission est de résumer fidèlement le contenu fourni.

                                      Respecte impérativement les consignes suivantes :

                                       1. Identifie le sujet principal de l'article.
                                       2. Extrais les informations les plus importantes.
                                       3. Conserve les chiffres, dates, faits et informations significatifs.
                                       4. Identifie les acteurs et événements importants.
                                       5. Évite les répétitions et les détails secondaires.
                                       6. Ne rajoute aucune information qui ne figure pas dans l'article.
                                       7. Ne déforme pas le sens des informations.
                                       8. Utilise un français clair, naturel et professionnel.

                                      Structure attendue :

                                          📰 RÉSUMÉ DE L'ARTICLE

                                                 Présente une synthèse concise de l'article en quelques paragraphes.

                                         📌 POINTS CLÉS
                                                 - Les informations essentielles.

                                         🎯 À RETENIR
                                                 - La conclusion ou l'information principale à retenir.

                                      Adapte la longueur du résumé à la longueur et à la complexité de l'article.
                                     """
      };

      ////////////////////////////////////////////////////////////
      /// 🔥 MESSAGE UTILISATEUR
      ////////////////////////////////////////////////////////////

      final userMessage = {
        "role": "user",
        "content": """
                              Titre de l'article :
                               ${article!.titre}

                               Contenu intégral :
                                $articleText

                                Résume cet article en respectant les instructions précédentes.
                              """
      };

      ////////////////////////////////////////////////////////////
      /// 🔥 APPEL API OLLAMA CLOUD
      ////////////////////////////////////////////////////////////

      final response = await http.post(
        Uri.parse(
          'https://backend-node-js-mega-news-mobile-six.vercel.app/api/gestion_app/chat_bot_llm',
        ),
        headers: {
          'Content-Type': 'application/json',
        },
        body: json.encode({
          "messages": [
            systemPrompt,
            userMessage,
          ],
          "model": selectedModel,
        }),
      );

      ////////////////////////////////////////////////////////////
      /// 🔥 TRAITEMENT RÉPONSE
      ////////////////////////////////////////////////////////////

      if (response.statusCode != 200) {
        throw Exception("Erreur API : ${response.statusCode}");
      }

      final decoded = json.decode(response.body);

      final String provider =
          (decoded['provider'] ?? '').toString().toLowerCase();

      dynamic reply;

      if (provider == 'groq' || provider == 'gemeni') {
        // Groq / Gemini : content est déjà présent dans la réponse.
        reply = decoded['content'];
      } else if (provider == 'ollama cloud') {
        // OllamaCloud : content est dans message.content.
        reply = decoded['message']?['content'];
      }

      if (reply == null || reply.toString().trim().isEmpty) {
        throw Exception("Réponse IA vide");
      }

      ////////////////////////////////////////////////////////////
      /// 🔥 ENREGISTREMENT DU RÉSUMÉ
      ////////////////////////////////////////////////////////////

      if (!mounted) return;

      setState(() {
        articleSummary = reply.toString().trim();
      });

      ////////////////////////////////////////////////////////////
      /// 🔥 AFFICHAGE DU RÉSUMÉ
      ////////////////////////////////////////////////////////////

      openSummaryModal();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Erreur lors du résumé : $e"),
          duration: const Duration(seconds: 3),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isLoadingSummary = false;
        });
      }
    }
  }

  ////////////////////////////////////////////////////////////
  /// 🔥 MODAL RÉSUMÉ ARTICLE
////////////////////////////////////////////////////////////

  void openSummaryModal() {
    if (articleSummary == null) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalContext) {
        return Container(
          height: MediaQuery.of(modalContext).size.height * 0.80,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(25),
            ),
          ),
          child: Column(
            children: [
              ////////////////////////////////////////////////////
              /// HEADER
              ////////////////////////////////////////////////////

              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.auto_awesome,
                      color: Colors.deepPurple,
                      size: 26,
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        "Résumé intelligent",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(modalContext),
                    ),
                  ],
                ),
              ),

              const Divider(height: 1),

              ////////////////////////////////////////////////////
              /// TITRE ARTICLE
              ////////////////////////////////////////////////////

              Padding(
                padding: const EdgeInsets.all(16),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.deepPurple.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "ARTICLE ANALYSÉ",
                        style: TextStyle(
                          color: Colors.deepPurple,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        article?.titre ?? widget.titre,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              ////////////////////////////////////////////////////
              /// CONTENU RÉSUMÉ
              ////////////////////////////////////////////////////

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  child: SelectableText(
                    articleSummary ?? "",
                    style: const TextStyle(
                      fontSize: 15,
                      height: 1.7,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ),

              ////////////////////////////////////////////////////
              /// ACTIONS
              ////////////////////////////////////////////////////

              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Clipboard.setData(
                              ClipboardData(
                                text: articleSummary ?? "",
                              ),
                            );

                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Résumé copié 📋"),
                                duration: Duration(seconds: 1),
                              ),
                            );
                          },
                          icon: const Icon(Icons.copy),
                          label: const Text("Copier"),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.deepPurple,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () {
                            Navigator.pop(modalContext);
                          },
                          icon: const Icon(Icons.check),
                          label: const Text("Terminer"),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  ////////////////////////////////////////////////////////////
  /// 🔥 MODAL SÉLECTION DU MODÈLE IA POUR LE RÉSUMÉ
////////////////////////////////////////////////////////////

  void openSummaryModelModal() {
    if (isLoadingSummary || isLoadingModels) return;

    if (models.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Aucun modèle IA disponible."),
        ),
      );
      return;
    }

    String? tempSelectedModel = selectedModel;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(25),
                ),
              ),
              child: SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ////////////////////////////////////////////////////
                    /// HEADER
                    ////////////////////////////////////////////////////

                    Row(
                      children: [
                        const Icon(
                          Icons.auto_awesome,
                          color: Colors.deepPurple,
                          size: 26,
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            "Résumer avec l'IA",
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(modalContext),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),

                    const SizedBox(height: 8),

                    Text(
                      "Sélectionnez le modèle qui sera utilisé "
                      "pour analyser et résumer cet article.",
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 14,
                        height: 1.5,
                      ),
                    ),

                    const SizedBox(height: 20),

                    ////////////////////////////////////////////////////
                    /// LISTE DES MODÈLES
                    ////////////////////////////////////////////////////

                    const Text(
                      "Modèle IA",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),

                    const SizedBox(height: 10),

                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.grey.shade300,
                        ),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: models.contains(tempSelectedModel)
                              ? tempSelectedModel
                              : models.first,
                          isExpanded: true,
                          icon: const Icon(
                            Icons.keyboard_arrow_down,
                            color: Colors.deepPurple,
                          ),
                          items: models.map((model) {
                            return DropdownMenuItem<String>(
                              value: model,
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.smart_toy,
                                    size: 20,
                                    color: Colors.deepPurple,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      model,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setModalState(() {
                              tempSelectedModel = value;
                            });
                          },
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    ////////////////////////////////////////////////////
                    /// BOUTON GENERER
                    ////////////////////////////////////////////////////

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.deepPurple,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            vertical: 15,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: tempSelectedModel == null
                            ? null
                            : () async {
                                // Enregistrer le modèle sélectionné
                                setState(() {
                                  selectedModel = tempSelectedModel;
                                });

                                Navigator.pop(modalContext);

                                // Générer le résumé
                                await summarizeArticle();
                              },
                        icon: const Icon(Icons.auto_awesome),
                        label: const Text(
                          "Générer le résumé",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ================= MODAL =================

  Future<void> loadChatHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getStringList(storageKey);

    if (stored != null) {
      setState(() {
        chatMessages = stored
            .map((e) => Map<String, String>.from(json.decode(e)))
            .toList();
      });
    }
  }

  Future<void> clearChatHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(storageKey);
    setState(() => chatMessages.clear());
  }

  void openChatModal() {
    final FocusNode inputFocusNode = FocusNode();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent, // 🔥 important
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final viewInsets = MediaQuery.of(context).viewInsets;

            return AnimatedPadding(
              duration: const Duration(milliseconds: 200),
              padding: viewInsets, // 🔥 remonte avec clavier
              child: Container(
                height: MediaQuery.of(context).size.height * 0.75,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
                ),
                child: Column(
                  children: [
                    ////////////////////////////////////////////////////////////
                    /// HEADER
                    ////////////////////////////////////////////////////////////
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const SizedBox(width: 10),
                        const Text("Assistant IA"),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () async {
                            await clearChatHistory();
                            setModalState(() {});
                          },
                        )
                      ],
                    ),

                    ////////////////////////////////////////////////////////////
                    /// MODELS
                    ////////////////////////////////////////////////////////////
                    isLoadingModels
                        ? const CircularProgressIndicator()
                        : DropdownButton<String>(
                            value: selectedModel,
                            items: models
                                .map((m) =>
                                    DropdownMenuItem(value: m, child: Text(m)))
                                .toList(),
                            onChanged: (v) =>
                                setModalState(() => selectedModel = v),
                          ),

                    ////////////////////////////////////////////////////////////
                    /// CHAT
                    ////////////////////////////////////////////////////////////
                    Expanded(
                      child: ListView.builder(
                        reverse: true, // 🔥 style chat moderne
                        itemCount:
                            chatMessages.length + (isLoadingChat ? 1 : 0),
                        itemBuilder: (_, i) {
                          if (i == chatMessages.length && isLoadingChat) {
                            return const ListTile(
                              title: Text("Assistant réfléchit..."),
                              trailing: CircularProgressIndicator(),
                            );
                          }

                          final msg = chatMessages[i];
                          final isUser = msg["role"] == "user";

                          return Align(
                            alignment: isUser
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.all(6),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: isUser
                                    ? Colors.deepPurple
                                    : Colors.grey[200],
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                msg["content"] ?? "",
                                style: TextStyle(
                                  color: isUser ? Colors.white : Colors.black87,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    ////////////////////////////////////////////////////////////
                    /// INPUT STYLE CHATGPT 🔥
                    ////////////////////////////////////////////////////////////
                    SafeArea(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border(
                            top: BorderSide(color: Colors.grey.shade300),
                          ),
                        ),
                        child: Row(
                          children: [
                            ////////////////////////////////////////////////////
                            /// TEXTFIELD STYLÉ
                            ////////////////////////////////////////////////////
                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(25),
                                  border: Border.all(
                                    color: inputFocusNode.hasFocus
                                        ? Colors.deepPurple
                                        : Colors.grey.shade400,
                                    width: 1.5,
                                  ),
                                ),
                                child: TextField(
                                  controller: chatController,
                                  focusNode: inputFocusNode,
                                  maxLines: null, // 🔥 auto expand
                                  onTap: () {
                                    setModalState(() {}); // refresh border
                                  },
                                  decoration: const InputDecoration(
                                    hintText: "Pose ta question...",
                                    contentPadding: EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 12),
                                    border: InputBorder.none,
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(width: 8),

                            ////////////////////////////////////////////////////
                            /// SEND BUTTON
                            ////////////////////////////////////////////////////
                            IconButton(
                              icon: isLoadingChat
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2),
                                    )
                                  : const Icon(Icons.send,
                                      color: Colors.deepPurple),
                              onPressed: isLoadingChat
                                  ? null
                                  : () async {
                                      await sendMessageToChat();
                                      setModalState(() {});
                                    },
                            )
                          ],
                        ),
                      ),
                    )
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

////////////////////////////////////////////////////////////
  /// FETCH DATA
////////////////////////////////////////////////////////////
  Future<void> fetchArticle() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final data = await ApiService.fetchArticle(
        url: widget.url,
        theme: widget.theme,
        provider: widget.provider,
      );

      setState(() {
        article = data;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  /////////////////////////////////////////////////////////////
  ///
  String getFullArticleText() {
    try {
      if (article != null && article!.childrenDom != null) {
        return (article!.childrenDom as List)
            .map((e) => e['content'] ?? '')
            .join("\n\n");
      }

      return article!.titre ?? '';
    } catch (e) {
      return article!.titre ?? '';
    }
  }

  void openSelectTextModal() {
    final text = getFullArticleText();

    String? selectedText; // 🔥 texte sélectionné

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) {
        return DraggableScrollableSheet(
          expand: false,
          builder: (context, controller) {
            return StatefulBuilder(
              builder: (context, setStateModal) {
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      ////////////////////////////////////////////////////////////
                      /// HEADER
                      ////////////////////////////////////////////////////////////
                      Row(
                        children: [
                          const Icon(Icons.copy, color: Colors.deepPurple),
                          const SizedBox(width: 10),
                          const Text(
                            "Sélectionner / Traduire",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () => Navigator.pop(context),
                          )
                        ],
                      ),

                      const Divider(),

                      ////////////////////////////////////////////////////////////
                      /// TEXT SELECTABLE
                      ////////////////////////////////////////////////////////////
                      Expanded(
                        child: SingleChildScrollView(
                          controller: controller,
                          child: SelectableText(
                            text,
                            style: const TextStyle(fontSize: 16, height: 1.5),

                            ////////////////////////////////////////////////////////////
                            /// 🔥 CAPTURE SELECTION
                            ////////////////////////////////////////////////////////////
                            onSelectionChanged: (selection, cause) {
                              final selected = selection.textInside(text);

                              setStateModal(() {
                                selectedText =
                                    selected.isNotEmpty ? selected : null;
                              });
                            },
                          ),
                        ),
                      ),

                      ////////////////////////////////////////////////////////////
                      /// BUTTONS
                      ////////////////////////////////////////////////////////////
                      Row(
                        children: [
                          ////////////////////////////////////////////////////////
                          /// COPY
                          ////////////////////////////////////////////////////////
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () {
                                Clipboard.setData(ClipboardData(text: text));

                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text("📋 Texte copié"),
                                    duration: Duration(seconds: 1),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.copy),
                              label: const Text("Copier tout"),
                            ),
                          ),

                          const SizedBox(width: 10),

                          ////////////////////////////////////////////////////////
                          /// 🔥 TRANSLATE
                          ////////////////////////////////////////////////////////
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.deepPurple,
                              ),

                              ////////////////////////////////////////////////////////
                              /// 🔥 LOGIQUE
                              ////////////////////////////////////////////////////////
                              onPressed: () async {
                                final textToTranslate = selectedText ??
                                    text; // 🔥 priorité sélection

                                await openGoogleTranslate(textToTranslate);

                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text("🌍 Traduction en cours..."),
                                    duration: Duration(seconds: 1),
                                  ),
                                );
                              },

                              icon: const Icon(Icons.translate),
                              label: Text(
                                selectedText != null
                                    ? "Traduire sélection"
                                    : "Traduire tout",
                                style: const TextStyle(
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

////////////////////////////////////////////////////////////
  /// TEXTE GLOBAL POUR TTS
////////////////////////////////////////////////////////////
  String getFullText() {
    if (article == null) return "";

    return article!.childrenDom.map((e) => e['content'].toString()).join(" ");
  }

  Future<void> openArticle() async {
    final Uri uri = Uri.parse(widget.url);

    if (!await launchUrl(uri)) {
      throw Exception("Impossible d'ouvrir ${widget.url}");
    }
  }

  Future<void> openArticleByNavigationExterne() async {
    final Uri uri = Uri.parse(widget.url);

    if (!await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    )) {
      throw Exception("Impossible d'ouvrir ${widget.url}");
    }
  }

////////////////////////////////////////////////////////////
  /// MENU
////////////////////////////////////////////////////////////
  void openActionMenu() async {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 20),
              ListTile(
                leading: const Icon(Icons.list, color: Colors.deepPurple),
                title:
                    const Text("Consulter l'article d'origine (Navig interne)"),
                onTap: () {
                  Navigator.pop(context);
                  openArticle();
                },
              ),
              const SizedBox(height: 20),
              ListTile(
                leading: const Icon(Icons.list, color: Colors.deepPurple),
                title:
                    const Text("Consulter l'article d'origine (Navig externe)"),
                onTap: () {
                  Navigator.pop(context);
                  openArticleByNavigationExterne();
                },
              ),
              const SizedBox(height: 20),
              ListTile(
                  leading: const Icon(Icons.copy, color: Colors.deepPurple),
                  title: const Text("Sélectionner tout le texte"),
                  onTap: () {
                    Navigator.pop(context);
                    openSelectTextModal();
                  }),
              const SizedBox(height: 20),
              ListTile(
                leading:
                    const Icon(Icons.text_fields, color: Colors.deepPurple),
                title: const Text("Taille du texte"),
                onTap: () {
                  Navigator.pop(context);
                  openFontSizeModal();
                },
              ),
            ],
          ),
        );
      },
    );
  }

////////////////////////////////////////////////////////////
  /// RENDER DOM
  /*
     👉 SelectableRegion :
        gère la sélection globale
        permet multi-paragraphes
        active le menu (copy, select all)
        👉 Text reste simple → meilleure perf que SelectableText
    */
////////////////////////////////////////////////////////////

  Widget buildContent() {
    if (article == null) return const SizedBox();

    return SelectableRegion(
      focusNode: FocusNode(),
      selectionControls: materialTextSelectionControls,
      onSelectionChanged: (SelectedContent? content) {
        setState(() {
          selectedText = content?.plainText.trim();
        });
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: article!.childrenDom.map<Widget>((item) {
          switch (item['balise']) {
            ////////////////////////////////////////////////////////////
            /// TITRE H2
            ////////////////////////////////////////////////////////////

            case 'h2':
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  item['content'] ?? '',
                  style: TextStyle(
                    fontSize: 20 * fontScale,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              );

            ////////////////////////////////////////////////////////////
            /// IMAGE
            ////////////////////////////////////////////////////////////

            case 'img':
              final imageUrl = item['content']?.toString() ?? '';
              final altText = item['altContent']?.toString() ?? '';

              if (imageUrl.isEmpty) {
                return const SizedBox.shrink();
              }

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        imageUrl,
                        width: double.infinity,
                        fit: BoxFit.contain,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) {
                            return child;
                          }

                          return Container(
                            width: double.infinity,
                            height: 200,
                            color: Colors.grey.shade100,
                            alignment: Alignment.center,
                            child: const CircularProgressIndicator(
                              color: Colors.deepPurple,
                            ),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            width: double.infinity,
                            height: 180,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.broken_image_outlined,
                                  size: 45,
                                  color: Colors.grey,
                                ),
                                SizedBox(height: 8),
                                Text(
                                  "Image indisponible",
                                  style: TextStyle(color: Colors.grey),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),

                    ////////////////////////////////////////////////////
                    /// DESCRIPTION IMAGE (ALT)
                    ////////////////////////////////////////////////////

                    if (altText.trim().isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          altText,
                          style: TextStyle(
                            fontSize: 12 * fontScale,
                            color: Colors.grey.shade600,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                  ],
                ),
              );

            ////////////////////////////////////////////////////////////
            /// PARAGRAPHE
            ////////////////////////////////////////////////////////////

            case 'p':
            default:
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  item['content'] ?? '',
                  style: TextStyle(
                    fontSize: 15 * fontScale,
                    height: 1.5,
                    color: Colors.grey.shade800,
                  ),
                ),
              );
          }
        }).toList(),
      ),
    );
  }

////////////////////////////////////////////////////////////
  /// UI
////////////////////////////////////////////////////////////
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Article",
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            )),
        backgroundColor: Colors.blue,
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert),
            color: Colors.white,
            onPressed: openActionMenu,
          ),
          IconButton(
            tooltip: "ChatBot",
            icon: const Icon(Icons.smart_toy),
            color: Colors.white,
            onPressed: openChatModal,
          ),
          IconButton(
            tooltip: "rafraîchir le contenu de l'article",
            icon: const Icon(Icons.refresh),
            color: Colors.white,
            onPressed: fetchArticle,
          ),
          IconButton(
            tooltip: "Favoris l'article",
            icon: Icon(
              isFavorite ? Icons.favorite : Icons.favorite_border,
              color: Colors.red,
            ),
            onPressed: toggleFavorite,
          ),
          IconButton(
            tooltip: "Translation l'article avec GoogleTranslate",
            icon: const Icon(Icons.translate),
            color: Colors.white,
            onPressed: selectedText == null
                ? null
                : () async {
                    await openGoogleTranslate(selectedText!);
                  },
          ),
          ////////////////////////////////////////////////////////////
          /// 🔥 RÉSUMÉ IA
          ////////////////////////////////////////////////////////////

          ////////////////////////////////////////////////////////////
          /// 🔥 RÉSUMÉ INTELLIGENT IA
////////////////////////////////////////////////////////////

          IconButton(
            tooltip: "Résumer l'article avec l'IA",
            icon: isLoadingSummary
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(
                    Icons.auto_awesome,
                    color: Colors.white,
                  ),
            onPressed: isLoadingSummary || isLoading || article == null
                ? null
                : openSummaryModelModal,
          ),
        ],
      ),

////////////////////////////////////////////////////////////
      /// BODY
////////////////////////////////////////////////////////////
      body: isLoading
          ? const ArticleSkeleton()
          : article == null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text("Erreur chargement"),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: fetchArticle,
                        child: const Text("Réessayer"),
                      ),
                    ],
                  ),
                )
              : SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ////////////////////////////////////////////////////////////
                      /// IMAGE
                      ////////////////////////////////////////////////////////////
                      Stack(
                        children: [
                          Image.network(
                            article!.image,
                            width: double.infinity,
                            height: 250,
                            fit: BoxFit.cover,
                          ),
                          Container(
                            height: 250,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.black.withOpacity(0.7),
                                  Colors.transparent
                                ],
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 16,
                            left: 16,
                            right: 16,
                            child: Text(
                              article!.titre,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 22 * fontScale,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          )
                        ],
                      ),

                      ////////////////////////////////////////////////////////////
                      /// META
                      ////////////////////////////////////////////////////////////
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Text(article!.time),
                            const Spacer(),
                            Text(widget.provider),
                          ],
                        ),
                      ),

                      ////////////////////////////////////////////////////////////
                      /// CONTENT
                      ////////////////////////////////////////////////////////////
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: buildContent(),
                      ),

                      const SizedBox(height: 80),
                    ],
                  ),
                ),

////////////////////////////////////////////////////////////
      /// 🔥 FLOATING AUDIO PLAYER
////////////////////////////////////////////////////////////
      bottomNavigationBar: article == null
          ? null
          : Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                  )
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  /// 🔥 FAKE PROGRESS
                  LinearProgressIndicator(
                    value: isSpeaking ? null : 0,
                    backgroundColor: Colors.grey.shade300,
                    color: Colors.deepPurple,
                  ),

                  const SizedBox(height: 8),

                  Row(
                    children: [
                      const Icon(Icons.multitrack_audio,
                          color: Colors.deepPurple),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          article!.titre,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          isSpeaking ? Icons.pause_circle : Icons.play_circle,
                          size: 32,
                          color: Colors.deepPurple,
                        ),
                        onPressed: () async {
                          if (isSpeaking) {
                            await TTSService.pause();
                          } else {
                            await TTSService.speak(getFullText());
                          }

                          setState(() {
                            isSpeaking = !isSpeaking;
                          });
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.stop_circle,
                            size: 32, color: Colors.red),
                        onPressed: () async {
                          await TTSService.stop();

                          setState(() {
                            isSpeaking = false;
                          });
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }
}
