import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

class SidebarChildItem {
  final String keyName;
  final String title;
  final IconData? icon;
  final VoidCallback? onTap;

  const SidebarChildItem({
    required this.keyName,
    required this.title,
    this.icon,
    this.onTap,
  });
}

class SidebarMenuItem extends StatelessWidget {
  final String keyName;
  final String title;
  final IconData icon;
  final bool selected;
  final bool expanded;
  final List<SidebarChildItem> children;
  final String? selectedChildKey;
  final VoidCallback? onTap;
  final ValueChanged<SidebarChildItem>? onChildTap;

  const SidebarMenuItem({
    super.key,
    required this.keyName,
    required this.title,
    required this.icon,
    this.selected = false,
    this.expanded = false,
    this.children = const [],
    this.selectedChildKey,
    this.onTap,
    this.onChildTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasChildren = children.isNotEmpty;
    final menuSelected = selected || expanded;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                color: menuSelected
                    ? Colors.white.withOpacity(.14)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Container(
                    height: 42,
                    width: 42,
                    decoration: BoxDecoration(
                      color: menuSelected
                          ? AppColors.yellow
                          : Colors.white.withValues(alpha: .10),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      icon,
                      color: menuSelected ? AppColors.navy : Colors.white70,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (hasChildren)
                    AnimatedRotation(
                      duration: const Duration(milliseconds: 200),
                      turns: expanded ? .5 : 0,
                      child: const Icon(
                        Icons.keyboard_arrow_down,
                        color: Colors.white70,
                      ),
                    ),
                ],
              ),
            ),
          ),

          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.only(left: 58, top: 8),
              child: Column(
                children: children.map((child) {
                  final childSelected = child.keyName == selectedChildKey;

                  return InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => onChildTap?.call(child),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: childSelected
                            ? AppColors.yellow.withValues(alpha: .20)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          if (child.icon != null) ...[
                            Icon(
                              child.icon,
                              size: 18,
                              color: childSelected
                                  ? AppColors.yellow
                                  : Colors.white70,
                            ),
                            const SizedBox(width: 10),
                          ],
                          Expanded(
                            child: Text(
                              child.title,
                              style: TextStyle(
                                color: childSelected
                                    ? AppColors.yellow
                                    : Colors.white70,
                                fontWeight: childSelected
                                    ? FontWeight.w900
                                    : FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            crossFadeState:
            expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 220),
          ),
        ],
      ),
    );
  }
}