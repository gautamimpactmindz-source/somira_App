import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class ContactUsView extends StatefulWidget {
  const ContactUsView({
    super.key,
    this.email = 'admin@somirapp.com',
  });

  final String email;

  static Uri outlookComposeUri(String email) {
    return Uri.parse(
      'https://outlook.live.com/mail/0/deeplink/compose?to=${Uri.encodeComponent(email)}',
    );
  }

  @override
  State<ContactUsView> createState() => _ContactUsViewState();
}

class _ContactUsViewState extends State<ContactUsView> {
  late final WebViewController _controller;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (mounted) {
              setState(() => _isLoading = false);
            }
          },
        ),
      )
      ..loadRequest(ContactUsView.outlookComposeUri(widget.email));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Contact Us'),
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading)
            const Center(
              child: CircularProgressIndicator(),
            ),
        ],
      ),
    );
  }
}
