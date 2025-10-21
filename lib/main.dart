// ignore_for_file: unrelated_type_equality_checks

import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'splash_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:window_manager/window_manager.dart';
import 'dart:io' as io;
import 'dart:async';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_windows/webview_windows.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  if (!kIsWeb && io.Platform.isWindows) {
    await windowManager.ensureInitialized();
    
    WindowOptions windowOptions = const WindowOptions(
      size: Size(800, 600),
      minimumSize: Size(800, 600),
      center: true,
      backgroundColor: Colors.transparent,
      skipTaskbar: false,
      titleBarStyle: TitleBarStyle.hidden,
      windowButtonVisibility: false,
      title: 'CELLO CITY',
      fullScreen: true,
    );

    await windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.show();
      await windowManager.focus();
      await windowManager.maximize();
    });
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CELLO CITY',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.red),
        useMaterial3: true,
      ),
      home: const SplashScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class WebViewScreen extends StatefulWidget {
  final String url;

  const WebViewScreen({super.key, required this.url});

  @override
  State<WebViewScreen> createState() => _WebViewScreenState();
}

class _WebViewScreenState extends State<WebViewScreen> {
  bool _hasError = false;
  String _errorMessage = '';
  bool _isConnected = true;
  late StreamSubscription<List<ConnectivityResult>> _connectivitySubscription;

  WebViewController? _webViewController;
  WebviewController? _windowsController;

  @override
  void initState() {
    super.initState();
    _checkConnectivity();
    _setupConnectivityListener();
    if (io.Platform.isWindows) {
      _initializeWindowsWebView();
    } else if (!kIsWeb) {
      _initializeWebView();
    }
  }

  Future<void> _initializeWindowsWebView() async {
    try {
      _windowsController = WebviewController();
      await _windowsController!.initialize();
      await _windowsController!.setBackgroundColor(Colors.transparent);
      await _windowsController!.loadUrl(widget.url);
      
      if (mounted) {
        setState(() {
          _hasError = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _hasError = true;
          _errorMessage = 'Failed to initialize Windows WebView: $e';
        });
      }
    }
  }

  void _setupConnectivityListener() {
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((result) {
      bool isConnected = result != ConnectivityResult.none;
      if (_isConnected != isConnected) {
        _handleConnectivityChange(isConnected);
      }
    });
  }

  @override
  void dispose() {
    _connectivitySubscription.cancel();
    _windowsController?.dispose();
    super.dispose();
  }

  Future<void> _handleConnectivityChange(bool isConnected) async {
    if (mounted) {
      setState(() {
        _isConnected = isConnected;
        if (isConnected && _errorMessage.contains('No internet connection')) {
          _hasError = false;
          _errorMessage = '';
          _webViewController?.reload();
        }
      });
    }
  }

  Future<void> _checkConnectivity() async {
    try {
      var result = await Connectivity().checkConnectivity();
      if (mounted) {
        setState(() {
          _isConnected = result != ConnectivityResult.none;
          if (!_isConnected) {
            _hasError = true;
            _errorMessage = 'No internet connection';
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isConnected = false;
          _hasError = true;
          _errorMessage = 'Could not check internet connection';
        });
      }
    }
  }

  Future<void> _initializeWebView() async {
    if (kIsWeb) {
      return;
    }

    try {
      final controller = WebViewController();
      await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      await controller.setNavigationDelegate(
        NavigationDelegate(
          onProgress: (int progress) {
            debugPrint('WebView loading: $progress%');
          },
          onPageStarted: (_) {
            if (mounted) {
              setState(() {
                _hasError = false;
              });
            }
          },
          onPageFinished: (_) {
            if (mounted) {
              setState(() {
                _hasError = false;
              });
            }
          },
          onWebResourceError: (error) {
            if (mounted) {
              setState(() {
                _hasError = true;
                _errorMessage = 'Failed to load: ${error.description}';
              });
            }
          },
          onNavigationRequest: (request) {
            if (request.url.startsWith(widget.url)) {
              return NavigationDecision.navigate;
            }
            return NavigationDecision.prevent;
          },
        ),
      );
      await controller.loadRequest(Uri.parse(widget.url));
      
      if (mounted) {
        setState(() {
          _webViewController = controller;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _hasError = true;
          _errorMessage = 'Failed to initialize: $e';
        });
      }
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) async {
        if (didPop) {
          return;
        }
        final bool shouldPop = (await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Close App'),
            content: const Text('Are you sure you want to close this app?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('No'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Yes'),
              ),
            ],
          ),
        )) ?? false;
        
        if (shouldPop && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(15.0),
          child: AppBar(
            backgroundColor: const Color.fromARGB(255, 0, 0, 0),
            automaticallyImplyLeading: false,
            actions: !kIsWeb && io.Platform.isWindows ? [
              IconButton(
                icon: const Icon(Icons.minimize, size: 14, color: Colors.white),
                padding: EdgeInsets.zero,
                onPressed: () async {
                  await windowManager.minimize();
                },
              ),
              IconButton(
                icon: const Icon(Icons.crop_square, size: 14, color: Colors.white),
                padding: EdgeInsets.zero,
                onPressed: () async {
                  if (await windowManager.isMaximized()) {
                    await windowManager.restore();
                  } else {
                    await windowManager.maximize();
                  }
                },
              ),
              IconButton(
                icon: const Icon(Icons.close, size: 14, color: Colors.white),
                padding: EdgeInsets.zero,
                onPressed: () async {
                  final shouldClose = await showDialog<bool>(
                    context: context,
                    barrierDismissible: false,
                    builder: (context) => AlertDialog(
                      title: const Text('Close App'),
                      content: const Text('Are you sure you want to close this app?'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(false),
                          child: const Text('No'),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).pop(true);
                            io.exit(0);
                          },
                          child: const Text('Yes'),
                        ),
                      ],
                    ),
                  ) ?? false;

                  if (shouldClose) {
                    io.exit(0);
                  }
                },
              ),
              const SizedBox(width: 4),
            ] : null,
          ),
        ),
        body: !_isConnected
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'No internet connection',
                    style: TextStyle(color: Colors.red, fontSize: 18),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _checkConnectivity,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            )
          : _hasError
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _errorMessage,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontSize: 18,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: () => _webViewController?.reload(),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              )
            : io.Platform.isWindows
              ? _windowsController == null
                ? const Center(
                    child: CircularProgressIndicator(),
                  )
                : Webview(_windowsController!)
              : kIsWeb
                ? const Center(
                    child: CircularProgressIndicator(),
                  )
                : _webViewController == null
                  ? const Center(
                      child: CircularProgressIndicator(),
                    )
                  : WebViewWidget(controller: _webViewController!),
      ),
    );
  }
}