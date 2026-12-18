import 'package:flutter/material.dart';

class ShowcaseProjectPreview {
  const ShowcaseProjectPreview({
    required this.id,
    required this.title,
    required this.summary,
    required this.ownerName,
    required this.category,
    this.tags = const [],
  });

  final String id;
  final String title;
  final String summary;
  final String ownerName;
  final String category;
  final List<String> tags;
}

class ShowcaseScreen extends StatefulWidget {
  const ShowcaseScreen({
    super.key,
    this.projects = const [],
    this.onOpenProject,
    this.isLoading = false,
    this.loadError,
    this.onRetry,
  });

  final List<ShowcaseProjectPreview> projects;
  final ValueChanged<ShowcaseProjectPreview>? onOpenProject;
  final bool isLoading;
  final String? loadError;
  final VoidCallback? onRetry;

  @override
  State<ShowcaseScreen> createState() => _ShowcaseScreenState();
}

class _ShowcaseScreenState extends State<ShowcaseScreen> {
  String searchQuery = '';
  String? selectedCategory;

  static const green = Color(0xFF153F34);
  static const cream = Color(0xFFF7F7F0);
  static const muted = Color(0xFF638073);

  @override
  Widget build(BuildContext context) {
    final categories =
        widget.projects
            .map((project) => project.category)
            .where((category) => category.trim().isNotEmpty)
            .toSet()
            .toList()
          ..sort();

    final query = searchQuery.trim().toLowerCase();

    final filteredProjects = widget.projects.where((project) {
      final matchesSearch =
          project.title.toLowerCase().contains(query) ||
          project.summary.toLowerCase().contains(query) ||
          project.ownerName.toLowerCase().contains(query) ||
          project.tags.any((tag) => tag.toLowerCase().contains(query));

      final matchesCategory =
          selectedCategory == null || project.category == selectedCategory;

      return matchesSearch && matchesCategory;
    }).toList();

    final width = MediaQuery.sizeOf(context).width;
    final horizontalPadding = width > 1160 ? (width - 1100) / 2 : 20.0;

    return ColoredBox(
      color: cream,
      child: ListView(
        padding: EdgeInsets.symmetric(
          horizontal: horizontalPadding,
          vertical: 24,
        ),
        children: [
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

          // CATEGORY FILTERS
          if (categories.isNotEmpty)
            Wrap(
              spacing: 9,
              runSpacing: 9,
              children: [
                _FilterChip(
                  label: 'All',
                  selected: selectedCategory == null,
                  onTap: () {
                    setState(() {
                      selectedCategory = null;
                    });
                  },
                ),
                for (final category in categories)
                  _FilterChip(
                    label: category,
                    selected: selectedCategory == category,
                    onTap: () {
                      setState(() {
                        selectedCategory = category;
                      });
                    },
                  ),
              ],
            ),

          const SizedBox(height: 28),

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
              if (!widget.isLoading && widget.loadError == null)
                Text(
                  '${filteredProjects.length} projects',
                  style: const TextStyle(color: muted, fontSize: 12),
                ),
            ],
          ),

          const SizedBox(height: 16),

          if (widget.isLoading)
            const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (widget.loadError != null)
            _ShowcaseMessage(
              icon: Icons.error_outline,
              title: 'Could not load projects',
              description: widget.loadError!,
              onRetry: widget.onRetry,
            )
          else if (filteredProjects.isEmpty)
            _ShowcaseMessage(
              icon: Icons.folder_open_outlined,
              title: 'No projects found',
              description: widget.projects.isEmpty
                  ? 'Student projects will appear here '
                        'when they are published.'
                  : 'Try another search or category.',
            )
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
                        child: _ProjectCard(
                          project: project,
                          onTap: widget.onOpenProject == null
                              ? null
                              : () => widget.onOpenProject!(project),
                        ),
                      ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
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

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({required this.project, this.onTap});

  final ShowcaseProjectPreview project;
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
                  Align(
                    alignment: Alignment.topLeft,
                    child: Text(
                      project.category.toUpperCase(),
                      style: const TextStyle(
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
                    project.summary,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF638073),
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final tag in project.tags.take(4))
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
                          project.ownerName,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF638073),
                          ),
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
