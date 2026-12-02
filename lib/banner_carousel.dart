import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

const Color _bannerBackground = Color(0xFF151F32);
const Color _bannerOverlay = Color(0xB80B1120);

Stream<List<String>> watchAdminBannerImageUrls() {
  return FirebaseFirestore.instance
      .collection('banners')
      .where('active', isEqualTo: true)
      .snapshots()
      .map((snapshot) {
        final banners = snapshot.docs.map((document) {
          final order = document.data()['order'];
          if (order is! num || !order.isFinite) {
            throw FormatException(
              'Banner "${document.id}" must have a numeric order.',
            );
          }
          return (document: document, order: order);
        }).toList()..sort((left, right) => left.order.compareTo(right.order));

        return banners
            .map((banner) => banner.document.data()['imageUrl'])
            .whereType<String>()
            .map((url) => url.trim())
            .where((url) => url.isNotEmpty)
            .toList(growable: false);
      });
}

class FirebaseBannerBackground extends StatefulWidget {
  const FirebaseBannerBackground({super.key, required this.imageUrls});

  final List<String> imageUrls;

  @override
  State<FirebaseBannerBackground> createState() =>
      _FirebaseBannerBackgroundState();
}

class _FirebaseBannerBackgroundState extends State<FirebaseBannerBackground> {
  final PageController _pageController = PageController();
  Timer? _advanceTimer;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _updateAdvanceTimer();
  }

  @override
  void didUpdateWidget(covariant FirebaseBannerBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrls.length != widget.imageUrls.length) {
      _currentPage = 0;
      _updateAdvanceTimer();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pageController.hasClients) {
          _pageController.jumpToPage(0);
        }
      });
    }
  }

  void _updateAdvanceTimer() {
    _advanceTimer?.cancel();
    if (widget.imageUrls.length < 2) return;

    _advanceTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!_pageController.hasClients) return;
      final nextPage = (_currentPage + 1) % widget.imageUrls.length;
      _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _advanceTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.imageUrls.isEmpty) {
      return const SizedBox.shrink();
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        Semantics(
          label:
              'Background image ${_currentPage + 1} of ${widget.imageUrls.length}',
          child: PageView.builder(
            controller: _pageController,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: widget.imageUrls.length,
            onPageChanged: (page) => setState(() => _currentPage = page),
            itemBuilder: (context, index) {
              return Image.network(
                widget.imageUrls[index],
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => const ColoredBox(
                  color: _bannerBackground,
                  child: Center(
                    child: Text(
                      'Unable to load background image',
                      style: TextStyle(color: Colors.white60),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const ColoredBox(color: _bannerOverlay),
      ],
    );
  }
}
