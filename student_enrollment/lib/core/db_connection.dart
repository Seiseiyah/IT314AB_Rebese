import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:postgres/postgres.dart';

/// Single shared connection to the Neon PostgreSQL database.
/// Credentials come from `.env` via flutter_dotenv.
class DbConnection {
  DbConnection._();

  static final DbConnection instance = DbConnection._();

  Connection? _connection;
  bool _isConnecting = false;

  Connection? get connection => _connection;
  bool get isConnected => _connection != null;

  Future<Connection> connect() async {
    if (_connection != null) return _connection!;

    if (_isConnecting) {
      while (_isConnecting) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      if (_connection != null) return _connection!;
      throw Exception('Database connection failed.');
    }

    _isConnecting = true;
    try {
      final host = dotenv.env['DB_HOST']!;
      final port = int.parse(dotenv.env['DB_PORT'] ?? '5432');
      final database = dotenv.env['DB_NAME']!;
      final username = dotenv.env['DB_USER']!;
      final password = dotenv.env['DB_PASSWORD']!;

      final connection = await Connection.open(
        Endpoint(
          host: host,
          port: port,
          database: database,
          username: username,
          password: password,
        ),
        settings: const ConnectionSettings(
          sslMode: SslMode.require,
          connectTimeout: Duration(seconds: 15),
        ),
      );
      _connection = connection;
      return connection;
    } finally {
      _isConnecting = false;
    }
  }

  Future<bool> testConnection() async {
    try {
      final conn = await connect();
      final result = await conn.execute('SELECT 1 AS ok;');
      return result.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<void> close() async {
    await _connection?.close();
    _connection = null;
  }
}
