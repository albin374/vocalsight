import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

class YoutubeVoiceScreen extends StatefulWidget {
  const YoutubeVoiceScreen({super.key});

  @override
  State<YoutubeVoiceScreen> createState() => _YoutubeVoiceScreenState();
}

class _YoutubeVoiceScreenState extends State<YoutubeVoiceScreen> {
  final stt.SpeechToText _speech = stt.SpeechToText();
  final FlutterTts _flutterTts = FlutterTts();
  final TextEditingController _searchController = TextEditingController();
  final YoutubeExplode _youtubeExplode = YoutubeExplode();

  bool _isListening = false;
  bool _hasSpokenPageName = false;
  String _statusMessage = 'Tap microphone to search YouTube with voice';
  List<Map<String, String>> _searchHistory = [];
  List<Video> _searchResults = [];
  YoutubePlayerController? _playerController;
  bool _isListeningForCommand = false;

  @override
  void initState() {
    super.initState();
    _initializeTts();
    _initializeSpeech();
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
    await _flutterTts.speak('You are now at the YouTube voice search');
  }

  Future<void> _initializeTts() async {
    await _flutterTts.setLanguage("en-US");
    await _flutterTts.setSpeechRate(0.5);
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setPitch(1.0);
  }

  Future<void> _initializeSpeech() async {
    await _speech.initialize(
      onStatus: (status) => debugPrint('Speech status: $status'),
      onError: (error) => debugPrint('Speech error: $error'),
    );
  }

  Future<void> _speak(String text) async {
    await _flutterTts.speak(text);
  }

  Future<void> _startListening() async {
    if (!_speech.isAvailable) {
      await _speak('Speech recognition not available');
      return;
    }

    setState(() {
      _isListening = true;
      _statusMessage = 'Listening... Say what you want to search';
    });

    await _speak('What do you want to search on YouTube?');

    await _speech.listen(
      onResult: (result) {
        final recognizedText = result.recognizedWords;

        setState(() {
          _searchController.text = recognizedText;
        });

        if (result.finalResult) {
          _stopListening();
          _searchYouTube(recognizedText);
        }
      },
      listenFor: const Duration(seconds: 10),
      pauseFor: const Duration(seconds: 3),
    );
  }

  Future<void> _stopListening() async {
    await _speech.stop();
    setState(() {
      _isListening = false;
    });
  }

  Future<void> _searchYouTube(String query) async {
    if (query.trim().isEmpty) {
      await _speak('Please enter a search query');
      return;
    }

    setState(() {
      _statusMessage = 'Searching YouTube for: $query';
      _searchHistory.insert(0, {
        'query': query,
        'time': DateTime.now().toString().substring(11, 16),
      });
      if (_searchHistory.length > 10) {
        _searchHistory = _searchHistory.sublist(0, 10);
      }
    });

    await _speak('Searching YouTube for $query');

    try {
      final searchResults = await _youtubeExplode.search.search(query);

      setState(() {
        _searchResults = searchResults.take(10).toList();
        _statusMessage = 'Found ${_searchResults.length} results for: $query';
      });

      await _speak('Found ${_searchResults.length} videos');
    } catch (e) {
      debugPrint('Search error: $e');
      setState(() {
        _statusMessage = 'Error searching YouTube';
      });
      await _speak('Could not search YouTube. Please try again');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Search error: $e')),
        );
      }
    }
  }

  void _playVideo(Video video) {
    _playerController?.dispose();

    final videoId = video.id.value;

    setState(() {
      _playerController = YoutubePlayerController(
        initialVideoId: videoId,
        flags: const YoutubePlayerFlags(
          autoPlay: true,
          mute: false,
          enableCaption: true,
        ),
      );
    });

    _speak('Playing ${video.title}');
  }

  Future<void> _startCommandListening() async {
    if (!_speech.isAvailable) {
      await _speak('Speech recognition not available');
      return;
    }

    setState(() {
      _isListeningForCommand = true;
      _statusMessage = 'Listening for command...';
    });

    await _speak('Say a command like play, pause, stop, or next video');

    await _speech.listen(
      onResult: (result) {
        final recognizedText = result.recognizedWords.toLowerCase();

        if (result.finalResult) {
          _stopCommandListening();
          _handleVoiceCommand(recognizedText);
        }
      },
      listenFor: const Duration(seconds: 8),
      pauseFor: const Duration(seconds: 2),
    );
  }

  Future<void> _stopCommandListening() async {
    await _speech.stop();
    setState(() {
      _isListeningForCommand = false;
      _statusMessage = 'Command recognized';
    });
  }

  Future<void> _handleVoiceCommand(String command) async {
    if (_playerController == null) {
      await _speak('No video is playing');
      return;
    }

    if (command.contains('play') || command.contains('resume')) {
      _playerController!.play();
      await _speak('Playing video');
      setState(() {
        _statusMessage = 'Video playing';
      });
    } else if (command.contains('pause') || command.contains('stop')) {
      _playerController!.pause();
      await _speak('Video paused');
      setState(() {
        _statusMessage = 'Video paused';
      });
    } else if (command.contains('mute')) {
      _playerController!.mute();
      await _speak('Video muted');
      setState(() {
        _statusMessage = 'Video muted';
      });
    } else if (command.contains('unmute') || command.contains('sound on')) {
      _playerController!.unMute();
      await _speak('Video unmuted');
      setState(() {
        _statusMessage = 'Video unmuted';
      });
    } else if (command.contains('next')) {
      if (_searchResults.isNotEmpty) {
        final nextVideo = _searchResults[0];
        _playVideo(nextVideo);
        _searchResults.removeAt(0);
      } else {
        await _speak('No more videos in queue');
      }
    } else {
      await _speak(
          'Command not recognized. Try play, pause, stop, mute, unmute, or next');
    }
  }

  void _openYouTubeHome() async {
    await _speak('Opening YouTube home');
    _searchController.text = '';
    setState(() {
      _searchResults.clear();
      _statusMessage = 'Tap microphone to search YouTube with voice';
    });
  }

  @override
  void dispose() {
    _speech.stop();
    _flutterTts.stop();
    _searchController.dispose();
    _playerController?.dispose();
    _youtubeExplode.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return YoutubePlayerBuilder(
      player: YoutubePlayer(
        controller: _playerController ??
            YoutubePlayerController(
              initialVideoId: '',
              flags: const YoutubePlayerFlags(
                autoPlay: false,
                mute: false,
              ),
            ),
        showVideoProgressIndicator: true,
        progressIndicatorColor: Colors.red,
      ),
      builder: (context, player) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('YouTube Voice Search'),
            backgroundColor: Colors.red,
          ),
          body: Stack(
            children: [
              Column(
                children: [
                  if (_playerController != null) player,
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_playerController == null) ...[
                            const SizedBox(height: 10),
                            Icon(Icons.youtube_searched_for,
                                size: 80, color: Colors.red),
                            const SizedBox(height: 20),
                            Text(
                              'YouTube Voice Search',
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.bold),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Search and watch YouTube videos in-app',
                              style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey.shade600),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 20),
                          ],
                          Card(
                            color: Colors.red.shade50,
                            child: Padding(
                              padding: const EdgeInsets.all(12.0),
                              child: Text(
                                _statusMessage,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 14),
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(12.0),
                              child: Column(
                                children: [
                                  TextField(
                                    controller: _searchController,
                                    decoration: InputDecoration(
                                      hintText: 'Type or speak your search',
                                      border: const OutlineInputBorder(),
                                      prefixIcon: const Icon(Icons.search),
                                      suffixIcon: IconButton(
                                        icon: Icon(
                                          _isListening
                                              ? Icons.mic
                                              : Icons.mic_none,
                                          color: _isListening
                                              ? Colors.red
                                              : Colors.grey,
                                        ),
                                        onPressed: _isListening
                                            ? _stopListening
                                            : _startListening,
                                        tooltip: 'Voice search',
                                      ),
                                    ),
                                    onSubmitted: _searchYouTube,
                                  ),
                                  const SizedBox(height: 12),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton.icon(
                                      onPressed: () =>
                                          _searchYouTube(_searchController.text),
                                      icon: const Icon(Icons.search),
                                      label: const Text('Search YouTube'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.red,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.all(16),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          Card(
                            elevation: 4,
                            child: InkWell(
                              onTap:
                                  _isListening ? _stopListening : _startListening,
                              child: Container(
                                padding: const EdgeInsets.all(24),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  gradient: LinearGradient(
                                    colors: _isListening
                                        ? [
                                            Colors.orange.shade300,
                                            Colors.red.shade400
                                          ]
                                        : [
                                            Colors.red.shade300,
                                            Colors.red.shade600
                                          ],
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Icon(
                                      _isListening
                                          ? Icons.mic
                                          : Icons.mic_none,
                                      size: 60,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      _isListening
                                          ? 'Listening...'
                                          : 'Tap to Voice Search',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          const Text(
                            'Quick Actions',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: _openYouTubeHome,
                                  icon: const Icon(Icons.home),
                                  label: const Text('YouTube Home'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red.shade700,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.all(16),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: _playerController != null
                                      ? (_isListeningForCommand
                                          ? _stopCommandListening
                                          : _startCommandListening)
                                      : null,
                                  icon: Icon(
                                    _isListeningForCommand
                                        ? Icons.mic_off
                                        : Icons.keyboard_voice,
                                  ),
                                  label: const Text('Voice Control'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: _isListeningForCommand
                                        ? Colors.orange
                                        : Colors.blue.shade700,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.all(16),
                                    disabledBackgroundColor:
                                        Colors.grey.shade400,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          if (_playerController != null) ...[
                            Card(
                              color: Colors.blue.shade50,
                              child: Padding(
                                padding: const EdgeInsets.all(12.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(Icons.lightbulb_outline,
                                            color: Colors.blue.shade700),
                                        const SizedBox(width: 8),
                                        Text(
                                          'Voice Commands Available',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.blue.shade900,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      '• "Play" or "Resume" - Resume playback\n'
                                      '• "Pause" or "Stop" - Pause video\n'
                                      '• "Mute" - Mute audio\n'
                                      '• "Unmute" or "Sound on" - Unmute audio\n'
                                      '• "Next" - Play next video from results',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: Colors.blue.shade800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                          ],
                          if (_searchResults.isNotEmpty) ...[
                            const Text(
                              'Search Results',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 12),
                            ListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: _searchResults.length,
                              itemBuilder: (context, index) {
                                final video = _searchResults[index];
                                return Card(
                                  child: ListTile(
                                    leading: video.thumbnails.mediumResUrl
                                            .isNotEmpty
                                        ? Image.network(
                                            video.thumbnails.mediumResUrl,
                                            width: 80,
                                            height: 60,
                                            fit: BoxFit.cover,
                                            errorBuilder:
                                                (context, error, stackTrace) {
                                              return Container(
                                                width: 80,
                                                height: 60,
                                                color: Colors.grey.shade300,
                                                child: const Icon(
                                                    Icons.video_library),
                                              );
                                            },
                                          )
                                        : Container(
                                            width: 80,
                                            height: 60,
                                            color: Colors.grey.shade300,
                                            child:
                                                const Icon(Icons.video_library),
                                          ),
                                    title: Text(
                                      video.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    subtitle: Text(
                                      '${video.author}\n${video.duration}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                    trailing: IconButton(
                                      icon: const Icon(
                                          Icons.play_circle_filled,
                                          color: Colors.red),
                                      onPressed: () => _playVideo(video),
                                    ),
                                    onTap: () => _playVideo(video),
                                  ),
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
