import 'dart:html' as html;

Future<void> openNewWindow(String route) async {
  html.window.open(route, '_blank');
}