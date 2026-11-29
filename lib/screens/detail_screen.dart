import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:material_ui/material_ui.dart';

import '../models/monitor_item.dart';
import '../services/web_config.dart';

/// WebView interaktif: login Google pertama kali, lihat detail, absen/selfie.
class DetailScreen extends StatefulWidget {
  const DetailScreen({super.key, required this.item});
  final MonitorItem item;

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  InAppWebViewController? _controller;
  double _progress = 0;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final c = _controller;
        if (c != null && await c.canGoBack()) {
          await c.goBack();
        } else if (context.mounted) {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.item.label),
          actions: [
            IconButton(
              tooltip: 'Muat ulang',
              icon: const Icon(Icons.refresh),
              onPressed: () => _controller?.reload(),
            ),
          ],
          bottom: _progress < 1
              ? PreferredSize(
                  preferredSize: const Size.fromHeight(3),
                  child: LinearProgressIndicator(value: _progress),
                )
              : null,
        ),
        body: InAppWebView(
          initialUrlRequest: URLRequest(url: WebUri(widget.item.url)),
          initialSettings: buildWebSettings(),
          onWebViewCreated: (c) => _controller = c,
          onProgressChanged: (c, p) => setState(() => _progress = p / 100),
          onGeolocationPermissionsShowPrompt: onGeoPrompt,
          onPermissionRequest: onWebPermissionRequest,
        ),
      ),
    );
  }
}
