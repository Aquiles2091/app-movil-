import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../services/password_service.dart';

class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static const _dbName = 'albaran_paquetes.db';
  static const _dbVersion = 4;

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);

    return openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await _crearTablaUsuarios(db);
    await _crearTablaAlbaranes(db);
    await _crearTablaSecuencia(db);
    await _insertarUsuariosDemo(db);
  }

  Future<void> _crearTablaUsuarios(Database db) async {
    await db.execute('''
      CREATE TABLE usuarios (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        numero_mensajero TEXT NOT NULL UNIQUE,
        nombre TEXT NOT NULL,
        password_hash TEXT NOT NULL,
        rol TEXT NOT NULL
      )
    ''');
  }

  Future<void> _crearTablaAlbaranes(Database db) async {
    await db.execute('''
      CREATE TABLE albaranes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        numero_albaran TEXT NOT NULL UNIQUE,
        numero_cliente TEXT NOT NULL,
        numero_referencia TEXT NOT NULL,
        numero_bultos INTEGER NOT NULL,
        tipo_operacion TEXT NOT NULL,
        tipo_servicio TEXT NOT NULL,
        tipo_paquete TEXT NOT NULL,
        fecha_creacion TEXT NOT NULL,
        facturado INTEGER NOT NULL DEFAULT 0,
        codigo_escaneado TEXT,
        nombre_destinatario TEXT,
        id_destinatario TEXT,
        firma_destinatario TEXT,
        usuario_id INTEGER,
        usuario_numero TEXT,
        usuario_nombre TEXT,
        usuario_rol TEXT,
        FOREIGN KEY (usuario_id) REFERENCES usuarios(id)
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_albaranes_cliente ON albaranes(numero_cliente)
    ''');

    await db.execute('''
      CREATE INDEX idx_albaranes_facturado ON albaranes(facturado)
    ''');
  }

  Future<void> _crearTablaSecuencia(Database db) async {
    await db.execute('''
      CREATE TABLE secuencia_albaran (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        ultimo_numero INTEGER NOT NULL DEFAULT 0,
        prefijo TEXT NOT NULL DEFAULT 'ALB'
      )
    ''');

    await db.insert('secuencia_albaran', {
      'id': 1,
      'ultimo_numero': 0,
      'prefijo': 'ALB',
    });
  }

  Future<void> _insertarUsuariosDemo(Database db) async {
    await db.insert('usuarios', {
      'numero_mensajero': 'MSG001',
      'nombre': 'Juan Mensajero',
      'password_hash': PasswordService.hash('1234'),
      'rol': 'mensajero',
    });
    await db.insert('usuarios', {
      'numero_mensajero': 'ADM001',
      'nombre': 'Ana Administradora',
      'password_hash': PasswordService.hash('admin'),
      'rol': 'administrador',
    });
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
        'ALTER TABLE albaranes ADD COLUMN codigo_escaneado TEXT',
      );
      await db.execute(
        'ALTER TABLE albaranes ADD COLUMN nombre_destinatario TEXT',
      );
      await db.execute(
        'ALTER TABLE albaranes ADD COLUMN id_destinatario TEXT',
      );
    }
    if (oldVersion < 3) {
      await db.execute(
        'ALTER TABLE albaranes ADD COLUMN firma_destinatario TEXT',
      );
    }
    if (oldVersion < 4) {
      await _crearTablaUsuarios(db);
      await _insertarUsuariosDemo(db);
      await db.execute('ALTER TABLE albaranes ADD COLUMN usuario_id INTEGER');
      await db.execute(
        'ALTER TABLE albaranes ADD COLUMN usuario_numero TEXT',
      );
      await db.execute(
        'ALTER TABLE albaranes ADD COLUMN usuario_nombre TEXT',
      );
      await db.execute('ALTER TABLE albaranes ADD COLUMN usuario_rol TEXT');
    }
  }

  Future<String> getDatabaseFilePath() async {
    final dbPath = await getDatabasesPath();
    return join(dbPath, _dbName);
  }
}
