
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

void main() {
  runApp(const URKBrowser());
}

class URKBrowser extends StatelessWidget {
  const URKBrowser({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'URK Browser',
      theme: ThemeData(
        colorSchemeSeed: Colors.blue,
        useMaterial3: true,
      ),
      home: const BrowserHome(),
    );
  }
}

class BrowserHome extends StatefulWidget {
  const BrowserHome({super.key});

  @override
  State<BrowserHome> createState() => _BrowserHomeState();
}

class _BrowserHomeState extends State<BrowserHome> {
  late final WebViewController controller;
  final addressController = TextEditingController();

  @override
  void initState() {
    super.initState();

    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) {
            addressController.text = url;
          },
          onPageFinished: (url) {
            addressController.text = url;
          },
        ),
      )
      ..loadRequest(Uri.parse('https://www.google.com'));

    addressController.text = 'https://www.google.com';
  }

  void searchWeb() {
    String input = addressController.text.trim();

    if (input.isEmpty) return;

    final uri = Uri.tryParse(input);

    if (uri != null &&
        uri.hasScheme &&
        uri.host.contains('.')) {
      controller.loadRequest(uri);
    } else if (input.contains('.') && !input.contains(' ')) {
      controller.loadRequest(Uri.parse('https://$input'));
    } else {
      final query = Uri.encodeComponent(input);
      controller.loadRequest(
        Uri.parse('https://www.google.com/search?q=$query'),
      );
    }
  }

  @override
  void dispose() {
    addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'URK Browser',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => controller.reload(),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: addressController,
                    keyboardType: TextInputType.url,
                    textInputAction: TextInputAction.go,
                    onSubmitted: (_) => searchWeb(),
                    decoration: InputDecoration(
                      hintText: 'Search Google or enter website',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.arrow_forward),
                  onPressed: searchWeb,
                ),
              ],
            ),
          ),
          Expanded(
            child: WebViewWidget(controller: controller),
          ),
        ],
      ),
      bottomNavigationBar: BottomAppBar(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () async {
                if (await controller.canGoBack()) {
                  controller.goBack();
                }
              },
            ),
            IconButton(
              icon: const Icon(Icons.arrow_forward),
              onPressed: () async {
                if (await controller.canGoForward()) {
                  controller.goForward();
                }
              },
            ),
            IconButton(
              icon: const Icon(Icons.home),
              onPressed: () {
                controller.loadRequest(
                  Uri.parse('https://www.google.com'),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
