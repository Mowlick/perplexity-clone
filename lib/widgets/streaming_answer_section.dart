import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:perplexity/services/perplexity_service.dart';
import 'package:perplexity/theme/appcolors.dart';
import 'package:shimmer/shimmer.dart';
import 'package:url_launcher/url_launcher.dart';

class StreamingAnswerSection extends StatefulWidget {
  const StreamingAnswerSection({super.key});

  @override
  State<StreamingAnswerSection> createState() => _StreamingAnswerSectionState();
}

class _StreamingAnswerSectionState extends State<StreamingAnswerSection> {
  String _streamingAnswer = "";
  List<Map<String, dynamic>> _sources = [];
  List<Map<String, dynamic>> _images = [];
  List<Map<String, dynamic>> _steps = [];
  Map<String, dynamic> _answerMetadata = {};
  bool _isStreaming = false;
  bool _isComplete = false;

  StreamSubscription? _answerTokenSubscription;
  StreamSubscription? _answerCompleteSubscription;
  StreamSubscription? _sourcesSubscription;
  StreamSubscription? _imagesSubscription;
  StreamSubscription? _stepsSubscription;
  StreamSubscription? _errorSubscription;

  @override
  void initState() {
    // Add this at the beginning of initState
    final service = PerplexityService();
    _streamingAnswer = service.currentAnswer;
    _sources = service.currentSources;
    _images = service.currentImages;
    _steps = service.currentSteps;
    _answerMetadata = service.currentMetadata;
    _isStreaming = service.isStreaming;
    _isComplete = service.isComplete;
    super.initState();
    _setupStreams();
  }

  void _setupStreams() {
    // Listen to streaming answer tokens
    _answerTokenSubscription =
        PerplexityService().answerTokenStream.listen((token) {
      if (mounted) {
        setState(() {
          _streamingAnswer += token;
          _isStreaming = true;
        });
      }
    });

    // Listen to answer completion
    _answerCompleteSubscription =
        PerplexityService().answerCompleteStream.listen((metadata) {
      if (mounted) {
        setState(() {
          _answerMetadata = metadata;
          _isStreaming = false;
          _isComplete = true;
        });
      }
    });

    // Listen to sources
    _sourcesSubscription = PerplexityService().sourcesStream.listen((data) {
      if (mounted) {
        setState(() {
          _sources = List<Map<String, dynamic>>.from(data['sources'] ?? []);
        });
      }
    });

    // Listen to images
    _imagesSubscription = PerplexityService().imagesStream.listen((data) {
      if (mounted) {
        setState(() {
          _images = List<Map<String, dynamic>>.from(data['images'] ?? []);
        });
      }
    });

    // Listen to steps
    _stepsSubscription = PerplexityService().stepsStream.listen((data) {
      if (mounted) {
        setState(() {
          _steps = List<Map<String, dynamic>>.from(data['steps'] ?? []);
        });
      }
    });

    // Listen to errors
    _errorSubscription = PerplexityService().errorStream.listen((error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error)),
        );
      }
    });
  }

  @override
  void dispose() {
    _answerTokenSubscription?.cancel();
    _answerCompleteSubscription?.cancel();
    _sourcesSubscription?.cancel();
    _imagesSubscription?.cancel();
    _stepsSubscription?.cancel();
    _errorSubscription?.cancel();
    super.dispose();
  }

  Widget _buildSourceCard(Map<String, dynamic> source, Color accentColor) {
    return GestureDetector(
      onTap: () => _launchUrl(source['url']),
      child: Container(
        width: 200,
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.searchBarBorder, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: accentColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                  child: Center(
                    child: Text(
                      source['icon'] ??
                          source['domain']?.substring(0, 1).toUpperCase() ??
                          'S',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    source['domain'] ?? 'Source',
                    style: const TextStyle(
                      color: AppColors.tertiaryText,
                      fontSize: 12,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              source['title'] ?? 'Untitled',
              style: const TextStyle(
                color: AppColors.primaryText,
                fontSize: 13,
                fontWeight: FontWeight.w400,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImageCard(Map<String, dynamic> image, Color accentColor) {
    return GestureDetector(
      onTap: () => _launchUrl(image['url']),
      child: Container(
        width: 160,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.searchBarBorder, width: 1),
        ),
        child: Stack(
          children: [
            // Image placeholder or actual image
            Container(
              height: 200,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: LinearGradient(
                  colors: [
                    accentColor.withValues(alpha: 0.3),
                    accentColor.withValues(alpha: 0.1),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: image['url'] != null && image['url'].isNotEmpty
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        image['url'],
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              gradient: LinearGradient(
                                colors: [
                                  accentColor.withValues(alpha: 0.3),
                                  accentColor.withValues(alpha: 0.1),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                          );
                        },
                      ),
                    )
                  : null,
            ),
            Positioned(
              bottom: 8,
              left: 8,
              right: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  image['source'] ?? 'Image',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShimmerSourceCard() {
    return Shimmer.fromColors(
      baseColor: AppColors.cardColor,
      highlightColor: AppColors.hoverColor,
      child: Container(
        width: 200,
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.cardColor,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 16,
                  height: 16,
                  color: Colors.white,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(height: 12, color: Colors.white),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(height: 13, width: double.infinity, color: Colors.white),
            const SizedBox(height: 4),
            Container(height: 13, width: 120, color: Colors.white),
          ],
        ),
      ),
    );
  }

  Widget _buildShimmerLines(int count) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.generate(
        count,
        (index) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: Shimmer.fromColors(
            baseColor: AppColors.cardColor,
            highlightColor: AppColors.hoverColor,
            child: Container(
              height: 16,
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.cardColor,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _launchUrl(String url) async {
    if (url.isNotEmpty) {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Source cards section - Perplexity style
        if (_sources.isNotEmpty) ...[
          SizedBox(
            height: 100,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _sources.length,
              itemBuilder: (context, index) {
                final source = _sources[index];
                final colors = [
                  AppColors.wikipediaColor,
                  AppColors.britannicaColor,
                  AppColors.linkedinColor,
                  AppColors.pmIndiaColor,
                  AppColors.instagramColor,
                  AppColors.worldbankColor
                ];
                final accentColor = colors[index % colors.length];

                return _buildSourceCard(source, accentColor);
              },
            ),
          ),
          const SizedBox(height: 20),
        ],

        // Image carousel section
        if (_images.isNotEmpty) ...[
          SizedBox(
            height: 200,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _images.length,
              itemBuilder: (context, index) {
                final image = _images[index];
                final colors = [
                  AppColors.pmIndiaColor,
                  AppColors.worldbankColor,
                  AppColors.electionsColor,
                  AppColors.britannicaColor,
                  AppColors.wikipediaColor
                ];
                final accentColor = colors[index % colors.length];

                return _buildImageCard(image, accentColor);
              },
            ),
          ),
          const SizedBox(height: 30),
        ],

        // Answer content - Perplexity style with streaming
        if (_isStreaming || _isComplete) ...[
          MarkdownBody(
            data: _streamingAnswer,
            styleSheet:
                MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
              codeblockDecoration: BoxDecoration(
                color: AppColors.cardColor,
                borderRadius: BorderRadius.circular(10),
              ),
              code: const TextStyle(fontSize: 16),
              p: const TextStyle(
                fontSize: 16,
                height: 1.6,
                color: AppColors.primaryText,
              ),
              h2: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.primaryText,
              ),
            ),
          ),
          if (_isStreaming) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor:
                        AlwaysStoppedAnimation<Color>(AppColors.submitButton),
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  "Generating answer...",
                  style: TextStyle(
                    color: AppColors.tertiaryText,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ],
          if (_isComplete && _sources.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              "${_sources.length} sources used",
              style: const TextStyle(
                color: AppColors.tertiaryText,
                fontSize: 12,
              ),
            ),
          ],
        ] else if (_sources.isEmpty && _images.isEmpty) ...[
          _buildShimmerLines(8),
        ],

        // Action buttons - Perplexity style
        if (_isComplete) ...[
          const SizedBox(height: 30),
          Row(
            children: [
              _buildActionButton(Icons.share_outlined, "Share"),
              const SizedBox(width: 16),
              _buildActionButton(Icons.file_download_outlined, "Export"),
              const SizedBox(width: 16),
              _buildActionButton(Icons.edit_outlined, "Rewrite"),
              const Spacer(),
              _buildActionButton(Icons.thumb_up_outlined, ""),
              const SizedBox(width: 12),
              _buildActionButton(Icons.thumb_down_outlined, ""),
              const SizedBox(width: 12),
              _buildActionButton(Icons.copy_outlined, ""),
              const SizedBox(width: 12),
              _buildActionButton(Icons.more_horiz, ""),
            ],
          ),
        ],

        // Related questions section - Perplexity style
        if (_isComplete && _answerMetadata['related_questions'] != null) ...[
          const SizedBox(height: 40),
          const Row(
            children: [
              Icon(
                Icons.view_list_outlined,
                color: AppColors.tertiaryText,
                size: 18,
              ),
              SizedBox(width: 8),
              Text(
                "Related",
                style: TextStyle(
                  color: AppColors.primaryText,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ...List.generate(
            (_answerMetadata['related_questions'] as List).length,
            (index) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _buildRelatedQuestion(
                (_answerMetadata['related_questions'] as List)[index],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildActionButton(IconData icon, String label) {
    return GestureDetector(
      onTap: () {
        // Handle action
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: AppColors.tertiaryText,
            size: 18,
          ),
          if (label.isNotEmpty) ...[
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.tertiaryText,
                fontSize: 14,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRelatedQuestion(String question) {
    return GestureDetector(
      onTap: () {
        PerplexityService().sendQuery(question);
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Text(
                question,
                style: const TextStyle(
                  color: AppColors.primaryText,
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
            const Icon(
              Icons.add,
              color: AppColors.tertiaryText,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}
