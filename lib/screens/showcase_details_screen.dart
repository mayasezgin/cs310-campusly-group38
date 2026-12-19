import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../state/showcase_provider.dart';
import '../theme/app_colors.dart';

class ShowcaseDetailsScreen extends StatelessWidget {
  const ShowcaseDetailsScreen({super.key, required this.showcaseId});

  final String showcaseId;

  static const green = Color(0xFF153F34);
  static const cream = AppColors.background;
  static const muted = Color(0xFF638073);
  static const purple = Color(0xFF6740A1);
  static const lightPurple = Color(0xFFEAE3FB);

  Future<void> _copyLink(BuildContext context, String url) async {
    await Clipboard.setData(ClipboardData(text: url));

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Project link copied to clipboard')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ShowcaseProvider>();
    final project = provider.showcaseById(showcaseId);

    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        title: const Text('Project Details'),
        backgroundColor: cream,
        foregroundColor: green,
        elevation: 0,
      ),
      body: provider.isLoading && project == null
          ? const Center(child: CircularProgressIndicator())
          : project == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.folder_off_outlined,
                      size: 48,
                      color: green,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Project unavailable',
                      style: TextStyle(
                        color: green,
                        fontWeight: FontWeight.w800,
                        fontSize: 21,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      provider.errorMessage ??
                          'This project may have been removed.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: muted),
                    ),
                    const SizedBox(height: 18),
                    OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Back to Showcase'),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1000),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // CATEGORY-NEUTRAL HERO
                        Container(
                          constraints: const BoxConstraints(minHeight: 200),
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: lightPurple,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Stack(
                            children: [
                              const Positioned(
                                right: -12,
                                top: -15,
                                child: Icon(
                                  Icons.lightbulb_outline,
                                  size: 150,
                                  color: Color(0x226740A1),
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'STUDENT SHOWCASE',
                                    style: TextStyle(
                                      color: purple,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.5,
                                    ),
                                  ),
                                  const SizedBox(height: 38),
                                  Text(
                                    project.title,
                                    style: const TextStyle(
                                      color: green,
                                      fontSize: 27,
                                      fontWeight: FontWeight.w800,
                                      height: 1.2,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.person_outline,
                                        color: purple,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Created by ${project.authorName}',
                                          style: const TextStyle(
                                            color: purple,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        // OPTIONAL PROJECT IMAGE
                        if (project.imageUrl != null &&
                            project.imageUrl!.isNotEmpty) ...[
                          const SizedBox(height: 20),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: Image.network(
                              project.imageUrl!,
                              height: 230,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return Container(
                                  height: 160,
                                  color: lightPurple,
                                  alignment: Alignment.center,
                                  child: const Icon(
                                    Icons.broken_image_outlined,
                                    size: 40,
                                    color: purple,
                                  ),
                                );
                              },
                            ),
                          ),
                        ],

                        const SizedBox(height: 28),

                        // PROJECT DESCRIPTION
                        Container(
                          padding: const EdgeInsets.all(22),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'About this project',
                                style: TextStyle(
                                  color: green,
                                  fontSize: 21,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 16),
                              SelectableText(
                                project.description,
                                style: const TextStyle(
                                  color: muted,
                                  fontSize: 14,
                                  height: 1.7,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // PROJECT TAGS
                        if (project.tags.isNotEmpty) ...[
                          const SizedBox(height: 24),
                          const Text(
                            'Skills & technologies',
                            style: TextStyle(
                              color: green,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 9,
                            runSpacing: 9,
                            children: [
                              for (final tag in project.tags)
                                Chip(
                                  label: Text(tag),
                                  backgroundColor: const Color(0xFFDCEEE0),
                                  side: BorderSide.none,
                                  labelStyle: const TextStyle(
                                    color: green,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                            ],
                          ),
                        ],

                        // OPTIONAL PROJECT LINK
                        if (project.projectUrl != null &&
                            project.projectUrl!.isNotEmpty) ...[
                          const SizedBox(height: 26),
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Project link',
                                  style: TextStyle(
                                    color: green,
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                SelectableText(
                                  project.projectUrl!,
                                  style: const TextStyle(
                                    color: muted,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                FilledButton.icon(
                                  onPressed: () =>
                                      _copyLink(context, project.projectUrl!),
                                  icon: const Icon(Icons.copy_outlined),
                                  label: const Text('Copy project link'),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: green,
                                    foregroundColor: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
