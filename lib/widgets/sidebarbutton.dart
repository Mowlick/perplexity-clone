import 'package:flutter/material.dart';
import 'package:perplexity/theme/appcolors.dart';

class SideBarButton extends StatefulWidget {
  final bool isCollapsed;
  final IconData icon;
  final String text;
  final bool isActive;
  final VoidCallback? onTap;

  const SideBarButton({
    super.key,
    required this.isCollapsed,
    required this.icon,
    required this.text,
    this.isActive = false,
    this.onTap,
  });

  @override
  State<SideBarButton> createState() => _SideBarButtonState();
}

class _SideBarButtonState extends State<SideBarButton> {
  bool isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => isHovered = true),
      onExit: (_) => setState(() => isHovered = false),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: widget.onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 5),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Icon container with background that appears on hover/active
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: widget.isActive
                      ? AppColors.selectedBg
                      : (isHovered
                          ? AppColors.selectedBg.withValues(alpha: 0.3)
                          : Colors.transparent),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  widget.icon,
                  color: widget.isActive
                      ? AppColors.whiteColor
                      : (isHovered ? AppColors.whiteColor : AppColors.iconGrey),
                  size: 20,
                ),
              ),
              const SizedBox(height: 6),
              // Text label
              Text(
                widget.text,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: widget.isActive
                      ? AppColors.whiteColor
                      : (isHovered ? AppColors.whiteColor : AppColors.textGrey),
                ),
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                softWrap: false,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
