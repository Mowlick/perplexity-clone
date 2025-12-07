import 'package:flutter/material.dart';
import 'package:perplexity/theme/appcolors.dart';

class SearchModeSelector extends StatefulWidget {
  final bool popupAbove;
  const SearchModeSelector({super.key, this.popupAbove = false});

  @override
  State<SearchModeSelector> createState() => _SearchModeSelectorState();
}

class _SearchModeSelectorState extends State<SearchModeSelector> {
  int _selectedMode = 0; // 0: Search, 1: Research, 2: Labs
  int _hoveredIndex = -1;

  final List<SearchMode> _modes = [
    SearchMode(
      icon: Icons.search,
      label: 'Search',
      description: 'Fast answers to everyday questions',
      extraWidget: _SearchExtra(),
    ),
    SearchMode(
      icon: Icons.auto_awesome_outlined,
      label: 'Research',
      description: 'Deep research on any topic',
      extraWidget: const _ProExtra(
        title: 'Get more queries with Pro',
        detail:
            'In-depth reports with more sources, charts, and advanced reasoning',
      ),
    ),
    SearchMode(
      icon: Icons.science_outlined,
      label: 'Labs',
      description: 'Create projects from scratch',
      isNew: true,
      extraWidget: const _ProExtra(
        title: 'Get more queries with Pro',
        detail:
            'Turn your ideas into completed docs, slides, dashboards, and more',
      ),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFF2A2A2A), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: _modes.asMap().entries.map((entry) {
          final index = entry.key;
          final mode = entry.value;
          final isSelected = index == _selectedMode;

          return MouseRegion(
            onEnter: (_) => setState(() => _hoveredIndex = index),
            onExit: (_) => setState(() => _hoveredIndex = -1),
            child: GestureDetector(
              onTap: () {
                setState(() => _selectedMode = index);
                _showModeInfo(context, mode);
              },
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 2),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.accent.withOpacity(0.15)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(
                      mode.icon,
                      color: isSelected
                          ? AppColors.accent
                          : const Color(0xFF888888),
                      size: 18,
                    ),
                    if (mode.isNew)
                      Positioned(
                        top: -4,
                        right: -4,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.accent,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'New',
                            style: TextStyle(
                              color: Colors.black,
                              fontSize: 8,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  void _showModeInfo(BuildContext context, SearchMode mode) {
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    final box = context.findRenderObject() as RenderBox;
    final position = box.localToGlobal(Offset.zero, ancestor: overlay);

    const popupHeight = 220.0; // approximate dialog height

    // 👇 Decide position based on popupAbove flag
    final double topPosition = widget.popupAbove
        ? position.dy - popupHeight - 6 // show above
        : position.dy + box.size.height + 6; // show below

    showDialog(
      context: context,
      barrierColor: Colors.transparent,
      builder: (ctx) {
        return Stack(
          children: [
            Positioned(
              left: position.dx,
              top: topPosition, // just below the bar
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: 320,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A1A1A),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF2A2A2A)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            mode.label,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (mode.isNew) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.accent,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'New',
                                style: TextStyle(
                                  color: Colors.black,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        mode.description,
                        style: const TextStyle(
                          color: Color(0xFF888888),
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 16),
                      mode.extraWidget,
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () => Navigator.pop(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.accent,
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: const Text(
                            'Sign in for access',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class SearchMode {
  final IconData icon;
  final String label;
  final String description;
  final Widget extraWidget;
  final bool isNew;

  SearchMode({
    required this.icon,
    required this.label,
    required this.description,
    required this.extraWidget,
    this.isNew = false,
  });
}

class _SearchExtra extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: const [
            Text(
              'Try Pro Search',
              style: TextStyle(
                color: AppColors.accent,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            Switch(value: false, onChanged: null),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          '3x more sources with powerful models and increased limits',
          style: TextStyle(
            color: Color(0xFF888888),
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _ProExtra extends StatelessWidget {
  final String title;
  final String detail;

  const _ProExtra({required this.title, required this.detail});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.accent,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          detail,
          style: const TextStyle(
            color: Color(0xFF888888),
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}
