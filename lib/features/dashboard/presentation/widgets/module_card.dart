import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

class ModuleCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final Map<String, String> items;
  final bool highlightGreen;
  final bool financial;

  const ModuleCard({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.items,
    this.highlightGreen = false,
    this.financial = false,
  });

  @override
  Widget build(BuildContext context) {
    final entries = items.entries.toList();

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderYellow),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  height: 56,
                  width: 56,
                  decoration: BoxDecoration(
                    color: AppColors.softYellow,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    icon,
                    color: AppColors.navy,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textDark,
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                      height: 1.15,
                    ),
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(22, 10, 22, 22),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                description,
                softWrap: true,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 17,
                  height: 1.35,
                ),
              ),
            ),
          ),

          const Divider(height: 1),

          Padding(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(entries.length, (index) {
                final item = entries[index];

                Color valueColor = AppColors.textDark;

                if (financial && index == 0) valueColor = AppColors.green;
                if (financial && index == 1) valueColor = AppColors.red;
                if (highlightGreen && index == 1) valueColor = AppColors.green;

                return Padding(
                  padding: EdgeInsets.only(
                    bottom: index == entries.length - 1 ? 0 : 18,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          item.key,
                          softWrap: true,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 17,
                            height: 1.25,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Flexible(
                        child: Text(
                          item.value,
                          textAlign: TextAlign.right,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: valueColor,
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}