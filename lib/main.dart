// ignore_for_file: unused_element, use_build_context_synchronously, deprecated_member_use, use_super_parameters, unrelated_type_equality_checks

import 'package:flutter/material.dart';
import 'dart:async';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'splash_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CELLO CITY',
      theme: ThemeData(
        // This is the theme of your application.
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.red), // Red theme
        useMaterial3: true,
      ),
      home: const SplashScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class WebViewScreen extends StatefulWidget {
  final String url;

  const WebViewScreen({Key? key, required this.url}) : super(key: key);

  @override
  State<WebViewScreen> createState() => _WebViewScreenState();
}

class _WebViewScreenState extends State<WebViewScreen> {
  final Completer<WebViewController> _controller =
      Completer<WebViewController>();
  WebViewController? webViewController;
  bool _isLoading = true;
  bool _hasError = false;
  String _errorMessage = '';
  bool _isConnected = true;
  int _progress = 0;
  late StreamSubscription<List<ConnectivityResult>> _connectivitySubscription;

  @override
  void initState() {
    super.initState();
    // Initialize the WebView immediately
    _initializeWebView();
    // Check connectivity after a short delay to allow UI to load
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkConnectivity();
    });
    // Listen for connectivity changes
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((
      List<ConnectivityResult> result,
    ) {
      // Use the first result or none if list is empty
      ConnectivityResult connectivityResult = result.isNotEmpty
          ? result.first
          : ConnectivityResult.none;
      bool isConnected = connectivityResult != ConnectivityResult.none;
      if (_isConnected != isConnected) {
        _handleConnectivityChange(isConnected);
      }
    });
  }

  @override
  void dispose() {
    _connectivitySubscription.cancel();
    super.dispose();
  }

  Future<void> _handleConnectivityChange(bool isConnected) async {
    if (mounted) {
      setState(() {
        _isConnected = isConnected;

        if (isConnected) {
          // Clear network errors when connection is restored
          if (_errorMessage.contains('No Internet') ||
              _errorMessage.contains('Check You Internet Connection')) {
            _hasError = false;
            _errorMessage = '';
          }

          // Initialize WebView if needed
          if (webViewController == null && !_hasError) {
            _initializeWebView();
          }
          // Reload WebView if already initialized
          else if (webViewController != null) {
            webViewController!.reload();
          }
        } else {
          // Show error when connection is lost
          if (webViewController == null) {
            _hasError = true;
            _errorMessage =
                'No Internet !, Check You Internet Connection. Refresh Again.';
            _isLoading = false;
          }
        }
      });
    }
  }

  Future<void> _checkConnectivity() async {
    try {
      // Use a timeout to prevent hanging
      var connectivityResult = await Connectivity().checkConnectivity().timeout(
        const Duration(seconds: 5),
        onTimeout: () {
          // If the connectivity check times out, assume no connection
          return [ConnectivityResult.none];
        },
      );
      bool isConnected =
          connectivityResult.isNotEmpty &&
          connectivityResult.first != ConnectivityResult.none;

      if (mounted) {
        // Only update state if connection status changed
        if (_isConnected != isConnected) {
          setState(() {
            _isConnected = isConnected;

            // If we're connected, clear any network-related errors
            if (isConnected) {
              if (_errorMessage.contains('No Internet') ||
                  _errorMessage.contains('Check You Internet Connection')) {
                _hasError = false;
                _errorMessage = '';
              }
              // Initialize WebView if not already done
              if (webViewController == null && !_hasError) {
                _initializeWebView();
              }
            }
            // If we're not connected and we don't have a webview yet, show error
            else if (webViewController == null) {
              _hasError = true;
              _errorMessage =
                  'No Internet !, Check You Internet Connection. Refresh Again.';
              _isLoading = false;
            }
          });
        }
      }
    } catch (e) {
      // Handle any errors during connectivity check
      if (_isConnected && mounted) {
        setState(() {
          _isConnected = false;
          _hasError = true;
          _errorMessage =
              'No Internet !, Check You Internet Connection. Refresh Again.';
          _isLoading = false;
        });
      }
    }
  }

  void _initializeWebView() {
    webViewController = WebViewController()
      ..setJavaScriptMode(
        JavaScriptMode.unrestricted,
      ) // Enable full JavaScript support
      ..setBackgroundColor(const Color(0xFF000000)) // Black background
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (int progress) {
            // Only update progress if it's meaningfully changed
            if ((_progress - progress).abs() > 5 && mounted) {
              setState(() {
                _progress = progress;
              });
            }
          },
          onPageStarted: (String url) {
            if (mounted) {
              setState(() {
                _isLoading = true;
                _hasError = false;
                _errorMessage = '';
              });
            }
          },
          onPageFinished: (String url) {
            if (mounted) {
              setState(() {
                _isLoading = false;
              });
            }
          },
          onWebResourceError: (WebResourceError error) {
            // Detailed error handling
            if (mounted) {
              setState(() {
                _isLoading = false;

                // Check connectivity again when we get an error
                _checkConnectivity();

                // Only show error if we're not connected
                if (!_isConnected) {
                  _hasError = true;
                  _errorMessage =
                      'No Internet !, Check You Internet Connection. Refresh Again.';
                } else {
                  // For any other errors when connected, show server problem
                  _hasError = true;
                  _errorMessage = 'Server Problem !, Please try again later.';
                }
              });
            }
          },
          onNavigationRequest: (NavigationRequest request) {
            // Allow all navigation requests
            return NavigationDecision.navigate;
          },
          onUrlChange: (UrlChange change) {
            // Handle URL changes if needed
          },
        ),
      )
      ..setUserAgent(
        "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1",
      )
      ..addJavaScriptChannel(
        'Toaster',
        onMessageReceived: (JavaScriptMessage message) {
          // Handle JavaScript messages from the web page
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(message.message),
                backgroundColor: Colors.black,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
      )
      ..loadRequest(Uri.parse(widget.url));

    _controller.complete(webViewController);
  }

  Future<void> _refresh() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _hasError = false;
        _errorMessage = '';
        _progress = 0;
      });

      await _checkConnectivity();

      // If we're now connected and don't have a webview, initialize it
      if (_isConnected && webViewController == null) {
        _initializeWebView();
      }
      // If we're connected and have a webview, reload it
      else if (_isConnected && webViewController != null) {
        await webViewController!.reload();
      }
    }
  }

  Future<void> _goBack() async {
    if (webViewController != null) {
      if (await webViewController!.canGoBack()) {
        await webViewController!.goBack();
      } else {
        // If we can't go back, close the webview
        Navigator.of(context).pop();
      }
    }
  }

  Future<void> _goForward() async {
    if (webViewController != null) {
      if (await webViewController!.canGoForward()) {
        await webViewController!.goForward();
      }
    }
  }

  Future<void> _reload() async {
    if (webViewController != null) {
      await webViewController!.reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        if (webViewController != null && await webViewController!.canGoBack()) {
          await webViewController!.goBack();
          return false;
        } else {
          // Show confirmation dialog before closing the app
          return (await showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Close App'),
                  content: const Text(
                    'Are you sure you want to close this app?',
                  ),
                  backgroundColor: Colors.black,
                  titleTextStyle: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                  contentTextStyle: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                  ),
                  actions: <Widget>[
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: const Text(
                        'No',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      child: const Text(
                        'Yes',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              )) ??
              false;
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black, // Black background
        body: SafeArea(
          child: Column(
            children: [
              // Adding navigation controls for better iPhone UX
              Container(
                color: Colors.black,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: _goBack,
                    ),
                    IconButton(
                      icon: const Icon(Icons.refresh, color: Colors.white),
                      onPressed: _refresh,
                    ),
                    IconButton(
                      icon: const Icon(Icons.arrow_forward, color: Colors.white),
                      onPressed: _goForward,
                    ),
                  ],
                ),
              ),
              if (_isLoading)
                // Optimized progress indicator
                RepaintBoundary(
                  child: LinearProgressIndicator(
                    backgroundColor: Colors.red,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Colors.cyanAccent,
                    ),
                    value: _progress / 100,
                  ),
                ),
              Expanded(
                child: RepaintBoundary(
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: Colors.cyanAccent, // Neon bright border
                        width: 3.0,
                      ),
                    ),
                    child: _buildContent(),
                  ),
                ),
              ),
            ],
          ),
        ),
        floatingActionButton: (_hasError || !_isConnected)
            ? FloatingActionButton(
                onPressed: _refresh,
                backgroundColor: Colors.red, // Red FAB
                child: const Icon(Icons.refresh, color: Colors.white),
              )
            : null,
      ),
    );
  }

  Widget _buildContent() {
    // If we're connected and have a webview controller, show the webview
    if (_isConnected && webViewController != null) {
      return RepaintBoundary(
        child: WebViewWidget(controller: webViewController!),
      );
    }
    // If we're connected but don't have a webview yet, show loading indicator
    else if (_isConnected && webViewController == null && !_hasError) {
      return const RepaintBoundary(
        child: Center(
          child: CircularProgressIndicator(
            color: Colors.red, // Red loading indicator
          ),
        ),
      );
    }
    // If we have an error, show the error widget
    else if (_hasError) {
      return RepaintBoundary(child: _buildErrorWidget());
    }
    // Default case - show loading indicator
    else {
      return const RepaintBoundary(
        child: Center(
          child: CircularProgressIndicator(
            color: Colors.red, // Red loading indicator
          ),
        ),
      );
    }
  }

  Widget _buildErrorWidget() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _errorMessage.contains('Server')
                  ? Icons.cloud_off
                  : Icons.wifi_off,
              size: 80,
              color: Colors.red, // Red icon
            ),
            const SizedBox(height: 20),
            Text(
              _errorMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white, // White text
              ),
            ),
            const SizedBox(height: 30),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton(
                  onPressed: _refresh,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red, // Red button
                    foregroundColor: Colors.white, // White text
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                      side: const BorderSide(
                        color: Colors.cyanAccent, // Neon bright border
                        width: 2.0,
                      ),
                    ),
                  ),
                  child: const Text('Refresh', style: TextStyle(fontSize: 16)),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                      side: const BorderSide(
                        color: Colors.cyanAccent,
                        width: 2.0,
                      ),
                    ),
                  ),
                  child: const Text('Close', style: TextStyle(fontSize: 16)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}