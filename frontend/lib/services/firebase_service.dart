import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class FirebaseService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final DatabaseReference database = FirebaseDatabase.instance.ref();

  /// Obtiene el ID del usuario autenticado
  static Future<String?> getUserId() async {
    final user = _auth.currentUser;
    return user?.uid;
  }

  /// Cierra la sesión del usuario
  static Future<void> signOut() async {
    await _auth.signOut();
  }
}
