import 'dart:convert';
import 'dart:io';

/// LINE LAND Multi-Device Live Sync & Local Web Dashboard Server (Pure Dart!)
///
/// Run on your Laptop or VPS:
///   dart run server/bin/server.dart
///
/// Opens:
///   - `http://localhost:8080/admin/`  -> Your Admin Dashboard (Laptop / Smartphone)
///   - `http://localhost:8080/`        -> Public Office & Driver Web App
///   - `http://localhost:8080/api/...` -> Shared JSON sync API
Future<void> main(List<String> args) async {
  final port = int.tryParse(Platform.environment['PORT'] ?? '') ?? 8080;
  final dataFile = File('server/data/db.json');
  final webRootDir = Directory('docs');
  await dataFile.parent.create(recursive: true);

  final server = await HttpServer.bind(InternetAddress.anyIPv4, port);
  stdout.writeln('=================================================');
  stdout.writeln('  LINE LAND Server running on port $port');
  stdout.writeln('  Admin Dashboard: http://localhost:$port/admin/');
  stdout.writeln('  Office & Driver: http://localhost:$port/');
  stdout.writeln('  Database file:   ${dataFile.absolute.path}');
  stdout.writeln('=================================================');

  try {
    final interfaces = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
      includeLoopback: false,
    );
    stdout.writeln('Network URLs (open from phone or connect APK):');
    for (final iface in interfaces) {
      for (final addr in iface.addresses) {
        stdout.writeln('  -> http://${addr.address}:$port/admin/');
      }
    }
  } catch (_) {}

  await for (final request in server) {
    _addCors(request.response);

    if (request.method == 'OPTIONS') {
      request.response.statusCode = HttpStatus.noContent;
      await request.response.close();
      continue;
    }

    final path = request.uri.path;

    try {
      if (request.method == 'GET' && path == '/api/health') {
        await _sendJson(request.response, HttpStatus.ok, {
          'status': 'ok',
          'service': 'LINE LAND Sync Server',
          'paymentPhone': '01050292410',
          'driveOwnerEmail': 'ahmedaboelnga80@gmail.com',
          'timestamp': DateTime.now().toIso8601String(),
        });
      } else if (request.method == 'GET' && path == '/api/state') {
        if (!await dataFile.exists()) {
          await _sendJson(request.response, HttpStatus.ok, _defaultEmptyState());
        } else {
          final content = await dataFile.readAsString();
          request.response
            ..statusCode = HttpStatus.ok
            ..headers.contentType = ContentType.json
            ..write(content);
          await request.response.close();
        }
      } else if (request.method == 'PUT' && path == '/api/state') {
        final body = await utf8.decoder.bind(request).join();
        final decoded = jsonDecode(body);
        if (decoded is! Map<String, dynamic>) {
          await _sendJson(request.response, HttpStatus.badRequest, {
            'error': 'Invalid state JSON payload',
          });
          continue;
        }
        final tmpFile = File('${dataFile.path}.tmp');
        await tmpFile.writeAsString(body, flush: true);
        await tmpFile.rename(dataFile.path);
        await _sendJson(request.response, HttpStatus.ok, {'saved': true});
      } else if (request.method == 'GET' && await webRootDir.exists()) {
        await _serveStaticFile(request.response, webRootDir, path);
      } else {
        await _sendJson(request.response, HttpStatus.notFound, {
          'error': 'Route not found: $path',
        });
      }
    } catch (e) {
      await _sendJson(request.response, HttpStatus.internalServerError, {
        'error': e.toString(),
      });
    }
  }
}

Future<void> _serveStaticFile(
  HttpResponse response,
  Directory webRoot,
  String rawPath,
) async {
  var rel = rawPath;
  if (rel == '/admin') {
    response.statusCode = HttpStatus.movedPermanently;
    response.headers.set('Location', '/admin/');
    await response.close();
    return;
  }
  if (rel.startsWith('/')) rel = rel.substring(1);
  if (rel.isEmpty || rel.endsWith('/')) {
    rel = '${rel}index.html';
  }
  // Prevent directory traversal
  if (rel.contains('..')) {
    response.statusCode = HttpStatus.forbidden;
    await response.close();
    return;
  }

  var file = File('${webRoot.path}${Platform.pathSeparator}$rel');
  if (!await file.exists()) {
    // SPA fallback to admin or public index.html
    final fallback = rel.startsWith('admin/') ? 'admin/index.html' : 'index.html';
    file = File('${webRoot.path}${Platform.pathSeparator}$fallback');
  }

  if (!await file.exists()) {
    response.statusCode = HttpStatus.notFound;
    response.write('Not Found');
    await response.close();
    return;
  }

  response.headers.contentType = _contentTypeFor(file.path);
  // Adjust base href dynamically when served locally on localhost instead of GitHub Pages subpath
  if (file.path.endsWith('index.html')) {
    var html = await file.readAsString();
    html = html
        .replaceAll('<base href="/Linelanda/admin/">', '<base href="/admin/">')
        .replaceAll('<base href="/Linelanda/">', '<base href="/">');
    response.write(html);
    await response.close();
    return;
  }

  await response.addStream(file.openRead());
  await response.close();
}

ContentType _contentTypeFor(String path) {
  final lower = path.toLowerCase();
  if (lower.endsWith('.html')) return ContentType.html;
  if (lower.endsWith('.js') || lower.endsWith('.mjs')) {
    return ContentType('application', 'javascript', charset: 'utf-8');
  }
  if (lower.endsWith('.css')) return ContentType('text', 'css', charset: 'utf-8');
  if (lower.endsWith('.json')) return ContentType.json;
  if (lower.endsWith('.png')) return ContentType('image', 'png');
  if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) {
    return ContentType('image', 'jpeg');
  }
  if (lower.endsWith('.svg')) return ContentType('image', 'svg+xml');
  if (lower.endsWith('.ico')) return ContentType('image', 'x-icon');
  if (lower.endsWith('.wasm')) return ContentType('application', 'wasm');
  if (lower.endsWith('.ttf') || lower.endsWith('.otf')) {
    return ContentType('font', 'ttf');
  }
  return ContentType.binary;
}

void _addCors(HttpResponse response) {
  response.headers
    ..set('Access-Control-Allow-Origin', '*')
    ..set('Access-Control-Allow-Methods', 'GET, PUT, POST, OPTIONS')
    ..set('Access-Control-Allow-Headers', 'Content-Type, Authorization');
}

Future<void> _sendJson(
  HttpResponse response,
  int statusCode,
  Map<String, dynamic> data,
) async {
  response
    ..statusCode = statusCode
    ..headers.contentType = ContentType.json
    ..write(jsonEncode(data));
  await response.close();
}

Map<String, dynamic> _defaultEmptyState() {
  return {
    'settings': {
      'brandName': 'LINE LAND',
      'paymentPhone': '01050292410',
      'instaPayHandle': '01050292410',
      'orderFeeEgp': 2.0,
      'trialDays': 7,
      'graceLimitEgp': 50.0,
      'lowBalanceThresholdEgp': 50.0,
      'driveOwnerEmail': 'ahmedaboelnga80@gmail.com',
      'driveWebhookUrl':
          'https://script.google.com/macros/s/AKfycbyBIPylQDakzFW1lUTBC0OftBXSvmc0xnyYoPZk3oac8iHFs7dQbLR91nOMURXtM0Vk/exec',
    },
    'users': [
      {
        'id': 'usr_admin',
        'name': 'إدارة LINE LAND',
        'phone': '01050292410',
        'pin': '1234',
        'role': 'superAdmin',
      },
    ],
    'offices': [],
    'drivers': [],
    'customers': [],
    'orders': [],
    'topUpRequests': [],
    'walletTransactions': [],
    'settlements': [],
  };
}
