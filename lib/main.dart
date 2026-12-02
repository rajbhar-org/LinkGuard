import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:mobile_scanner/mobile_scanner.dart';

import 'banner_carousel.dart';
import 'firebase_options.dart';
import 'menubar.dart';

const Color appBackground = Color(0xFF0B1120);
const Color cardBackground = Color(0xFF151F32);
const Color accentColor = Color(0xFF14B8A6);

const String analysisApiUrl = String.fromEnvironment(
  'ANALYSIS_API_URL',
  defaultValue: 'https://royal-poetry-2793.rupesh-ray-bhar-org.workers.dev',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const LinkGuardApp());
}

class LinkGuardApp extends StatelessWidget {
  const LinkGuardApp({super.key, this.bannerImageStream});

  final Stream<List<String>>? bannerImageStream;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'LinkGuard',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: appBackground,
        colorScheme: ColorScheme.fromSeed(
          seedColor: accentColor,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: LinkGuardHome(bannerImageStream: bannerImageStream),
    );
  }
}

// --------------------------------------------------
// 1. OPENAI RESULT PARSER AND BACKEND CLIENT
// --------------------------------------------------

class AnalysisResultParser {
  static Map<String, dynamic> parseBackendResponse(
    Map<String, dynamic> responseBody,
  ) {
    final text = responseBody['text'];
    late final Map<String, dynamic> analysis;
    if (text is String) {
      dynamic decodedAnalysis;
      try {
        decodedAnalysis = jsonDecode(text);
      } on FormatException {
        throw Exception('Backend returned invalid analysis JSON.');
      }
      if (decodedAnalysis is! Map) {
        throw Exception('Backend did not return an analysis object.');
      }
      analysis = Map<String, dynamic>.from(decodedAnalysis);
    } else {
      if (responseBody['success'] != true) {
        throw Exception(
          responseBody['error']?.toString() ?? 'URL analysis failed.',
        );
      }

      final analysisResult = responseBody['analysis'];
      if (analysisResult is! Map) {
        throw Exception('Backend did not return an analysis object.');
      }
      analysis = Map<String, dynamic>.from(analysisResult);
    }

    return parse(analysis);
  }

  static Map<String, dynamic> parse(Map<String, dynamic> data) {
    final score = data['riskScore'] ?? data['risk_score'];

    if (score is! num || !score.isFinite) {
      throw Exception('Backend returned an invalid risk score.');
    }

    final riskScore = score.toInt();
    if (riskScore < 0 || riskScore > 100) {
      throw Exception('Risk score must be between 0 and 100.');
    }

    final reasons = data['reasons'];
    if (reasons is! List) {
      throw Exception('Backend returned invalid analysis reasons.');
    }

    final recommendation =
        data['recommendation'] ??
        data['recommendations'] ??
        'Review this URL carefully.';

    final recommendations = recommendation is List
        ? recommendation.map((item) => item.toString()).toList()
        : <String>[recommendation.toString()];

    return {
      'risk_score': riskScore,
      'risk_level': _riskLevel(riskScore),
      'verdict': data['verdict']?.toString() ?? 'Unknown',
      'category': data['category']?.toString() ?? 'Unknown',
      'reasons': reasons.map((item) => item.toString()).toList(),
      'recommendations': recommendations,
      'limitations':
          data['limitations']?.toString() ??
          'AI analysis only. No live threat database was checked.',
    };
  }

  static String _riskLevel(int score) {
    if (score >= 80) return 'Critical';
    if (score >= 60) return 'High';
    if (score >= 30) return 'Medium';
    return 'Low';
  }
}

class UrlAnalysisService {
  static Future<Map<String, dynamic>> analyzeUrl(String url) async {
    if (analysisApiUrl.trim().isEmpty) {
      throw Exception(
        'Analysis backend URL is not configured. Run with '
        '--dart-define=ANALYSIS_API_URL=https://your-worker.workers.dev',
      );
    }

    final baseUri = Uri.tryParse(analysisApiUrl.trim());
    if (baseUri == null || baseUri.scheme != 'https' || baseUri.host.isEmpty) {
      throw Exception('Analysis backend URL must be a valid HTTPS URL.');
    }

    final basePath = baseUri.path.replaceFirst(RegExp(r'/$'), '');
    final endpoint = baseUri.replace(path: '$basePath/analyzeUrl');

    final response = await http
        .post(
          endpoint,
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({'url': url}),
        )
        .timeout(const Duration(seconds: 60));

    Map<String, dynamic> responseBody;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map) {
        throw Exception('Backend returned an invalid response format.');
      }
      responseBody = Map<String, dynamic>.from(decoded);
    } on FormatException {
      throw Exception(
        'Backend returned invalid JSON (HTTP ${response.statusCode}).',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = responseBody['error']?.toString();
      throw Exception(
        message == null || message.isEmpty
            ? 'Backend request failed (HTTP ${response.statusCode}).'
            : message,
      );
    }

    return AnalysisResultParser.parseBackendResponse(responseBody);
  }
}

// --------------------------------------------------
// 2. MAIN LINKGUARD SCREEN
// --------------------------------------------------

class LinkGuardHome extends StatefulWidget {
  const LinkGuardHome({super.key, this.bannerImageStream});

  final Stream<List<String>>? bannerImageStream;

  @override
  State<LinkGuardHome> createState() => _LinkGuardHomeState();
}

class _LinkGuardHomeState extends State<LinkGuardHome> {
  final TextEditingController urlController = TextEditingController();

  late Stream<List<String>> bannerImageStream;

  bool isChecking = false;

  int selectedNavIndex = 0;

  Map<String, dynamic>? scanResult;

  String? errorMessage;

  @override
  void initState() {
    super.initState();
    bannerImageStream = widget.bannerImageStream ?? watchAdminBannerImageUrls();
  }

  @override
  void didUpdateWidget(covariant LinkGuardHome oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bannerImageStream != widget.bannerImageStream) {
      bannerImageStream =
          widget.bannerImageStream ?? watchAdminBannerImageUrls();
    }
  }

  @override
  void dispose() {
    urlController.dispose();
    super.dispose();
  }

  // QR CODE SCANNER

  Future<void> scanQRCode() async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const QRScannerScreen()),
    );

    if (!mounted || result == null) return;

    setState(() {
      urlController.text = result;
      scanResult = null;
      errorMessage = null;
    });
  }

  // CLIPBOARD

  Future<void> pasteURL() async {
    final clipboard = await Clipboard.getData(Clipboard.kTextPlain);

    if (!mounted) return;

    if (clipboard?.text != null) {
      setState(() {
        urlController.text = clipboard!.text!.trim();
        scanResult = null;
        errorMessage = null;
      });
    }
  }

  // URL VALIDATION

  bool isValidURL(String value) {
    final uri = Uri.tryParse(value);

    return uri != null &&
        uri.hasAuthority &&
        uri.host.isNotEmpty &&
        (uri.scheme.toLowerCase() == 'http' ||
            uri.scheme.toLowerCase() == 'https') &&
        uri.userInfo.isEmpty;
  }

  String _friendlyAnalysisError(Object error) {
    final message = error.toString();
    if (message.isEmpty || message == 'Exception' || message == 'null') {
      return 'The URL could not be analysed. Please try again.';
    }
    return message.replaceFirst(RegExp(r'^Exception: '), '');
  }

  // LINKGUARD AI URL SCAN

  Future<void> checkURL() async {
    final url = urlController.text.trim();

    if (url.isEmpty) {
      showMessage('Please enter a URL first.');
      return;
    }

    if (!isValidURL(url)) {
      showMessage('Enter a valid HTTP or HTTPS URL.');
      return;
    }

    setState(() {
      isChecking = true;
      scanResult = null;
      errorMessage = null;
    });

    try {
      final result = await UrlAnalysisService.analyzeUrl(url);

      if (!mounted) return;

      setState(() {
        scanResult = result;
      });
    } catch (e, stackTrace) {
      debugPrint('URL ANALYSIS ERROR: $e');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() {
        errorMessage = _friendlyAnalysisError(e);
      });
    } finally {
      if (mounted) {
        setState(() {
          isChecking = false;
        });
      }
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  // RISK COLOR

  Color riskColor(String level) {
    switch (level.toLowerCase()) {
      case 'critical':
      case 'high':
        return Colors.redAccent;

      case 'medium':
        return Colors.orangeAccent;

      default:
        return accentColor;
    }
  }

  // RESULT ROW

  Widget resultRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 105,
            child: Text(label, style: const TextStyle(color: Colors.white54)),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  // AI RESULT CARD

  Widget resultCard() {
    if (isChecking) {
      return const Card(
        color: cardBackground,
        child: Padding(
          padding: EdgeInsets.all(30),
          child: Column(
            children: [
              CircularProgressIndicator(color: accentColor),
              SizedBox(height: 18),
              Text(
                'LinkGuard AI is analysing your URL...',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    if (errorMessage != null) {
      return Card(
        color: const Color(0xFF351B27),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.error_outline,
                color: Colors.redAccent,
                size: 35,
              ),
              const SizedBox(height: 10),
              const Text(
                'ANALYSIS FAILED',
                style: TextStyle(
                  color: Colors.redAccent,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              SelectableText(errorMessage!),
            ],
          ),
        ),
      );
    }

    if (scanResult == null) {
      return const SizedBox.shrink();
    }

    final int score = scanResult!['risk_score'] as int;

    final String level = scanResult!['risk_level'].toString();

    final color = riskColor(level);

    final reasons = scanResult!['reasons'] as List<dynamic>;

    final recommendations = scanResult!['recommendations'] as List<dynamic>;

    return Card(
      color: cardBackground,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.shield_rounded, color: accentColor, size: 28),
                SizedBox(width: 10),
                Text(
                  'LINKGUARD REPORT',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ],
            ),

            const Divider(height: 30),

            Center(
              child: Column(
                children: [
                  Text(
                    '$score/100',
                    style: TextStyle(
                      color: color,
                      fontSize: 42,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Text(
                    'AI-estimated risk score',
                    style: TextStyle(color: Colors.white54),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: color),
                    ),
                    child: Text(
                      level.toUpperCase(),
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 25),

            const Text(
              'ASSESSMENT',
              style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1),
            ),

            const SizedBox(height: 10),

            Text(
              scanResult!['verdict'].toString(),
              style: const TextStyle(color: Colors.white70, height: 1.5),
            ),

            const SizedBox(height: 22),

            const Text(
              'SUSPICIOUS INDICATORS',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            ...reasons.map(
              (reason) => Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.warning_amber_rounded, color: color, size: 19),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        reason.toString(),
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'RECOMMENDATIONS',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            ...recommendations.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.check_circle_outline,
                      color: accentColor,
                      size: 19,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        item.toString(),
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const Divider(height: 30),

            resultRow('Scanned URL', urlController.text.trim()),

            const SizedBox(height: 12),

            Text(
              scanResult!['limitations'].toString(),
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 12,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 12),

            const Text(
              'This AI assessment does not verify website '
              'reputation or guarantee safety. Avoid entering '
              'passwords or sensitive information on suspicious links.',
              style: TextStyle(
                color: Colors.orangeAccent,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void handleHomeTap() {
    setState(() => selectedNavIndex = 0);
  }

  Future<void> handleScanTap() async {
    if (isChecking) return;

    setState(() => selectedNavIndex = 1);
    await scanQRCode();
    if (mounted) {
      setState(() => selectedNavIndex = 0);
    }
  }

  // MAIN USER INTERFACE

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<String>>(
      stream: bannerImageStream,
      builder: (context, bannerSnapshot) {
        final imageUrls = bannerSnapshot.data ?? const <String>[];

        return Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: appBackground),
            if (imageUrls.isNotEmpty)
              FirebaseBannerBackground(imageUrls: imageUrls),
            Scaffold(
              backgroundColor: Colors.transparent,
              appBar: AppBar(
                backgroundColor: Colors.transparent,
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                title: const Row(
                  children: [
                    Icon(Icons.shield_rounded, color: accentColor, size: 27),
                    SizedBox(width: 10),
                    Text(
                      'LinkGuard',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),

              body: SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (bannerSnapshot.hasError)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Text(
                            'Unable to load background images: '
                            '${bannerSnapshot.error}',
                            style: const TextStyle(
                              color: Colors.orangeAccent,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      const SizedBox(height: 25),

                      const Center(
                        child: Icon(
                          Icons.security_rounded,
                          size: 85,
                          color: accentColor,
                        ),
                      ),

                      const SizedBox(height: 20),

                      const Center(
                        child: Text(
                          'Check Before You Click.',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                      const SizedBox(height: 10),

                      const Center(
                        child: Text(
                          'AI-powered suspicious URL analysis.\n'
                          'Identify potentially dangerous links.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white60, height: 1.6),
                        ),
                      ),

                      const Text(
                        'ENTER OR PASTE URL',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                      ),

                      const SizedBox(height: 14),

                      TextField(
                        controller: urlController,
                        keyboardType: TextInputType.url,
                        maxLines: 2,
                        enabled: !isChecking,
                        decoration: InputDecoration(
                          hintText: 'https://example.com',
                          filled: true,
                          fillColor: cardBackground,
                          prefixIcon: const Icon(
                            Icons.language,
                            color: accentColor,
                          ),
                          suffixIcon: IconButton(
                            onPressed: isChecking ? null : pasteURL,
                            icon: const Icon(
                              Icons.content_paste_rounded,
                              color: accentColor,
                            ),
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(15),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        onChanged: (_) {
                          setState(() {
                            scanResult = null;
                            errorMessage = null;
                          });
                        },
                      ),

                      const SizedBox(height: 22),

                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: FilledButton.icon(
                          onPressed: isChecking ? null : checkURL,
                          icon: const Icon(Icons.shield_outlined),
                          label: Text(
                            isChecking ? 'Analysing...' : 'Check URL',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF0D9488),
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),

                      const SizedBox(height: 22),

                      resultCard(),

                      const SizedBox(height: 25),

                      const Center(
                        child: Text(
                          'Powered by LinkGuard AI',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white38, fontSize: 11),
                        ),
                      ),

                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),
              bottomNavigationBar: LinkGuardMenuBar(
                selectedIndex: selectedNavIndex,
                onHomeTap: handleHomeTap,
                onScanTap: handleScanTap,
              ),
            ),
          ],
        );
      },
    );
  }
}

// --------------------------------------------------
// 5. QR SCANNER SCREEN
// --------------------------------------------------

class QRScannerScreen extends StatefulWidget {
  const QRScannerScreen({super.key});

  @override
  State<QRScannerScreen> createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends State<QRScannerScreen> {
  final MobileScannerController scannerController = MobileScannerController();

  bool detected = false;

  @override
  void dispose() {
    scannerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('QR Scanner'),
        actions: [
          IconButton(
            onPressed: () => scannerController.toggleTorch(),
            icon: const Icon(Icons.flashlight_on),
          ),
          IconButton(
            onPressed: () => scannerController.switchCamera(),
            icon: const Icon(Icons.cameraswitch),
          ),
        ],
      ),

      body: Stack(
        alignment: Alignment.center,
        children: [
          MobileScanner(
            controller: scannerController,
            onDetect: (capture) {
              if (detected || capture.barcodes.isEmpty) {
                return;
              }

              final value = capture.barcodes.first.rawValue;

              if (value != null && value.isNotEmpty) {
                detected = true;
                Navigator.pop(context, value);
              }
            },
          ),

          IgnorePointer(
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                border: Border.all(color: accentColor, width: 4),
                borderRadius: BorderRadius.circular(22),
              ),
            ),
          ),

          const Positioned(
            bottom: 70,
            child: Text(
              'Place the QR code inside the scanning frame.',
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}
