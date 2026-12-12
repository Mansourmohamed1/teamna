import 'package:flutter/material.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';

import 'apply_section_header.dart';

class ApplyPortfolioLinksSection extends StatelessWidget {
  final TextEditingController linkController;
  final List<String> links;
  final VoidCallback onAddLink;
  final ValueChanged<String> onRemoveLink;
  final InputDecoration Function(String hint) fieldDecoration;

  const ApplyPortfolioLinksSection({
    super.key,
    required this.linkController,
    required this.links,
    required this.onAddLink,
    required this.onRemoveLink,
    required this.fieldDecoration,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ApplySectionHeader(
          title: 'Portfolio links',
          subtitle: 'Share your GitHub, LinkedIn or previous projects.',
          icon: Icons.link_rounded,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: linkController,
                keyboardType: TextInputType.url,
                style: TextStyles.caption.copyWith(color: AppColors.blackColor),
                decoration: fieldDecoration('Paste your link').copyWith(
                  prefixIcon: const Icon(
                    Icons.link_rounded,
                    color: AppColors.blurcl,
                    size: 20,
                  ),
                ),
                onSubmitted: (_) => onAddLink(),
              ),
            ),
            const SizedBox(width: 9),
            Material(
              color: AppColors.primaryColor,
              borderRadius: BorderRadius.circular(13),
              child: InkWell(
                onTap: onAddLink,
                borderRadius: BorderRadius.circular(13),
                child: const SizedBox(
                  width: 52,
                  height: 52,
                  child: Icon(Icons.add_rounded, color: Colors.white, size: 25),
                ),
              ),
            ),
          ],
        ),
        if (links.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: links.map((link) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFECE4FA),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.link_rounded,
                      size: 15,
                      color: AppColors.primaryColor,
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        link,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyles.caption2.copyWith(
                          color: AppColors.primaryColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    GestureDetector(
                      onTap: () => onRemoveLink(link),
                      child: const Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: AppColors.primaryColor,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }
}
