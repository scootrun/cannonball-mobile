import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:scbr/services/snackbar_service.dart';
import 'package:scbr/core/theme/app_text_styles.dart';

class WebviewScreen extends StatefulWidget {
  const WebviewScreen({
    super.key,
    required this.accessToken,
    required this.navText,
    required this.path,
  });

  final String accessToken;
  final String navText;
  final String path;

  static Route route(String accessToken, String navText, String path) {
    return MaterialPageRoute<void>(
      builder: (_) => WebviewScreen(
        accessToken: accessToken,
        navText: navText,
        path: path,
      ),
    );
  }

  @override
  State<WebviewScreen> createState() => _WebviewScreenState();
}

class _WebviewScreenState extends State<WebviewScreen> {
  final GlobalKey webViewKey = GlobalKey();
  bool isLoading = true;
  bool _isDisposed = false;

  InAppWebViewController? webViewController;
  late final PullToRefreshController pullToRefreshController;

  InAppWebViewSettings settings = InAppWebViewSettings(
    isInspectable: kDebugMode,
    mediaPlaybackRequiresUserGesture: false,
    allowsInlineMediaPlayback: true,
    iframeAllow: "camera; microphone",
    iframeAllowFullscreen: true,
    useHybridComposition: true,
    supportZoom: false,
    javaScriptEnabled: true,
    domStorageEnabled: true,
    transparentBackground: true,
    allowFileAccessFromFileURLs: true,
    allowUniversalAccessFromFileURLs: true,
    userAgent:
        'Mozilla/5.0 (iPhone; CPU iPhone OS 14_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148',
  );

  @override
  void initState() {
    super.initState();
    _isDisposed = false;
    pullToRefreshController = PullToRefreshController(
      settings: PullToRefreshSettings(
        color: Colors.red,
      ),
      onRefresh: () async {
        if (_isDisposed) return;
        await _refreshContent();
      },
    );
  }

  Future<void> _refreshContent() async {
    if (_isDisposed) return;

    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        await webViewController?.reload();
      } else if (defaultTargetPlatform == TargetPlatform.iOS) {
        final currentUrl = await webViewController?.getUrl();
        if (currentUrl != null && mounted) {
          await webViewController?.loadUrl(
            urlRequest: URLRequest(
              url: currentUrl,
              headers: {
                'Authorization': 'Bearer ${widget.accessToken}',
                'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
              },
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Refresh error: $e');
      if (mounted) {
        SnackBarService.showError(context, 'Failed to refresh content');
      }
    } finally {
      if (mounted && !_isDisposed) {
        await pullToRefreshController.endRefreshing();
      }
    }
  }

  Future<void> _loadInitialContent() async {
    if (_isDisposed) return;

    final url = WebUri(
      "https://scootercannonball.com/entrants/mobile/${widget.accessToken}/${widget.path}",
    );

    try {
      await webViewController?.loadUrl(
        urlRequest: URLRequest(
          url: url,
          headers: {
            'Authorization': 'Bearer ${widget.accessToken}',
            'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
          },
        ),
      );
    } catch (e) {
      debugPrint('Initial load error: $e');
      if (mounted) {
        SnackBarService.showError(context, 'Failed to load content');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.navText, style: AppTextStyles.appBar),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshContent,
          ),
        ],
      ),
      body: SafeArea(
        child: Stack(
          children: [
            InAppWebView(
              key: webViewKey,
              initialSettings: settings,
              pullToRefreshController: pullToRefreshController,
              onWebViewCreated: (controller) async {
                webViewController = controller;
                await _loadInitialContent();
              },
              onLoadStart: (controller, url) {
                if (mounted && !_isDisposed) {
                  setState(() => isLoading = true);
                }
              },
              onLoadStop: (controller, url) async {
                if (mounted && !_isDisposed) {
                  setState(() => isLoading = false);
                  await pullToRefreshController.endRefreshing();
                }
              },
              onPermissionRequest: (controller, request) async {
                return PermissionResponse(
                  resources: request.resources,
                  action: PermissionResponseAction.GRANT,
                );
              },
              onReceivedError: (controller, request, error) {
                debugPrint('WebView error: $error');
                if (mounted && !_isDisposed) {
                  SnackBarService.showError(
                    context,
                    'Failed to load content: ${error.description}',
                  );
                }
              },
              initialUrlRequest: URLRequest(
                url: WebUri(
                  "https://scootercannonball.com/entrants/mobile/${widget.accessToken}/${widget.path}",
                ),
                headers: {
                  'Authorization': 'Bearer ${widget.accessToken}',
                  'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
                },
              ),
            ),
            if (isLoading)
              Container(
                color: Colors.black.withAlpha(204),
                child: const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(
                        color: Colors.red,
                        strokeWidth: 3.0,
                      ),
                      SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _isDisposed = true;
    webViewController = null;
    super.dispose();
  }
}
