import 'dart:io';
import 'package:flutter/material.dart';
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
      home: WebViewDemo(),
    );
  }
}

class WebViewDemo extends StatefulWidget {
  @override
  _WebViewDemoState createState() => _WebViewDemoState();
}

class _WebViewDemoState extends State<WebViewDemo> {
  // Declare the WebViewController
  late final WebViewController _controller;

  @override
  void initState() {
    super.initState();

    // 1. Initialize the main WebViewController
    _controller = WebViewController();

    // 2. Apply common configuration and the file selector setup
    _controller
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (int progress) {
            debugPrint('WebView is loading (progress: $progress%)');
          },
          onPageStarted: (String url) {
            debugPrint('Page started loading: $url');
          },
          onPageFinished: (String url) {
            // 3. Setup File Selector Handler conditionally after the controller is initialized
            _setupFileSelectionHandler(_controller);
            debugPrint('Page finished loading: $url');
          },
          onWebResourceError: (WebResourceError error) {
            debugPrint('''
              Page resource error:
              code: ${error.errorCode}
              description: ${error.description}
            ''');
          },
          onNavigationRequest: (NavigationRequest request) {
            debugPrint('allowing navigation to ${request.url}');
            return NavigationDecision.navigate;
          },
          onUrlChange: (UrlChange change) {
            debugPrint('url change to ${change.url}');
          },
          onHttpAuthRequest: (HttpAuthRequest request) {
            debugPrint('HTTP Auth Request: ${request.host}');
          },
        ),
      )
      ..addJavaScriptChannel(
        'Toaster', // This is a channel name, you can choose anything
        onMessageReceived: (JavaScriptMessage message) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(message.message)),
          );
        },
      )
      ..loadRequest(Uri.parse('https://eazybill.co.za/'));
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
