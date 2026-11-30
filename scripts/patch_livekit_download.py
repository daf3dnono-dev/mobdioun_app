"""Retry transient GitHub CDN failures without bypassing SHA-256 checks."""
from pathlib import Path

packages = list((Path.home() / '.pub-cache/hosted/pub.dev').glob('livekit_ffi-*/hook/build.dart'))
assert packages, 'LiveKit hook missing after pub get'
helper = '''
Future<http.Response> _getRelease(Uri url) async {
  http.Response? last;
  for (var attempt = 0; attempt < 4; attempt++) {
    try {
      final fresh = url.replace(queryParameters: {
        ...url.queryParameters,
        'ci_download': DateTime.now().microsecondsSinceEpoch.toString(),
      });
      last = await http.get(fresh).timeout(_httpTimeout);
      if (_isSuccess(last.statusCode)) return last;
      if (![408, 429, 500, 502, 503, 504, 618].contains(last.statusCode)) return last;
    } catch (_) {
      if (attempt == 3) rethrow;
    }
    if (attempt < 3) await Future<void>.delayed(Duration(seconds: 2 * (attempt + 1)));
  }
  return last!;
}

'''
for path in packages:
    s = path.read_text()
    if '_getRelease(Uri url)' in s:
        continue
    assert 'http.get(zipUrl).timeout(_httpTimeout)' in s
    assert ".get(Uri.parse('$zipUrl.sha256'))" in s
    s = s.replace('http.get(zipUrl).timeout(_httpTimeout)', '_getRelease(zipUrl)')
    s = s.replace("http\n      .get(Uri.parse('$zipUrl.sha256'))\n      .timeout(_httpTimeout)", "_getRelease(Uri.parse('$zipUrl.sha256'))")
    assert "final shaResp = await _getRelease" in s
    s += helper
    path.write_text(s)
    print('Patched LiveKit download retries; checksum verification retained.')
