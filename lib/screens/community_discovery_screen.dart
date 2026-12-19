import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'collaboration_screen.dart';
import 'showcase_screen.dart';

/// The two sections of the Community tab.
enum CommunitySection { showcase, collaborate }

class CommunityDiscoveryScreen extends StatefulWidget {
  const CommunityDiscoveryScreen({
    super.key,
    this.section = CommunitySection.showcase,
    this.sectionRequestId = 0,
  });

  /// The section to show. It is shown when the screen first opens and again
  /// whenever [sectionRequestId] changes, for example when a Home shortcut
  /// asks for it; in between, the student can switch sections freely.
  final CommunitySection section;
  final int sectionRequestId;

  @override
  State<CommunityDiscoveryScreen> createState() =>
      _CommunityDiscoveryScreenState();
}

class _CommunityDiscoveryScreenState extends State<CommunityDiscoveryScreen> {
  late CommunitySection selectedSection = widget.section;

  static const green = Color(0xFF153F34);
  static const cream = AppColors.background;

  @override
  void didUpdateWidget(covariant CommunityDiscoveryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.sectionRequestId != oldWidget.sectionRequestId) {
      selectedSection = widget.section;
    }
  }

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
                  child: SegmentedButton<CommunitySection>(
                    segments: const [
                      ButtonSegment(
                        value: CommunitySection.showcase,
                        label: Text('Showcase'),
                        icon: Icon(Icons.lightbulb_outline),
                      ),
                      ButtonSegment(
                        value: CommunitySection.collaborate,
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
            child: selectedSection == CommunitySection.showcase
                ? const ShowcaseScreen()
                : const CollaborationScreen(),
          ),
        ],
      ),
    );
  }
}
