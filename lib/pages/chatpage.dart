import 'package:flutter/material.dart';
import 'package:perplexity/services/perplexity_service.dart';
import 'package:perplexity/theme/appcolors.dart';
import 'package:perplexity/widgets/searchmodeselector.dart';
import 'package:perplexity/widgets/streaming_answer_section.dart';
import 'package:perplexity/widgets/streaming_sources_section.dart';
import 'package:perplexity/widgets/streaming_images_section.dart';
import 'package:perplexity/widgets/streaming_steps_section.dart';

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _slideAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  bool _isSearchMode = true;
  final TextEditingController _textController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  String _selectedTab = 'Answer';
  String _currentQuery = '';

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _slideAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOutCubic,
    ));

    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.65,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOutCubic,
    ));

    _fadeAnimation = Tween<double>(
      begin: 1.0,
      end: 0.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.0, 0.3, curve: Curves.easeOut),
    ));
  }

  @override
  void dispose() {
    _animationController.dispose();
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _submitQuery() {
    if (_textController.text.trim().isNotEmpty && _isSearchMode) {
      final query = _textController.text.trim();
      setState(() {
        _currentQuery = query;
        _isSearchMode = false;
        _selectedTab = 'Answer';
      });
      _animationController.forward();
      _focusNode.unfocus();

      // Reset service and send query
      PerplexityService().resetForNewQuery();
      // Send query to server via streaming API
      PerplexityService().sendQuery(query);
    }
  }

  // Modify the _resetToSearchMode method
  void _resetToSearchMode() {
    setState(() {
      _isSearchMode = true;
      _currentQuery = '';
    });
    _animationController.reverse();
    _textController.clear();

    // Reset the service for a completely new search
    PerplexityService().resetForNewQuery();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final screenSize = MediaQuery.of(context).size;

    return Expanded(
      child: Container(
        color: AppColors.background,
        child: Stack(
          children: [
            // Main content area - shows results when not in search mode
            if (!_isSearchMode) _buildResultsArea(textTheme),

            // Search mode centered content
            if (_isSearchMode) _buildCenteredSearchContent(textTheme),

            // Animated chat input
            _buildAnimatedChatInput(textTheme, screenSize),
          ],
        ),
      ),
    );
  }

  Widget _buildCenteredSearchContent(TextTheme textTheme) {
    return AnimatedBuilder(
      animation: _fadeAnimation,
      builder: (context, child) {
        return Opacity(
          opacity: _fadeAnimation.value,
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Branding text - Perplexity style
                Text(
                  "perplexity",
                  style: textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w200,
                    color: AppColors.primaryText,
                    fontSize: 50,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 25),

                // Spacer for input (input is positioned absolutely)
                const SizedBox(height: 120),

                const SizedBox(height: 20),

                // Action chips - Perplexity style
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _actionChip(Icons.house_siding, "Parenting", textTheme),
                    _actionChip(
                        Icons.compare_arrows_sharp, "Compare", textTheme),
                    _actionChip(
                        Icons.computer_outlined, "Troubleshoot", textTheme),
                    _actionChip(
                        Icons.health_and_safety_rounded, "Health", textTheme),
                    _actionChip(Icons.location_on_outlined, "Local", textTheme),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildResultsArea(TextTheme textTheme) {
    return Center(
      child: Container(
        constraints:
            const BoxConstraints(maxWidth: 850), // Constrain the maximum width
        padding: const EdgeInsets.only(bottom: 100),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Query title with back button - Perplexity style
              Row(
                children: [
                  IconButton(
                    onPressed: _resetToSearchMode,
                    icon: const Icon(Icons.arrow_back,
                        color: AppColors.primaryText),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _currentQuery,
                      style: textTheme.headlineMedium?.copyWith(
                        color: AppColors.primaryText,
                        fontWeight: FontWeight.w500,
                        fontSize: 32,
                      ),
                    ),
                  ),
                  // Share button - Perplexity style
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.submitButton,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      "Share",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 30),

              // Tabs - Perplexity style
              Row(
                children: [
                  _buildTab('Answer', Icons.lightbulb_outline),
                  _buildTab('Images', Icons.image_outlined),
                  _buildTab('Sources', Icons.link),
                  _buildTab('Steps', Icons.list_alt),
                ],
              ),

              const SizedBox(height: 20),

              // Content based on selected tab
              if (_selectedTab == 'Answer')
                const StreamingAnswerSection()
              else if (_selectedTab == 'Sources')
                const StreamingSourcesSection()
              else if (_selectedTab == 'Images')
                const StreamingImagesSection()
              else if (_selectedTab == 'Steps')
                const StreamingStepsSection(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTab(String title, IconData icon, {int? badgeCount}) {
    final isSelected = _selectedTab == title;
    return GestureDetector(
      onTap: () => setState(() => _selectedTab = title),
      child: Container(
        margin: const EdgeInsets.only(right: 20),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.transparent,
          border: isSelected
              ? const Border(
                  bottom: BorderSide(color: AppColors.primaryText, width: 2),
                )
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color:
                  isSelected ? AppColors.primaryText : AppColors.tertiaryText,
              size: 16,
            ),
            const SizedBox(width: 6),
            Text(
              title,
              style: TextStyle(
                color:
                    isSelected ? AppColors.primaryText : AppColors.tertiaryText,
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.w500 : FontWeight.w400,
              ),
            ),
            if (badgeCount != null) ...[
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.cardColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  badgeCount.toString(),
                  style: const TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAnimatedChatInput(TextTheme textTheme, Size screenSize) {
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        // Calculate positions for animation
        final centerX = (screenSize.width - 630) / 2 - 35;
        final centerY = (screenSize.height - 120) / 2 + 20;

        final bottomX = (screenSize.width - 630) / 2 - 35; // Bottom center
        final bottomY = screenSize.height - 80 - 40;

        final currentX = centerX + (bottomX - centerX) * _slideAnimation.value;
        final currentY = centerY + (bottomY - centerY) * _slideAnimation.value;

        final currentWidth = 630.0;
        final currentHeight =
            120 * _scaleAnimation.value + 60 * (1 - _scaleAnimation.value);

        return Positioned(
          left: currentX,
          top: currentY,
          child: Container(
            width: currentWidth,
            height: currentHeight,
            decoration: BoxDecoration(
              color: AppColors.cardBackground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.searchBarBorder,
                width: 1,
              ),
            ),
            padding: EdgeInsets.symmetric(
              horizontal: 12,
              vertical: _isSearchMode ? 2 : 4,
            ),
            child: _isSearchMode
                ? _buildFullInputContent(textTheme)
                : _buildCompactInputContent(textTheme),
          ),
        );
      },
    );
  }

  Widget _buildFullInputContent(TextTheme textTheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top text field
        Expanded(
          child: TextField(
            controller: _textController,
            focusNode: _focusNode,
            decoration: InputDecoration(
              hintText: "Ask anything...",
              border: InputBorder.none,
              hintStyle: textTheme.bodyLarge?.copyWith(
                color: const Color(0xFF888888),
                fontSize: 16,
                fontWeight: FontWeight.w400,
              ),
            ),
            style: textTheme.bodyLarge?.copyWith(
              color: AppColors.primaryText,
              fontSize: 16,
            ),
            onSubmitted: (_) => _submitQuery(),
          ),
        ),

        // Bottom row with left pill group + right icons
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(
            children: [
              // Left grouped icons
              const SearchModeSelector(),

              // Spacer pushes the other icons to right
              const Spacer(),

              // Right-side icons
              const Icon(Icons.crop_square,
                  color: AppColors.tertiaryText, size: 18),
              const SizedBox(width: 16),
              const Icon(Icons.language,
                  color: AppColors.tertiaryText, size: 18),
              const SizedBox(width: 16),
              const Icon(Icons.attach_file,
                  color: AppColors.tertiaryText, size: 18),
              const SizedBox(width: 16),
              const Icon(Icons.mic_none,
                  color: AppColors.tertiaryText, size: 18),
              const SizedBox(width: 14),

              // Blue submit button - Perplexity style
              GestureDetector(
                onTap: _submitQuery,
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.submitButton,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.graphic_eq,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCompactInputContent(TextTheme textTheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top text field
        Expanded(
          child: TextField(
            controller: _textController,
            focusNode: _focusNode,
            decoration: InputDecoration(
              hintText: "Ask a follow-up...",
              border: InputBorder.none,
              hintStyle: textTheme.bodyLarge?.copyWith(
                color: const Color(0xFF888888),
                fontSize: 16,
                fontWeight: FontWeight.w400,
              ),
            ),
            style: textTheme.bodyLarge?.copyWith(
              color: AppColors.primaryText,
              fontSize: 16,
            ),
            onSubmitted: (_) => _submitQuery(),
          ),
        ),

        // Bottom row with left pill group + right icons
        Row(
          children: [
            // Left grouped icons
            const SearchModeSelector(popupAbove: true),

            // Spacer pushes the other icons to right
            const Spacer(),

            // Right-side icons
            const Icon(Icons.crop_square,
                color: AppColors.tertiaryText, size: 18),
            const SizedBox(width: 16),
            const Icon(Icons.attach_file,
                color: AppColors.tertiaryText, size: 18),
            const SizedBox(width: 16),
            const Icon(Icons.mic_none, color: AppColors.tertiaryText, size: 18),
            const SizedBox(width: 14),

            // Blue submit button - Perplexity style
            GestureDetector(
              onTap: _submitQuery,
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.submitButton,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.graphic_eq,
                  color: Colors.white,
                  size: 18,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _actionChip(IconData icon, String label, TextTheme textTheme) {
    return GestureDetector(
      onTap: () {
        _textController.text = label;
        _submitQuery();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: AppColors.searchBarBorder,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: AppColors.tertiaryText,
              size: 16,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.tertiaryText,
                fontSize: 14,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
