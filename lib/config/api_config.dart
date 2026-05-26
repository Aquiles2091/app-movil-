/// URL base de la API en Render (o local para desarrollo).
///
/// Producción: sustituya por su URL de Render, por ejemplo:
/// `https://albaran-paquetes-api.onrender.com`
///
/// Emulador Android + API local: `http://10.0.2.2:3000`
/// Compilar con URL personalizada:
/// `flutter run --dart-define=API_URL=https://su-api.onrender.com`
class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://10.0.2.2:3000',
  );

  static String get apiPrefix => '$baseUrl/api';
}
