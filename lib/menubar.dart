import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

const Color accentColor = Color(0xFF14B8A6);
const Color cardBackground = Color(0xFF151F32);

// Add your actual social media URLs here.
const String bloggerUrl = '';
const String linkedInUrl = '';
const String githubUrl = '';

enum MoreMenuAction { terms, privacy, social, about }

class LinkGuardMenuBar extends StatelessWidget {
  final int selectedIndex;
  final VoidCallback onHomeTap;
  final VoidCallback onScanTap;

  const LinkGuardMenuBar({
    super.key,
    required this.selectedIndex,
    required this.onHomeTap,
    required this.onScanTap,
  });

  void _openPage(BuildContext context, Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  void _handleMoreSelection(BuildContext context, MoreMenuAction action) {
    switch (action) {
      case MoreMenuAction.terms:
        _openPage(context, const TermsScreen());
        break;

      case MoreMenuAction.privacy:
        _openPage(context, const PrivacyPolicyScreen());
        break;

      case MoreMenuAction.social:
        _openPage(context, const SocialMediaScreen());
        break;

      case MoreMenuAction.about:
        showAboutDialog(
          context: context,
          applicationName: 'LinkGuard',
          applicationVersion: '1.0.0',
          applicationIcon: const Icon(
            Icons.security,
            color: accentColor,
            size: 35,
          ),
          applicationLegalese:
              'LinkGuard helps users identify potentially suspicious URLs.',
        );
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        height: 72,
        decoration: BoxDecoration(
          color: const Color(0xFF151F32).withValues(alpha: 0.75),
          borderRadius: BorderRadius.circular(25),
          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(25),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _NavItem(
                  icon: Icons.home_rounded,
                  label: 'Home',
                  selected: selectedIndex == 0,
                  onTap: onHomeTap,
                ),

                _NavItem(
                  icon: Icons.qr_code_scanner_rounded,
                  label: 'Scan',
                  selected: selectedIndex == 1,
                  onTap: onScanTap,
                ),

                PopupMenuButton<MoreMenuAction>(
                  color: cardBackground,
                  elevation: 12,
                  position: PopupMenuPosition.over,
                  offset: const Offset(0, -230),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  onSelected: (action) => _handleMoreSelection(context, action),
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: MoreMenuAction.terms,
                      child: _MenuEntry(
                        icon: Icons.description_outlined,
                        title: 'Terms & Conditions',
                      ),
                    ),
                    const PopupMenuItem(
                      value: MoreMenuAction.privacy,
                      child: _MenuEntry(
                        icon: Icons.privacy_tip_outlined,
                        title: 'Privacy Policy',
                      ),
                    ),
                    const PopupMenuItem(
                      value: MoreMenuAction.social,
                      child: _MenuEntry(
                        icon: Icons.share_outlined,
                        title: 'Social Media',
                      ),
                    ),
                    const PopupMenuItem(
                      value: MoreMenuAction.about,
                      child: _MenuEntry(
                        icon: Icons.info_outline,
                        title: 'About LinkGuard',
                      ),
                    ),
                  ],
                  child: const SizedBox(
                    width: 85,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.grid_view_rounded,
                          color: Colors.white70,
                          size: 24,
                        ),
                        SizedBox(height: 5),
                        Text(
                          'More',
                          style: TextStyle(color: Colors.white70, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        width: 85,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: selected ? accentColor : Colors.white70,
              size: 24,
            ),
            const SizedBox(height: 5),
            Text(
              label,
              style: TextStyle(
                color: selected ? accentColor : Colors.white70,
                fontSize: 11,
                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuEntry extends StatelessWidget {
  final IconData icon;
  final String title;

  const _MenuEntry({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: accentColor, size: 20),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            title,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
        ),
      ],
    );
  }
}

// TERMS AND CONDITIONS

class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _InformationScreen(
      title: 'Terms & Conditions',
      sections: [
        _InfoSection(
          title: '1. Acceptance of Terms',
          body: 'By using LinkGuard, you agree to these Terms and Conditions.',
        ),
        _InfoSection(
          title: '2. Purpose of LinkGuard',
          body:
              'LinkGuard provides URL analysis tools to help users identify potentially suspicious or unsafe links.',
        ),
        _InfoSection(
          title: '3. User Responsibility',
          body:
              'Users should independently verify links before opening them. No automated security analysis can guarantee that a link is completely safe.',
        ),
        _InfoSection(
          title: '4. Limitation of Liability',
          body:
              'LinkGuard is provided as an informational tool. Users are responsible for their decisions when visiting websites.',
        ),
        _InfoSection(
          title: '5. Changes to Terms',
          body:
              'These terms may be updated when the application or its services change.',
        ),
      ],
    );
  }
}

// PRIVACY POLICY

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _InformationScreen(
      title: 'Privacy Policy',
      sections: [
        _InfoSection(
          title: '1. Information We Process',
          body:
              'When you submit a URL for analysis, the URL may be sent to our analysis service to process your request.',
        ),
        _InfoSection(
          title: '2. How Information Is Used',
          body:
              'Submitted URLs are processed to provide security analysis and related results.',
        ),
        _InfoSection(
          title: '3. Data Sharing',
          body:
              'URL analysis may involve third-party services used by LinkGuard. Avoid submitting URLs containing private or confidential information.',
        ),
        _InfoSection(
          title: '4. Data Security',
          body:
              'We aim to use reasonable measures to protect information processed by our services.',
        ),
        _InfoSection(
          title: '5. Policy Updates',
          body: 'This policy may be updated as LinkGuard develops.',
        ),
      ],
    );
  }
}

// SOCIAL MEDIA SCREEN

class SocialMediaScreen extends StatelessWidget {
  const SocialMediaScreen({super.key});

  Future<void> _openSocial(
    BuildContext context,
    String url,
    String platform,
  ) async {
    if (url.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$platform URL has not been configured yet.')),
      );
      return;
    }

    final uri = Uri.tryParse(url);

    if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid social media URL.')),
      );
      return;
    }

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!launched && context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not open $platform.')));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not open $platform.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B1120),
      appBar: AppBar(
        title: const Text('Social Media'),
        backgroundColor: const Color(0xFF151F32),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Connect with LinkGuard',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Follow our updates and explore our work.',
            style: TextStyle(color: Colors.white60),
          ),
          const SizedBox(height: 25),

          _SocialTile(
            icon: Icons.article_outlined,
            title: 'Blogger',
            subtitle: 'Read our articles and updates',
            onTap: () => _openSocial(context, bloggerUrl, 'Blogger'),
          ),

          _SocialTile(
            icon: Icons.business_center_outlined,
            title: 'LinkGuard on LinkedIn',
            subtitle: 'Follow LinkGuard professionally',
            onTap: () => _openSocial(context, linkedInUrl, 'LinkedIn'),
          ),

          _SocialTile(
            icon: Icons.code_rounded,
            title: 'GitHub',
            subtitle: 'Explore our development projects',
            onTap: () => _openSocial(context, githubUrl, 'GitHub'),
          ),
        ],
      ),
    );
  }
}

class _SocialTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SocialTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: cardBackground,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.all(14),
        leading: CircleAvatar(
          backgroundColor: accentColor.withValues(alpha: 0.15),
          child: Icon(icon, color: accentColor),
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(subtitle, style: const TextStyle(color: Colors.white60)),
        trailing: const Icon(
          Icons.open_in_new,
          color: Colors.white54,
          size: 18,
        ),
      ),
    );
  }
}

// REUSABLE INFORMATION SCREEN

class _InformationScreen extends StatelessWidget {
  final String title;
  final List<_InfoSection> sections;

  const _InformationScreen({required this.title, required this.sections});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B1120),
      appBar: AppBar(
        title: Text(title),
        backgroundColor: const Color(0xFF151F32),
        foregroundColor: Colors.white,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: sections.length,
        itemBuilder: (context, index) {
          final section = sections[index];

          return Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: cardBackground,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  section.title,
                  style: const TextStyle(
                    color: accentColor,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  section.body,
                  style: const TextStyle(
                    color: Colors.white70,
                    height: 1.6,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _InfoSection {
  final String title;
  final String body;

  const _InfoSection({required this.title, required this.body});
}
