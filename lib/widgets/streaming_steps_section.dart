import 'package:flutter/material.dart';
import 'package:perplexity/services/perplexity_service.dart';
import 'package:perplexity/theme/appcolors.dart';
import 'package:shimmer/shimmer.dart';
import 'dart:async';

class StreamingStepsSection extends StatefulWidget {
  const StreamingStepsSection({super.key});

  @override
  State<StreamingStepsSection> createState() => _StreamingStepsSectionState();
}

class _StreamingStepsSectionState extends State<StreamingStepsSection> {
  List<Map<String, dynamic>> _steps = [];
  bool _isLoading = true;

  StreamSubscription? _stepsSubscription;

  @override
  void initState() {
    final service = PerplexityService();
    _steps = service.currentSteps;
    _isLoading = service.currentSteps.isEmpty;
    super.initState();
    _setupStreams();
  }

  void _setupStreams() {
    _stepsSubscription = PerplexityService().stepsStream.listen((data) {
      if (mounted) {
        setState(() {
          _steps = List<Map<String, dynamic>>.from(data['steps'] ?? []);
          _isLoading = _steps.isEmpty;
        });
      }
    });
  }

  @override
  void dispose() {
    _stepsSubscription?.cancel();
    super.dispose();
  }

  Widget _buildStepItem(Map<String, dynamic> step, int index) {
    final status = step['status'] ?? 'pending';
    final description = step['description'] ?? '';
    final isCompleted = status == 'completed';
    final isProcessing = status == 'processing';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status indicator
          Container(
            width: 20,
            height: 20,
            margin: const EdgeInsets.only(right: 12, top: 2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isCompleted
                  ? AppColors.successColor
                  : isProcessing
                      ? AppColors.submitButton
                      : AppColors.tertiaryText.withOpacity(0.3),
            ),
            child: Center(
              child: isCompleted
                  ? const Icon(
                      Icons.check,
                      size: 14,
                      color: Colors.white,
                    )
                  : isProcessing
                      ? SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : null,
            ),
          ),
          // Description
          Expanded(
            child: Text(
              description,
              style: TextStyle(
                color: isCompleted
                    ? AppColors.primaryText
                    : isProcessing
                        ? AppColors.primaryText
                        : AppColors.tertiaryText,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShimmerStep() {
    return Shimmer.fromColors(
      baseColor: AppColors.cardColor,
      highlightColor: AppColors.hoverColor,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        child: Row(
          children: [
            Container(
              width: 20,
              height: 20,
              margin: const EdgeInsets.only(right: 12),
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 14,
                    width: 120,
                    color: Colors.white,
                  ),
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
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Step-by-Step Breakdown",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.primaryText,
              ),
            ),
            const SizedBox(height: 16),
            ...List.generate(3, (index) => _buildShimmerStep()),
          ],
        ),
      );
    }

    if (_steps.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(40),
          child: Column(
            children: [
              Icon(
                Icons.list_alt_outlined,
                size: 48,
                color: AppColors.tertiaryText,
              ),
              SizedBox(height: 16),
              Text(
                "No steps available",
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

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Step-by-Step Breakdown",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryText,
            ),
          ),
          const SizedBox(height: 16),
          ...List.generate(
            _steps.length,
            (index) => _buildStepItem(_steps[index], index),
          ),
        ],
      ),
    );
  }
}
