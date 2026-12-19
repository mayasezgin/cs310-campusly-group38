import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/collaboration.dart';
import '../state/collaboration_provider.dart';
import '../theme/app_colors.dart';
import 'collaboration_details_screen.dart';

class CollaborationScreen extends StatefulWidget {
  const CollaborationScreen({super.key, this.onOpenCollaboration});

  final ValueChanged<Collaboration>? onOpenCollaboration;

  @override
  State<CollaborationScreen> createState() => _CollaborationScreenState();
}

class _CollaborationScreenState extends State<CollaborationScreen> {
  String searchQuery = '';
  bool onlyOpen = true;

  void _openCollaboration(Collaboration project) {
    if (widget.onOpenCollaboration != null) {
      widget.onOpenCollaboration!(project);
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CollaborationDetailsScreen(collaborationId: project.id),
      ),
    );
  }

  static const green = Color(0xFF153F34);
  static const cream = AppColors.background;
  static const muted = Color(0xFF638073);

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CollaborationProvider>();

    final projects = onlyOpen
        ? provider.openCollaborations
        : provider.collaborations;

    final query = searchQuery.trim().toLowerCase();

    final filteredProjects = projects.where((project) {
      return project.title.toLowerCase().contains(query) ||
          project.description.toLowerCase().contains(query) ||
          project.ownerName.toLowerCase().contains(query) ||
          project.skills.any((skill) => skill.toLowerCase().contains(query));
    }).toList();

    final width = MediaQuery.sizeOf(context).width;
    final padding = width > 1160 ? (width - 1100) / 2 : 20.0;

    return ColoredBox(
      color: cream,
      child: ListView(
        padding: EdgeInsets.symmetric(horizontal: padding, vertical: 24),
        children: [
          const Text(
            'BUILD SOMETHING TOGETHER',
            style: TextStyle(
              color: muted,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.8,
            ),
          ),

          const SizedBox(height: 10),

          const Text(
            'Project Collaboration',
            style: TextStyle(
              color: green,
              fontSize: 30,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Find exciting student projects, connect with '
            'creators, and become part of a team.',
            style: TextStyle(color: muted, fontSize: 14, height: 1.5),
          ),

          const SizedBox(height: 26),

          TextField(
            onChanged: (value) {
              setState(() {
                searchQuery = value;
              });
            },
            decoration: InputDecoration(
              hintText: 'Search projects or required skills...',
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

          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ChoiceChip(
                label: const Text('Open opportunities'),
                selected: onlyOpen,
                showCheckmark: false,
                selectedColor: green,
                backgroundColor: const Color(0xFFDCEEE0),
                labelStyle: TextStyle(
                  color: onlyOpen ? Colors.white : green,
                  fontWeight: FontWeight.w700,
                ),
                onSelected: (_) {
                  setState(() {
                    onlyOpen = true;
                  });
                },
              ),
              ChoiceChip(
                label: const Text('All projects'),
                selected: !onlyOpen,
                showCheckmark: false,
                selectedColor: green,
                backgroundColor: const Color(0xFFDCEEE0),
                labelStyle: TextStyle(
                  color: !onlyOpen ? Colors.white : green,
                  fontWeight: FontWeight.w700,
                ),
                onSelected: (_) {
                  setState(() {
                    onlyOpen = false;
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
                  'Find your next team',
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

          if (provider.isLoading)
            const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (provider.hasError)
            _CollaborationMessage(
              icon: Icons.error_outline,
              title: 'Could not load collaborations',
              description: provider.errorMessage ?? 'Something went wrong.',
              onRetry: provider.retry,
            )
          else if (filteredProjects.isEmpty)
            _CollaborationMessage(
              icon: Icons.groups_outlined,
              title: provider.collaborations.isEmpty
                  ? 'No collaborations yet'
                  : onlyOpen && query.isEmpty
                  ? 'No open opportunities'
                  : 'No matching projects',
              description: provider.collaborations.isEmpty
                  ? 'New opportunities will appear here '
                        'when students publish them.'
                  : 'Try another search or browse all projects.',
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
                        child: _CollaborationCard(
                          project: project,
                          onTap: () => _openCollaboration(project),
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

class _CollaborationCard extends StatelessWidget {
  const _CollaborationCard({required this.project, this.onTap});

  final Collaboration project;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF153F34);
    const muted = Color(0xFF638073);

    final acceptingMembers = project.isOpen && !project.isFull;

    final statusText = !project.isOpen
        ? 'Closed'
        : project.isFull
        ? 'Team full'
        : '${project.spotsLeft} '
              '${project.spotsLeft == 1 ? 'spot' : 'spots'} left';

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
              height: 105,
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              color: const Color(0xFFDFEAFC),
              child: Stack(
                children: [
                  const Positioned(
                    right: 0,
                    top: -10,
                    child: Icon(
                      Icons.groups_outlined,
                      size: 100,
                      color: Color(0x335077C7),
                    ),
                  ),
                  const Text(
                    'TEAM OPPORTUNITY',
                    style: TextStyle(
                      color: Color(0xFF365C9B),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                  Align(
                    alignment: Alignment.bottomLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: acceptingMembers
                            ? const Color(0xFFDCEEE0)
                            : const Color(0xFFECECEC),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        statusText,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: acceptingMembers
                              ? green
                              : const Color(0xFF666666),
                        ),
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
                      color: green,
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
                      color: muted,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),

                  const SizedBox(height: 14),

                  if (project.skills.isNotEmpty) ...[
                    const Text(
                      'SKILLS NEEDED',
                      style: TextStyle(
                        color: muted,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final skill in project.skills.take(5))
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
                              skill,
                              style: const TextStyle(
                                color: green,
                                fontSize: 11,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],

                  Row(
                    children: [
                      const Icon(Icons.person_outline, size: 17, color: muted),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          project.ownerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: muted, fontSize: 12),
                        ),
                      ),
                      Icon(
                        onTap == null
                            ? Icons.groups_outlined
                            : Icons.arrow_outward,
                        color: green,
                        size: 19,
                      ),
                    ],
                  ),

                  const SizedBox(height: 9),

                  Text(
                    '${project.collaboratorIds.length} '
                    'of ${project.maxCollaborators} '
                    'collaborator spots filled',
                    style: const TextStyle(color: muted, fontSize: 12),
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

class _CollaborationMessage extends StatelessWidget {
  const _CollaborationMessage({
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
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Icon(icon, color: const Color(0xFF153F34), size: 38),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 19,
              color: Color(0xFF153F34),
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
