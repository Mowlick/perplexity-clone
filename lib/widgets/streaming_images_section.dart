import 'package:flutter/material.dart';
import 'package:perplexity/services/perplexity_service.dart';
import 'package:perplexity/theme/appcolors.dart';
import 'package:shimmer/shimmer.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:async';

class StreamingImagesSection extends StatefulWidget {
  const StreamingImagesSection({super.key});

  @override
  State<StreamingImagesSection> createState() => _StreamingImagesSectionState();
}

class _StreamingImagesSectionState extends State<StreamingImagesSection> {
  List<Map<String, dynamic>> _images = [];
  bool _isLoading = true;

  StreamSubscription? _imagesSubscription;

  @override
  void initState() {
    final service = PerplexityService();
    _images = service.currentImages;
    _isLoading = service.currentImages.isEmpty;
    super.initState();
    _setupStreams();
  }

  void _setupStreams() {
    _imagesSubscription = PerplexityService().imagesStream.listen((data) {
      if (mounted) {
        setState(() {
          _images = List<Map<String, dynamic>>.from(data['images'] ?? []);
          _isLoading = _images.isEmpty;
        });
      }
    });
  }

  @override
  void dispose() {
    _imagesSubscription?.cancel();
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

  Widget _buildImageItem(Map<String, dynamic> image, int index) {
    final domain = image['source'] ?? '';
    final title = image['title'] ?? '';
    final imageUrl = image['url'] ?? '';

    return GestureDetector(
      onTap: () => _launchUrl(imageUrl),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: AppColors.searchBarBorder.withValues(alpha: 0.3),
              width: 1),
          color: AppColors.cardColor,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image container
            Expanded(
              flex: 3,
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(12),
                    topRight: Radius.circular(12),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(12),
                    topRight: Radius.circular(12),
                  ),
                  child: imageUrl.isNotEmpty
                      ? Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          headers: {
                            "User-Agent":
                                "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36",
                            "Accept":
                                "image/webp,image/apng,image/jpeg,image/png,image/*,*/*;q=0.8",
                            "Accept-Language": "en-US,en;q=0.9",
                            "Cache-Control": "no-cache",
                            "Pragma": "no-cache",
                          },
                          loadingBuilder: (context, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            return Container(
                              color: AppColors.cardColor,
                              child: Center(
                                child: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    value: loadingProgress.expectedTotalBytes !=
                                            null
                                        ? loadingProgress
                                                .cumulativeBytesLoaded /
                                            loadingProgress.expectedTotalBytes!
                                        : null,
                                    strokeWidth: 2,
                                    color: AppColors.submitButton,
                                  ),
                                ),
                              ),
                            );
                          },
                          errorBuilder: (context, error, stackTrace) {
                            // Log the error for debugging
                            print('Image load error for URL: $imageUrl');
                            print('Error: $error');
                            return Container(
                              color: AppColors.cardColor,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.broken_image_outlined,
                                    color: AppColors.tertiaryText,
                                    size: 32,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    "Image unavailable",
                                    style: TextStyle(
                                      color: AppColors.tertiaryText,
                                      fontSize: 10,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    domain.isNotEmpty
                                        ? domain
                                        : 'Unknown source',
                                    style: TextStyle(
                                      color: AppColors.tertiaryText
                                          .withOpacity(0.7),
                                      fontSize: 8,
                                    ),
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            );
                          },
                        )
                      : Container(
                          color: AppColors.cardColor,
                          child: const Center(
                            child: Icon(
                              Icons.image_outlined,
                              color: AppColors.tertiaryText,
                              size: 32,
                            ),
                          ),
                        ),
                ),
              ),
            ),
            // Source info at bottom
            Container(
              height: 40,
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  // Domain favicon/icon
                  Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: AppColors.submitButton.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Center(
                      child: Text(
                        domain.isNotEmpty ? domain[0].toUpperCase() : 'I',
                        style: const TextStyle(
                          color: AppColors.submitButton,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  // Domain text
                  Expanded(
                    child: Text(
                      domain.isNotEmpty ? domain : 'Unknown source',
                      style: const TextStyle(
                        color: AppColors.tertiaryText,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Filter out invalid images from the list
  List<Map<String, dynamic>> _filterValidImages(
      List<Map<String, dynamic>> images) {
    return images.where((image) {
      final url = image['url'] ?? '';
      if (url.isEmpty) return false;

      // Check if URL is parseable
      try {
        Uri.parse(url);
        return true;
      } catch (e) {
        print('Invalid URL format: $url');
        return false;
      }
    }).toList();
  }

  Widget _buildShimmerImage() {
    return Shimmer.fromColors(
      baseColor: AppColors.cardColor,
      highlightColor: AppColors.hoverColor,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: AppColors.searchBarBorder.withValues(alpha: 0.3),
              width: 1),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final validImages = _filterValidImages(_images);

    // Debug print for troubleshooting
    print(
        'Total images: ${_images.length}, Valid images: ${validImages.length}');
    if (validImages.isNotEmpty) {
      print('First few image URLs:');
      for (int i = 0; i < validImages.length && i < 3; i++) {
        print('${i + 1}: ${validImages[i]['url']}');
      }
    }

    if (_isLoading) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.85,
          ),
          itemCount: 6,
          itemBuilder: (context, index) => _buildShimmerImage(),
        ),
      );
    }

    if (validImages.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(40),
          child: Column(
            children: [
              Icon(
                Icons.image_outlined,
                size: 48,
                color: AppColors.tertiaryText,
              ),
              SizedBox(height: 16),
              Text(
                "No images found",
                style: TextStyle(
                  color: AppColors.tertiaryText,
                  fontSize: 16,
                ),
              ),
              SizedBox(height: 8),
              Text(
                "Images may not be available for this query",
                style: TextStyle(
                  color: AppColors.tertiaryText,
                  fontSize: 12,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.85,
        ),
        itemCount: validImages.length,
        itemBuilder: (context, index) =>
            _buildImageItem(validImages[index], index),
      ),
    );
  }
}
