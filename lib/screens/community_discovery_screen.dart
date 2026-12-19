import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'collaboration_screen.dart';
import 'showcase_screen.dart';

class CommunityDiscoveryScreen extends StatefulWidget {
  const CommunityDiscoveryScreen({super.key});

  @override
  State<CommunityDiscoveryScreen> createState() =>
      _CommunityDiscoveryScreenState();
}

class _CommunityDiscoveryScreenState extends State<CommunityDiscoveryScreen> {
  String selectedSection = 'showcase';

  static const green = Color(0xFF153F34);
  static const cream = AppColors.background;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: cream,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 500),
                child: SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<String>(
                    segments: const [
                      ButtonSegment<String>(
                        value: 'showcase',
                        label: Text('Showcase'),
                        icon: Icon(Icons.lightbulb_outline),
                      ),
                      ButtonSegment<String>(
                        value: 'collaborate',
                        label: Text('Collaborate'),
                        icon: Icon(Icons.groups_outlined),
                      ),
                    ],
                    selected: {selectedSection},
                    showSelectedIcon: false,
                    onSelectionChanged: (selection) {
                      setState(() {
                        selectedSection = selection.first;
                      });
                    },
                    style: ButtonStyle(
                      foregroundColor: WidgetStateProperty.resolveWith((
                        states,
                      ) {
                        return states.contains(WidgetState.selected)
                            ? Colors.white
                            : green;
                      }),
                      backgroundColor: WidgetStateProperty.resolveWith((
                        states,
                      ) {
                        return states.contains(WidgetState.selected)
                            ? green
                            : Colors.white;
                      }),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: selectedSection == 'showcase'
                ? const ShowcaseScreen()
                : const CollaborationScreen(),
          ),
        ],
      ),
    );
  }
}
