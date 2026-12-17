import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

class ApiCache {
  final Directory folder;
  ApiCache(this.folder);
  static final shared = ApiCache(
    Directory('${Directory.systemTemp.path}/plated_catalogue'),
  );
  Future<http.Response> get(
    Uri uri, {
    http.Client? client,
    Map<String, String>? headers,
  }) async {
    final args = Map.of(uri.queryParameters)..remove('api_key');
    final key = uri.replace(queryParameters: args).toString();
    // Limit the cache to 64 slots. Check keys before reusing a slot.
    var hash = 0;
    for (final b in key.codeUnits) {
      hash = (hash * 31 + b) % 64;
    }
    final file = File('${folder.path}/$hash.json');
    try {
      final data = jsonDecode(await file.readAsString());
      final age = DateTime.now().millisecondsSinceEpoch - (data['time'] as int);
      if (data['key'] == key &&
          age >= 0 &&
          age < const Duration(hours: 12).inMilliseconds) {
        return http.Response.bytes(base64Decode(data['body']), 200);
      }
    } catch (_) {
      /* Missing or invalid entry. */
    }
    final r =
        await (client?.get(uri, headers: headers) ??
                http.get(uri, headers: headers))
            .timeout(const Duration(seconds: 12));
    if (r.statusCode == 429) {
      throw StateError('Limite de pedidos atingido. Tenta mais tarde.');
    }
    if (r.statusCode == 200 && r.bodyBytes.length <= 524288) {
      try {
        jsonDecode(utf8.decode(r.bodyBytes));
        await folder.create(recursive: true);
        await file.writeAsString(
          jsonEncode({
            'time': DateTime.now().millisecondsSinceEpoch,
            'key': key,
            'body': base64Encode(r.bodyBytes),
          }),
        );
      } catch (_) {
        /* A cache failure should not hide the response. */
      }
    }
    return r;
  }
}
