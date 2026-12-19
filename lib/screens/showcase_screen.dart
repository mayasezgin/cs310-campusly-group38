import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/showcase.dart';
import '../state/showcase_provider.dart';
import '../theme/app_colors.dart';
import 'showcase_details_screen.dart';

class ShowcaseScreen extends StatefulWidget {
  const ShowcaseScreen({super.key, this.onOpenProject});

  // We will connect this callback to the Project Details screen next.
  final ValueChanged<Showcase>? onOpenProject;

  @override
  State<ShowcaseScreen> createState() => _ShowcaseScreenState();
}

class _ShowcaseScreenState extends State<ShowcaseScreen> {
  String searchQuery = '';
  String? selectedTag;

  void _openProject(Showcase project) {
    if (widget.onOpenProject != null) {
      widget.onOpenProject!(project);
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => ShowcaseDetailsScreen(showcaseId: project.id),
      ),
    );
  }

  static const green = Color(0xFF153F34);
  static const cream = AppColors.background;
  static const muted = Color(0xFF638073);

  @override
  Widget build(BuildContext context) {
    // Read real-time Showcase data from Aziz's provider.
    final provider = context.watch<ShowcaseProvider>();
    final projects = provider.showcases;

    // Showcase has tags rather than categories.
    final tags =
        projects
            .expand((project) => project.tags)
            .where((tag) => tag.trim().isNotEmpty)
            .toSet()
            .toList()
          ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

    final activeTag = tags.contains(selectedTag) ? selectedTag : null;

    final query = searchQuery.trim().toLowerCase();

    final filteredProjects = projects.where((project) {
      final matchesSearch =
          project.title.toLowerCase().contains(query) ||
          project.description.toLowerCase().contains(query) ||
          project.authorName.toLowerCase().contains(query) ||
          project.tags.any((tag) => tag.toLowerCase().contains(query));

      final matchesTag = activeTag == null || project.tags.contains(activeTag);

      return matchesSearch && matchesTag;
    }).toList();

    final screenWidth = MediaQuery.sizeOf(context).width;

    final horizontalPadding = screenWidth > 1160
        ? (screenWidth - 1100) / 2
        : 20.0;

    return ColoredBox(
      color: cream,
      child: ListView(
        padding: EdgeInsets.symmetric(
          horizontal: horizontalPadding,
          vertical: 24,
        ),
        children: [
          // PAGE HEADER
          const Text(
            'CREATED BY STUDENTS',
            style: TextStyle(
              color: muted,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.8,
            ),
          ),

          const SizedBox(height: 10),

          const Text(
            'Student Showcase',
            style: TextStyle(
              color: green,
              fontSize: 30,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Discover projects, achievements, and creative '
            'work from students across campus.',
            style: TextStyle(color: muted, fontSize: 14, height: 1.5),
          ),

          const SizedBox(height: 26),

          // SEARCH
          TextField(
            onChanged: (value) {
              setState(() {
                searchQuery = value;
              });
            },
            decoration: InputDecoration(
              hintText: 'Search projects, creators, or skills...',
              prefixIcon: const Icon(Icons.search, color: green),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),

          const SizedBox(height: 18),

          // DYNAMIC TAG FILTERS
          if (tags.isNotEmpty) ...[
            Wrap(
              spacing: 9,
              runSpacing: 9,
              children: [
                _ShowcaseFilterChip(
                  label: 'All',
                  selected: activeTag == null,
                  onTap: () {
                    setState(() {
                      selectedTag = null;
                    });
                  },
                ),
                for (final tag in tags)
                  _ShowcaseFilterChip(
                    label: tag,
                    selected: activeTag == tag,
                    onTap: () {
                      setState(() {
                        selectedTag = tag;
                      });
                    },
                  ),
              ],
            ),
            const SizedBox(height: 12),
          ],

          const SizedBox(height: 16),

          Row(
            children: [
              const Expanded(
                child: Text(
                  'Explore student work',
                  style: TextStyle(
                    color: green,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (!provider.isLoading && !provider.hasError)
                Text(
                  '${filteredProjects.length} '
                  '${filteredProjects.length == 1 ? 'project' : 'projects'}',
                  style: const TextStyle(color: muted, fontSize: 12),
                ),
            ],
          ),

          const SizedBox(height: 16),

          // REAL FIREBASE LOADING STATE
          if (provider.isLoading)
            const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()),
            )
          // FIREBASE ERROR AND RETRY STATE
          else if (provider.hasError)
            _ShowcaseMessage(
              icon: Icons.error_outline,
              title: 'Could not load projects',
              description:
                  provider.errorMessage ?? 'An unexpected error occurred.',
              onRetry: provider.retry,
            )
          // EMPTY STATE OR NO SEARCH MATCHES
          else if (filteredProjects.isEmpty)
            _ShowcaseMessage(
              icon: Icons.folder_open_outlined,
              title: projects.isEmpty
                  ? 'No student projects yet'
                  : 'No matching projects',
              description: projects.isEmpty
                  ? 'Student projects will appear here '
                        'when they are published.'
                  : 'Try another search or tag.',
            )
          // RESPONSIVE REAL PROJECT CARDS
          else
            LayoutBuilder(
              builder: (context, constraints) {
                const gap = 16.0;
                final twoColumns = constraints.maxWidth >= 700;

                final cardWidth = twoColumns
                    ? (constraints.maxWidth - gap) / 2
                    : constraints.maxWidth;

                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final project in filteredProjects)
                      SizedBox(
                        width: cardWidth,
                        child: _ShowcaseProjectCard(
                          project: project,
                          onTap: () => _openProject(project),
                        ),
                      ),
                  ],
                );
              },
            ),

          const SizedBox(height: 30),
        ],
      ),
    );
  }
}

// TAG FILTER
class _ShowcaseFilterChip extends StatelessWidget {
  const _ShowcaseFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      selectedColor: const Color(0xFF153F34),
      backgroundColor: const Color(0xFFDCEEE0),
      side: BorderSide.none,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      labelStyle: TextStyle(
        color: selected ? Colors.white : const Color(0xFF153F34),
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

// REUSABLE PROJECT CARD
class _ShowcaseProjectCard extends StatelessWidget {
  const _ShowcaseProjectCard({required this.project, this.onTap});

  final Showcase project;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // CATEGORY-NEUTRAL PROJECT HEADER
            Container(
              height: 110,
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              color: const Color(0xFFEAE3FB),
              child: Stack(
                children: [
                  const Positioned(
                    right: 0,
                    top: -10,
                    child: Icon(
                      Icons.lightbulb_outline,
                      size: 98,
                      color: Color(0x336740A1),
                    ),
                  ),
                  const Align(
                    alignment: Alignment.topLeft,
                    child: Text(
                      'STUDENT PROJECT',
                      style: TextStyle(
                        color: Color(0xFF6740A1),
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    project.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF153F34),
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),

                  const SizedBox(height: 9),

                  Text(
                    project.description,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF638073),
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),

                  const SizedBox(height: 14),

                  // TAGS FROM THE ACTUAL FIRESTORE MODEL
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final tag in project.tags.take(5))
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0F2EE),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            tag,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF153F34),
                            ),
                          ),
                        ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  Row(
                    children: [
                      const Icon(
                        Icons.person_outline,
                        size: 17,
                        color: Color(0xFF638073),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          project.authorName,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF638073),
                          ),
                        ),
                      ),
                      if (project.projectUrl != null)
                        const Padding(
                          padding: EdgeInsets.only(right: 8),
                          child: Icon(
                            Icons.link,
                            size: 18,
                            color: Color(0xFF638073),
                          ),
                        ),
                      if (onTap != null)
                        const Icon(
                          Icons.arrow_outward,
                          size: 19,
                          color: Color(0xFF153F34),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// EMPTY AND ERROR STATES
class _ShowcaseMessage extends StatelessWidget {
  const _ShowcaseMessage({
    required this.icon,
    required this.title,
    required this.description,
    this.onRetry,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(36),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Icon(icon, size: 38, color: const Color(0xFF153F34)),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF153F34),
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF638073), fontSize: 13),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('Try Again')),
          ],
        ],
      ),
    );
  }
}
