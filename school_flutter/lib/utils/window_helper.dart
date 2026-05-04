import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

class WindowHelper {
  /// Ouvre une nouvelle fenêtre
  static Future<void> openNewWindow(String route) async {
    if (kIsWeb) {
      print('⚠️ Ouverture de fenêtre non supportée sur le web');
      return;
    }
    
    if (Platform.isLinux) {
      print('⚠️ Les fenêtres multiples ne sont pas supportées sur Linux');
      print('💡 desktop_multi_window ne supporte que Windows et macOS');
      return;
    }
    
    if (Platform.isWindows || Platform.isMacOS) {
      print('⚠️ Fonctionnalité multi-fenêtre désactivée pour le moment');
      print('💡 Pour activer : décommentez le code dans window_helper.dart');
      
      // TODO: Décommenter quand vous êtes sur Windows/macOS
      /*
      import 'dart:convert';
      import 'package:flutter/material.dart';
      import 'package:desktop_multi_window/desktop_multi_window.dart';
      
      final window = await DesktopMultiWindow.createWindow(
        jsonEncode({'route': route}),
      );
      await window.setFrame(const Offset(100, 100) & const Size(1024, 768));
      await window.show();
      */
    } else {
      print('⚠️ Les fenêtres multiples ne sont pas supportées sur mobile');
    }
  }
}