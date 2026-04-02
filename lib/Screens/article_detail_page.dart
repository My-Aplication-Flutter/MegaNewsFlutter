import 'package:flutter/material.dart';
import './../Models/ArticleDetail.dart';
import './../Services/api_service.dart';
import './../Services/tts_service.dart';
import './../Widgets/article_skeleton.dart';
import 'package:url_launcher/url_launcher.dart';

class ArticleDetailPage extends StatefulWidget {
  final String url;
  final String theme;
  final String provider;

  const ArticleDetailPage({
    super.key,
    required this.url,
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

////////////////////////////////////////////////////////////
  /// INIT
////////////////////////////////////////////////////////////
  @override
  void initState() {
    super.initState();
    fetchArticle();
    TTSService.init();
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

////////////////////////////////////////////////////////////
  /// TEXTE GLOBAL POUR TTS
////////////////////////////////////////////////////////////
  String getFullText() {
    if (article == null) return "";

    return article!.childrenDom.map((e) => e['content'].toString()).join(" ");
  }

  openChatModal() {}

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: article!.childrenDom.map<Widget>((item) {
          switch (item['balise']) {
            case 'h2':
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  item['content'],
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              );

            case 'p':
            default:
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  item['content'],
                  style: TextStyle(
                    fontSize: 15,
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

  Widget buildContentBis() {
    if (article == null) return const SizedBox();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: article!.childrenDom.map<Widget>((item) {
        switch (item['balise']) {
          case 'h2':
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: SelectableText(
                item['content'],
                onTap: () {},
                toolbarOptions: const ToolbarOptions(
                  copy: true,
                  selectAll: true,
                ),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            );

          case 'p':
          default:
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: SelectableText(
                item['content'],
                onTap: () {},
                toolbarOptions: const ToolbarOptions(
                  copy: true,
                  selectAll: true,
                ),
                style: TextStyle(
                  fontSize: 15,
                  height: 1.5,
                  color: Colors.grey.shade800,
                ),
              ),
            );
        }
      }).toList(),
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
            icon: const Icon(Icons.smart_toy),
            color: Colors.white,
            onPressed: openChatModal,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            color: Colors.white,
            onPressed: fetchArticle,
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
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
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
