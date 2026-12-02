class UsuarioActual {
  static Map<String, dynamic>? usuario;

  static bool get isAdmin {
    return usuario != null && usuario!['rol'] == 'admin';
  }
}
