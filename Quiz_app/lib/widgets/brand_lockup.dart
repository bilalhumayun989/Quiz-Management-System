import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class BrandLockup extends StatelessWidget {
  const BrandLockup({super.key});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: SizedBox(
              width: 36,
              height: 36,
              child: ColorFiltered(
                colorFilter: const ColorFilter.mode(violet, BlendMode.srcIn),
                child: Image.asset(
                  'asserts/examprep.png',
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          const Text(
            'ExamPrep',
            style: TextStyle(
              color: ink,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      );
}
