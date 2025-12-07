import 'package:flutter/material.dart';
import 'package:perplexity/theme/appcolors.dart';

class CreateButton extends StatelessWidget {
  final bool isCollapsed;
  final VoidCallback? onTap;

  const CreateButton({
    super.key,
    required this.isCollapsed,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(30),
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.all(10),
        decoration: const BoxDecoration(
          color: AppColors.cardColor,
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.add_outlined,
          size: 22,
          color: AppColors.primaryText,
        ),
      ),
    );
  }
}
