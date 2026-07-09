import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:file_picker/file_picker.dart';

void main() {
  // Ensure Flutter binding is initialized if setting platform-specific WebView
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EazyBill',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const WebViewDemo(),
    );
  }
}

class WebViewDemo extends StatefulWidget {
  const WebViewDemo({super.key});

  @override
  _WebViewDemoState createState() => _WebViewDemoState();
}

class _WebViewDemoState extends State<WebViewDemo> {
  // Declare the WebViewController
  late final WebViewController _controller;

  @override
  void initState() {
    super.initState();

    _controller = WebViewController();

    // 1. Mobile-only settings
    if (!kIsWeb) {
      _controller
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setNavigationDelegate(
          NavigationDelegate(
            onProgress: (int progress) => debugPrint('Loading: $progress%'),
            onPageStarted: (String url) => debugPrint('Page started: $url'),
            onPageFinished: (String url) {
              _setupFileSelectionHandler(_controller);
            },
            onWebResourceError: (WebResourceError error) => debugPrint('Error: ${error.description}'),
          ),
        )
        ..addJavaScriptChannel(
          'Toaster',
          onMessageReceived: (JavaScriptMessage message) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(message.message)),
            );
          },
        );
    }

    // 2. Load request works on BOTH Mobile and Web
    launchUrl(Uri.parse('https://eazybill.co.za/'));
  }

  // NOTE: Moved the file selector setup logic outside of initState and simplified the logic.
// main.dart: Inside _WebViewDemoState
  void _setupFileSelectionHandler(WebViewController controller) async {
    if (Platform.isAndroid) {
      final androidController = controller.platform as AndroidWebViewController;

      await androidController.setOnShowFileSelector(
        (FileSelectorParams params) async {
          final result = await FilePicker.platform.pickFiles(
            allowMultiple: params.mode == FileSelectorMode.openMultiple,
            type: FileType.any, // Use 'any' for broad access
          );

          if (result == null || result.files.isEmpty) {
            return [];
          }

          // 💥 CRITICAL FIX ATTEMPT: Return the IDENTIFIER instead of the PATH.
          // The identifier often contains the Content URI on Android.
          final fileUris = result.files
              .where((file) => file.identifier != null)
              .map((file) => file.identifier!)
              .toList();

          // If identifier is not available, fall back to path, which we know fails but ensures completeness.
          if (fileUris.isEmpty) {
            debugPrint('File identifier not found, falling back to path...');
            return result.files
                .where((file) => file.path != null)
                .map((file) => file.path!)
                .toList();
          }

          debugPrint('Returning URI identifiers: $fileUris');
          return fileUris; // <--- Return the URI identifier
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: WebViewWidget(controller: _controller), // Use WebViewWidget
    );
  }
}
