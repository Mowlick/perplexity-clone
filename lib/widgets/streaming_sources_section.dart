import 'package:flutter/material.dart';
import 'package:perplexity/services/perplexity_service.dart';
import 'package:perplexity/theme/appcolors.dart';
import 'package:shimmer/shimmer.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:async';

class StreamingSourcesSection extends StatefulWidget {
  const StreamingSourcesSection({super.key});

  @override
  State<StreamingSourcesSection> createState() =>
      _StreamingSourcesSectionState();
}

class _StreamingSourcesSectionState extends State<StreamingSourcesSection> {
  List<Map<String, dynamic>> _sources = [];
  bool _isLoading = true;

  StreamSubscription? _sourcesSubscription;

  @override
  void initState() {
    final service = PerplexityService();
    _sources = service.currentSources;
    _isLoading = service.currentSources.isEmpty;
    super.initState();
    _setupStreams();
  }

  void _setupStreams() {
    _sourcesSubscription = PerplexityService().sourcesStream.listen((data) {
      if (mounted) {
        setState(() {
          _sources = List<Map<String, dynamic>>.from(data['sources'] ?? []);
          _isLoading = _sources.isEmpty;
        });
      }
    });
  }

  @override
  void dispose() {
    _sourcesSubscription?.cancel();
    super.dispose();
  }

  Future<void> _launchUrl(String url) async {
    if (url.isNotEmpty) {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      }
    }
  }

  Color _getSourceColor(String domain) {
    if (domain.contains('wikipedia')) return AppColors.wikipediaColor;
    if (domain.contains('britannica')) return AppColors.britannicaColor;
    if (domain.contains('linkedin')) return AppColors.linkedinColor;
    if (domain.contains('pmindia')) return AppColors.pmIndiaColor;
    if (domain.contains('instagram')) return AppColors.instagramColor;
    if (domain.contains('worldbank')) return AppColors.worldbankColor;
    if (domain.contains('elections')) return AppColors.electionsColor;
    if (domain.contains('usnews')) return AppColors.usnewsColor;
    if (domain.contains('aljazeera')) return AppColors.aljazeeraColor;
    if (domain.contains('thestatesman')) return AppColors.statesmanColor;
    return AppColors.submitButton;
  }

  Widget _buildSourceCard(Map<String, dynamic> source, int index) {
    final domain = source['domain'] ?? '';
    final color = _getSourceColor(domain);
    final icon = source['icon'] ?? domain.substring(0, 1).toUpperCase();

    return GestureDetector(
      onTap: () => _launchUrl(source['url']),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.searchBarBorder, width: 1),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Source icon
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Text(
                  icon,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            // Source content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Domain
                  Text(
                    domain,
                    style: const TextStyle(
                      color: AppColors.tertiaryText,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  // Title
                  Text(
                    source['title'] ?? 'Untitled',
                    style: const TextStyle(
                      color: AppColors.primaryText,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  // URL
                  Text(
                    source['url'] ?? '',
                    style: const TextStyle(
                      color: AppColors.tertiaryText,
                      fontSize: 12,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (source['snippet'] != null &&
                      source['snippet'].isNotEmpty) ...[
                    const SizedBox(height: 8),
                    // Snippet
                    Text(
                      source['snippet'],
                      style: const TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 14,
                        height: 1.4,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            // External link icon
            const Icon(
              Icons.open_in_new,
              color: AppColors.tertiaryText,
              size: 16,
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
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cardColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(height: 12, width: 100, color: Colors.white),
                  const SizedBox(height: 8),
                  Container(
                      height: 16, width: double.infinity, color: Colors.white),
                  const SizedBox(height: 4),
                  Container(height: 16, width: 200, color: Colors.white),
                  const SizedBox(height: 8),
                  Container(height: 12, width: 150, color: Colors.white),
                  const SizedBox(height: 8),
                  Container(
                      height: 14, width: double.infinity, color: Colors.white),
                  const SizedBox(height: 4),
                  Container(height: 14, width: 180, color: Colors.white),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Column(
        children: List.generate(
          5,
          (index) => _buildShimmerSourceCard(),
        ),
      );
    }

    if (_sources.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(40),
          child: Column(
            children: [
              Icon(
                Icons.link_outlined,
                size: 48,
                color: AppColors.tertiaryText,
              ),
              SizedBox(height: 16),
              Text(
                "No sources found",
                style: TextStyle(
                  color: AppColors.tertiaryText,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Sources header
        Row(
          children: [
            const Icon(
              Icons.link_outlined,
              color: AppColors.tertiaryText,
              size: 18,
            ),
            const SizedBox(width: 8),
            Text(
              "Sources • ${_sources.length}",
              style: const TextStyle(
                color: AppColors.primaryText,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        // Sources list
        ...List.generate(
          _sources.length,
          (index) => _buildSourceCard(_sources[index], index),
        ),
      ],
    );
  }
}
