
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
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

  final TextEditingController searchController =
      TextEditingController();

  bool loading = false;
  double progress = 0;
  String currentUrl = 'https://www.google.com';

  @override
  void initState() {
    super.initState();

    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (value) {
            setState(() {
              progress = value / 100;
              loading = value < 100;
            });
          },
          onPageStarted: (url) {
            setState(() {
              currentUrl = url;
              searchController.text = url;
            });
          },
          onPageFinished: (url) {
            setState(() {
              currentUrl = url;
              searchController.text = url;
              loading = false;
            });
          },
        ),
      )
      ..loadRequest(Uri.parse('https://www.google.com'));
  }

  void search(String value) {
    String text = value.trim();

    if (text.isEmpty) return;

    final Uri uri = Uri.tryParse(text) ?? Uri();

    if (uri.hasScheme &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty) {
      controller.loadRequest(uri);
    } else {
      final url =
          'https://www.google.com/search?q=${Uri.encodeQueryComponent(text)}';
      controller.loadRequest(Uri.parse(url));
    }
  }

  void openSite(String url) {
    controller.loadRequest(Uri.parse(url));
  }

  @override
  void dispose() {
    searchController.dispose();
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
            icon: const Icon(Icons.download),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Download Manager is coming next'),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(10),
            child: TextField(
              controller: searchController,
              onSubmitted: search,
              decoration: InputDecoration(
                hintText: 'Search Google or enter website',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.arrow_forward),
                  onPressed: () =>
                      search(searchController.text),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
              ),
            ),
          ),

          SizedBox(
            height: 45,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                siteButton('Google', Icons.search,
                    'https://www.google.com'),
                siteButton('YouTube', Icons.play_circle,
                    'https://www.youtube.com'),
                siteButton('Facebook', Icons.facebook,
                    'https://www.facebook.com'),
                siteButton('Gmail', Icons.email,
                    'https://mail.google.com'),
                siteButton('Yahoo', Icons.mail,
                    'https://mail.yahoo.com'),
              ],
            ),
          ),

          if (loading)
            LinearProgressIndicator(value: progress),

          Expanded(
            child: WebViewWidget(controller: controller),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () async {
                if (await controller.canGoBack()) {
                  await controller.goBack();
                }
              },
            ),
            IconButton(
              icon: const Icon(Icons.arrow_forward),
              onPressed: () async {
                if (await controller.canGoForward()) {
                  await controller.goForward();
                }
              },
            ),
            IconButton(
              icon: const Icon(Icons.home),
              onPressed: () => openSite(
                'https://www.google.com',
              ),
            ),
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () => controller.reload(),
            ),
          ],
        ),
      ),
    );
  }

  Widget siteButton(
    String name,
    IconData icon,
    String url,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: OutlinedButton.icon(
        onPressed: () => openSite(url),
        icon: Icon(icon, size: 18),
        label: Text(name),
      ),
    );
  }
}
