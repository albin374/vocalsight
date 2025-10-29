import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:url_launcher/url_launcher.dart';
import '../models/news_article.dart';
import '../services/news_service.dart';
import '../widgets/voice_assistant_button.dart';

class NewsScreen extends StatefulWidget {
  const NewsScreen({super.key});

  @override
  State<NewsScreen> createState() => _NewsScreenState();
}

class _NewsScreenState extends State<NewsScreen> {
  List<NewsArticle> _articles = [];
  bool _isLoading = false;
  bool _hasSpokenPageName = false;
  String _errorMessage = '';
  final FlutterTts _flutterTts = FlutterTts();
  late stt.SpeechToText _speech;
  bool _isListening = false;
  bool _speechAvailable = false;
  final TextEditingController _searchController = TextEditingController();
  
  // News categories
  final List<String> _categories = [
    'general', 'business', 'entertainment', 'health', 
    'science', 'sports', 'technology'
  ];
  
  String _selectedCategory = 'general';

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _initSpeech();
    _initTts();
    _loadNews();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Announce page name if not already spoken
    if (!_hasSpokenPageName) {
      _announcePageName();
      setState(() {
        _hasSpokenPageName = true;
      });
    }
  }

  Future<void> _announcePageName() async {
    // Add a small delay to ensure TTS is ready
    await Future.delayed(const Duration(milliseconds: 1000));
    await _flutterTts.speak('You are now at the news');
  }

  void _initSpeech() async {
    _speechAvailable = await _speech.initialize(
      onStatus: (status) {},
      onError: (error) {},
    );
    setState(() {});
  }

  // Handle voice commands for categories
  void _handleVoiceCommand(String command) {
    final String lowerCommand = command.toLowerCase();
    
    // Check if command matches any category
    for (String category in _categories) {
      if (lowerCommand.contains(category)) {
        _changeCategory(category);
        
        // After changing category, read the first news article
        Future.delayed(const Duration(seconds: 2), () {
          if (_articles.isNotEmpty) {
            _speakArticle(_articles[0]);
          }
        });
        
        return;
      }
    }
    
    // If no category match, treat as search
    _searchNews(command);
  }

  void _initTts() async {
    await _flutterTts.setLanguage("en-US");
    await _flutterTts.setSpeechRate(0.5);
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setPitch(1.0);
  }

  Future<void> _loadNews() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final newsData = await NewsService.getTopHeadlines(
        category: _selectedCategory,
      );
      
      if (newsData['status'] == 'ok') {
        final List articlesJson = newsData['articles'];
        setState(() {
          _articles = articlesJson
              .map((articleJson) => NewsArticle.fromJson(articleJson))
              .toList();
        });
      } else {
        setState(() {
          _errorMessage = newsData['message'] ?? 'Failed to load news';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error loading news: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _searchNews(String query) async {
    if (query.isEmpty) return;
    
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final newsData = await NewsService.searchNews(query);
      
      if (newsData['status'] == 'ok') {
        final List articlesJson = newsData['articles'];
        setState(() {
          _articles = articlesJson
              .map((articleJson) => NewsArticle.fromJson(articleJson))
              .toList();
        });
      } else {
        setState(() {
          _errorMessage = newsData['message'] ?? 'Failed to search news';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error searching news: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _changeCategory(String category) {
    setState(() {
      _selectedCategory = category;
    });
    _loadNews().then((_) {
      // After loading news, automatically read the first article
      if (_articles.isNotEmpty) {
        Future.delayed(const Duration(milliseconds: 500), () {
          _speakArticle(_articles[0]);
        });
      }
    });
  }

  void _startListening() async {
    if (!_speechAvailable) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Speech recognition not available'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isListening = true;
    });

    await _speech.listen(
      onResult: (result) {
        if (mounted) {
          setState(() {
            _searchController.text = result.recognizedWords;
          });
          
          // If final result, handle as voice command
          if (result.finalResult) {
            _handleVoiceCommand(result.recognizedWords);
            _stopListening();
          }
        }
      },
      listenFor: const Duration(seconds: 10),
      pauseFor: const Duration(seconds: 5),
      listenOptions: stt.SpeechListenOptions(
        partialResults: true,
        cancelOnError: true,
        listenMode: stt.ListenMode.confirmation,
      ),
    );

    // Auto-stop after duration
    Future.delayed(const Duration(seconds: 10), () {
      if (mounted && _isListening) {
        _stopListening();
      }
    });
  }

  void _stopListening() {
    _speech.stop();
    setState(() {
      _isListening = false;
    });
  }

  Future<void> _speakArticle(NewsArticle article) async {
    String textToSpeak = '';
    
    if (article.title != null) {
      textToSpeak += 'Title: ${article.title}. ';
    }
    
    if (article.description != null) {
      textToSpeak += 'Description: ${article.description}. ';
    }
    
    if (article.content != null) {
      textToSpeak += 'Content: ${article.content}. ';
    }
    
    if (textToSpeak.isNotEmpty) {
      await _flutterTts.speak(textToSpeak);
    }
  }

  Future<void> _openArticleInBrowser(NewsArticle article) async {
    if (article.url != null && Uri.parse(article.url!).isAbsolute) {
      try {
        final Uri url = Uri.parse(article.url!);
        if (await canLaunchUrl(url)) {
          await launchUrl(url);
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Could not open the article'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error opening article: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Invalid article URL'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _speech.stop();
    _flutterTts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('News'),
        centerTitle: true,
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            icon: Icon(_isListening ? Icons.mic : Icons.mic_none),
            onPressed: _isListening ? _stopListening : _startListening,
            color: _isListening ? Colors.red : null,
          ),
        ],
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search news...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    _loadNews();
                  },
                ),
                border: const OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(25.0)),
                ),
              ),
              onSubmitted: _searchNews,
            ),
          ),
          
          // Category selector
          SizedBox(
            height: 50,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: _categories.map((category) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4.0),
                  child: ChoiceChip(
                    label: Text(category.toUpperCase()),
                    selected: _selectedCategory == category,
                    onSelected: (selected) {
                      if (selected) {
                        _changeCategory(category);
                      }
                    },
                    selectedColor: Theme.of(context).colorScheme.primary,
                    labelStyle: TextStyle(
                      color: _selectedCategory == category 
                          ? Colors.white 
                          : Theme.of(context).colorScheme.primary,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          
          // News list and voice assistant button
          Expanded(
            child: Column(
              children: [
                // News list
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : _errorMessage.isNotEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(_errorMessage),
                                  ElevatedButton(
                                    onPressed: _loadNews,
                                    child: const Text('Retry'),
                                  ),
                                ],
                              ),
                            )
                          : _articles.isEmpty
                              ? const Center(child: Text('No news articles found'))
                              : ListView.builder(
                                  itemCount: _articles.length,
                                  itemBuilder: (context, index) {
                                    final article = _articles[index];
                                    return Card(
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 16.0,
                                        vertical: 8.0,
                                      ),
                                      child: InkWell(
                                        onTap: () {
                                          _speakArticle(article);
                                        },
                                        child: Padding(
                                          padding: const EdgeInsets.all(16.0),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              if (article.urlToImage != null &&
                                                  article.urlToImage!.isNotEmpty)
                                                ClipRRect(
                                                  borderRadius: BorderRadius.circular(8.0),
                                                  child: Image.network(
                                                    article.urlToImage!,
                                                    height: 200,
                                                    width: double.infinity,
                                                    fit: BoxFit.cover,
                                                    errorBuilder: (context, error, stackTrace) {
                                                      return Container(
                                                        height: 200,
                                                        color: Colors.grey[300],
                                                        child: const Icon(
                                                          Icons.image_not_supported,
                                                          size: 50,
                                                          color: Colors.grey,
                                                        ),
                                                      );
                                                    },
                                                  ),
                                                ),
                                              const SizedBox(height: 12),
                                              if (article.sourceName != null)
                                                Text(
                                                  article.sourceName!,
                                                  style: TextStyle(
                                                    color: Theme.of(context).colorScheme.primary,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              const SizedBox(height: 8),
                                              if (article.title != null)
                                                Text(
                                                  article.title!,
                                                  style: const TextStyle(
                                                    fontSize: 18,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              const SizedBox(height: 8),
                                              if (article.description != null)
                                                Text(
                                                  article.description!,
                                                  maxLines: 3,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              const SizedBox(height: 8),
                                              if (article.publishedAt != null)
                                                Text(
                                                  _formatDate(article.publishedAt!),
                                                  style: const TextStyle(
                                                    color: Colors.grey,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              const SizedBox(height: 8),
                                              Row(
                                                mainAxisAlignment: MainAxisAlignment.end,
                                                children: [
                                                  IconButton(
                                                    icon: const Icon(Icons.volume_up),
                                                    onPressed: () {
                                                      _speakArticle(article);
                                                    },
                                                  ),
                                                  if (article.url != null)
                                                    IconButton(
                                                      icon: const Icon(Icons.open_in_browser),
                                                      onPressed: () {
                                                        _openArticleInBrowser(article);
                                                      },
                                                    ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                ),
                // Voice assistant button at the bottom
                const VoiceAssistantButton(currentScreen: 'news'),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  String _formatDate(String dateString) {
    try {
      final DateTime date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute}';
    } catch (e) {
      return dateString;
    }
  }
}