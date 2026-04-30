import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';


class SidebarChildItem {
  final String title;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool selected;

  const SidebarChildItem({
    required this.title,
    this.icon,
    this.onTap,
    this.selected = false,
  });
}

class SidebarMenuItem extends StatefulWidget {
  final String title;
  final IconData icon;
  final bool selected;
  final List<SidebarChildItem> children;

  const SidebarMenuItem({
    super.key,
    required this.title,
    required this.icon,
    this.selected = false,
    this.children = const [],
  });

  @override
  State<SidebarMenuItem> createState() => _SidebarMenuItemState();
}

class _SidebarMenuItemState extends State<SidebarMenuItem> {
  bool expanded = false;

  @override
  Widget build(BuildContext context) {
    final hasChildren = widget.children.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              if (hasChildren) {
                setState(() => expanded = !expanded);
              }
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                color: widget.selected
                    ? Colors.white.withValues(alpha: .14)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Container(
                    height: 42,
                    width: 42,
                    decoration: BoxDecoration(
                      color: widget.selected
                          ? AppColors.yellow
                          : Colors.white.withValues(alpha: .10),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      widget.icon,
                      color: widget.selected ? AppColors.navy : Colors.white70,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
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
              padding: const EdgeInsets.only(left: 58, top: 6),
              child: Column(
                children: widget.children.map((item) {
                  return InkWell(
                    onTap: item.onTap, // Triggers the callback defined in your class
                    borderRadius: BorderRadius.circular(8), // Optional: rounds the ripple corners
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                        child: Text(
                          item.title,
                          style: TextStyle(
                            // Highlight text if selected
                            color: item.selected ? Colors.white : Colors.white70,
                            fontWeight: item.selected ? FontWeight.bold : FontWeight.w500,
                          ),
                        ),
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