
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';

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

class DownloadItem {
  String name;
  String path;
  double progress;
  bool completed;
  String error;

  DownloadItem({
    required this.name,
    required this.path,
    this.progress = 0,
    this.completed = false,
    this.error = '',
  });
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

  final TextEditingController downloadController =
      TextEditingController();

  final Dio dio = Dio();

  final List<DownloadItem> downloads = [];

  bool loading = false;
  bool desktopMode = false;

  double progress = 0;

  String currentUrl = 'https://www.google.com';

  static const String desktopUserAgent =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) '
      'AppleWebKit/537.36 (KHTML, like Gecko) '
      'Chrome/131.0.0.0 Safari/537.36';

  @override
  void initState() {
    super.initState();

    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (value) {
            if (!mounted) return;
            setState(() {
              progress = value / 100;
              loading = value < 100;
            });
          },
          onPageStarted: (url) {
            if (!mounted) return;
            setState(() {
              currentUrl = url;
              searchController.text = url;
            });
          },
          onPageFinished: (url) {
            if (!mounted) return;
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
    final text = value.trim();

    if (text.isEmpty) return;

    final uri = Uri.tryParse(text);

    if (uri != null &&
        uri.hasScheme &&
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

  // Desktop Mode
  Future<void> toggleDesktopMode() async {
    setState(() {
      desktopMode = !desktopMode;
    });

    await controller.setUserAgent(
      desktopMode ? desktopUserAgent : null,
    );

    await controller.reload();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          desktopMode
              ? 'Desktop Mode Enabled'
              : 'Mobile Mode Enabled',
        ),
      ),
    );
  }

  // Download file
  Future<void> startDownload(String url) async {
    final uri = Uri.tryParse(url.trim());

    if (uri == null ||
        !uri.hasScheme ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid download URL')),
      );
      return;
    }

    String filename = uri.pathSegments.isNotEmpty
        ? uri.pathSegments.last
        : 'download_${DateTime.now().millisecondsSinceEpoch}';

    filename = Uri.decodeComponent(filename);

    if (filename.isEmpty || !filename.contains('.')) {
      filename =
          'download_${DateTime.now().millisecondsSinceEpoch}';
    }

    Directory? directory;

    try {
      directory = await getDownloadsDirectory();
    } catch (_) {}

    directory ??= await getApplicationDocumentsDirectory();

    final filePath = '${directory.path}/$filename';

    final item = DownloadItem(
      name: filename,
      path: filePath,
    );

    setState(() {
      downloads.insert(0, item);
    });

    try {
      await dio.download(
        uri.toString(),
        filePath,
        deleteOnError: true,
        onReceiveProgress: (received, total) {
          if (!mounted) return;

          setState(() {
            if (total > 0) {
              item.progress = received / total;
            }
          });
        },
      );

      if (!mounted) return;

      setState(() {
        item.progress = 1;
        item.completed = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$filename downloaded successfully'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        item.error = e.toString();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Download failed: $e')),
      );
    }
  }

  // Download URL dialog
  void showDownloadDialog() {
    downloadController.clear();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Download File'),
          content: TextField(
            controller: downloadController,
            decoration: const InputDecoration(
              hintText: 'Enter download URL',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton.icon(
              icon: const Icon(Icons.download),
              label: const Text('Download'),
              onPressed: () {
                final url = downloadController.text.trim();

                if (url.isEmpty) return;

                Navigator.pop(context);
                startDownload(url);
              },
            ),
          ],
        );
      },
    );
  }

  // Download Manager
  void showDownloadManager() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, refresh) {
            return SizedBox(
              height: MediaQuery.of(context).size.height * 0.65,
              child: Column(
                children: [
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Download Manager',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const Divider(),
                  Expanded(
                    child: downloads.isEmpty
                        ? const Center(
                            child: Text('No downloads yet'),
                          )
                        : ListView.builder(
                            itemCount: downloads.length,
                            itemBuilder: (context, index) {
                              final item = downloads[index];

                              return ListTile(
                                leading: Icon(
                                  item.completed
                                      ? Icons.check_circle
                                      : Icons.downloading,
                                  color: item.completed
                                      ? Colors.green
                                      : Colors.blue,
                                ),
                                title: Text(
                                  item.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: item.error.isNotEmpty
                                    ? const Text(
                                        'Download failed',
                                        style: TextStyle(
                                          color: Colors.red,
                                        ),
                                      )
                                    : Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          LinearProgressIndicator(
                                            value: item.progress,
                                          ),
                                          Text(
                                            item.completed
                                                ? 'Completed'
                                                : '${(item.progress * 100).toStringAsFixed(0)}%',
                                          ),
                                        ],
                                      ),
                                trailing: item.completed
                                    ? IconButton(
                                        icon: const Icon(Icons.open_in_new),
                                        onPressed: () {
                                          OpenFilex.open(item.path);
                                        },
                                      )
                                    : null,
                              );
                            },
                          ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () {
                              Navigator.pop(context);
                              showDownloadDialog();
                            },
                            icon: const Icon(Icons.add),
                            label: const Text('New Download'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  void dispose() {
    searchController.dispose();
    downloadController.dispose();
    dio.close();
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
            tooltip: 'Download Manager',
            icon: const Icon(Icons.download),
            onPressed: showDownloadManager,
          ),
          IconButton(
            tooltip: desktopMode ? 'Mobile Mode' : 'Desktop Mode',
            icon: Icon(
              desktopMode
                  ? Icons.phone_android
                  : Icons.desktop_windows,
            ),
            onPressed: toggleDesktopMode,
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'download') {
                showDownloadDialog();
              } else if (value == 'desktop') {
                toggleDesktopMode();
              } else if (value == 'home') {
                openSite('https://www.google.com');
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'download',
                child: Text('Download File'),
              ),
              const PopupMenuItem(
                value: 'desktop',
                child: Text('Toggle Desktop Mode'),
              ),
              const PopupMenuItem(
                value: 'home',
                child: Text('Home'),
              ),
            ],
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
                  onPressed: () => search(searchController.text),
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
