import 'package:flutter/material.dart';
import '../theme/vuza_theme.dart';

class VuzaInputBar extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final VoidCallback onPlusTap;
  final VoidCallback onMicTap;
  final VoidCallback onSendTap;

  const VuzaInputBar({
    super.key,
    required this.controller,
    this.hintText = 'Paste script, topic, or blog URL...',
    required this.onPlusTap,
    required this.onMicTap,
    required this.onSendTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      decoration: BoxDecoration(
        color: VuzaTheme.inputSurface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: VuzaTheme.borderSoft),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: controller,
            maxLines: 3,
            minLines: 1,
            style: const TextStyle(fontSize: 14.5, color: VuzaTheme.textPrimary),
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: const TextStyle(
                color: VuzaTheme.textSecondary,
                fontSize: 14,
              ),
              border: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.zero,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _CircleIconBtn(
                icon: Icons.add_rounded,
                bgColor: VuzaTheme.bgWhite,
                iconColor: VuzaTheme.textPrimary,
                onTap: onPlusTap,
              ),
              Row(
                children: [
                  _CircleIconBtn(
                    icon: Icons.mic_none_rounded,
                    bgColor: VuzaTheme.bgWhite,
                    iconColor: VuzaTheme.textPrimary,
                    onTap: onMicTap,
                  ),
                  const SizedBox(width: 8),
                  _CircleIconBtn(
                    icon: Icons.send_rounded,
                    bgColor: VuzaTheme.primaryBlue,
                    iconColor: Colors.white,
                    onTap: onSendTap,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CircleIconBtn extends StatelessWidget {
  final IconData icon;
  final Color bgColor;
  final Color iconColor;
  final VoidCallback onTap;

  const _CircleIconBtn({
    required this.icon,
    required this.bgColor,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: bgColor,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Icon(icon, size: 18, color: iconColor),
      ),
    );
  }
}
