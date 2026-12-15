import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LogoService {
  static const String _logoKey = 'user_custom_logo_path';

  // Guarda la ruta de la imagen seleccionada por el usuario
  static Future<String?> pickAndSaveLogo() async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_logoKey, image.path);
      return image.path;
    }
    return null;
  }

  // Obtiene la ruta guardada
  static Future<String?> getLogoPath() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_logoKey);
  }

  // Elimina el logo si el usuario lo quiere quitar
  static Future<void> removeLogo() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_logoKey);
  }
}
