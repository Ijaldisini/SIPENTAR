import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../core/auth/session_scope.dart';
import '../../core/network/api_config.dart';
import '../../core/storage/token_storage.dart';

/// Menampilkan gambar diagnosis dari endpoint terautentikasi tanpa meletakkan
/// token pada URL atau berbagi cache gambar lintas sesi.
class AuthenticatedDiagnosisImage extends StatefulWidget {
  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget Function(BuildContext, Object, StackTrace?)? errorBuilder;
  final http.Client? httpClient;
  final Future<String?> Function()? tokenLoader;
  final String? baseUrlOverride;
  final bool? isReleaseModeOverride;
  final ValueListenable<int>? sessionGeneration;
  final int maxImageBytes;

  const AuthenticatedDiagnosisImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.errorBuilder,
    this.httpClient,
    this.tokenLoader,
    this.baseUrlOverride,
    this.isReleaseModeOverride,
    this.sessionGeneration,
    this.maxImageBytes = defaultMaxImageBytes,
  });

  static const int defaultMaxImageBytes = 10 * 1024 * 1024;
  static const Set<String> _allowedContentTypes = {
    'image/jpeg',
    'image/png',
    'image/webp',
  };
  static const Set<String> _loopbackHosts = {
    '127.0.0.1',
    'localhost',
    '::1',
    '10.0.2.2',
  };

  static bool isTrustedDiagnosisImageUrl(
    String rawUrl, {
    String? baseUrl,
    bool? isReleaseMode,
  }) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return false;

    final apiUri = Uri.tryParse((baseUrl ?? ApiConfig.baseUrl).trim());
    final imageUri = Uri.tryParse(trimmed);
    if (apiUri == null || imageUri == null) return false;
    if (!apiUri.hasScheme || !apiUri.hasAuthority || apiUri.host.isEmpty) {
      return false;
    }
    if (!imageUri.hasScheme || !imageUri.hasAuthority || imageUri.host.isEmpty) {
      return false;
    }

    if (imageUri.userInfo.isNotEmpty ||
        imageUri.hasQuery ||
        imageUri.hasFragment) {
      return false;
    }

    final release = isReleaseMode ?? kReleaseMode;
    final apiScheme = apiUri.scheme.toLowerCase();
    final imageScheme = imageUri.scheme.toLowerCase();
    final apiHost = apiUri.host.toLowerCase();
    final imageHost = imageUri.host.toLowerCase();

    if (release) {
      if (apiScheme != 'https' || imageScheme != 'https') {
        return false;
      }
    } else {
      final isHttpLoopback =
          apiScheme == 'http' && _loopbackHosts.contains(apiHost);
      if (apiScheme != 'https' && !isHttpLoopback) {
        return false;
      }
      if (imageScheme != apiScheme) {
        return false;
      }
    }

    final apiPort = _effectivePort(apiUri);
    final imagePort = _effectivePort(imageUri);
    if (apiPort == null || imagePort == null || apiPort != imagePort) {
      return false;
    }

    if (imageHost != apiHost) {
      return false;
    }

    final basePath = apiUri.path.endsWith('/')
        ? apiUri.path.substring(0, apiUri.path.length - 1)
        : apiUri.path;
    final pattern = RegExp('^${RegExp.escape(basePath)}/diagnosis/[1-9][0-9]*/image\$');

    return pattern.hasMatch(imageUri.path);
  }

  static int? _effectivePort(Uri uri) {
    if (uri.hasPort) return uri.port;
    switch (uri.scheme.toLowerCase()) {
      case 'https':
        return 443;
      case 'http':
        return 80;
      default:
        return null;
    }
  }

  @override
  State<AuthenticatedDiagnosisImage> createState() =>
      _AuthenticatedDiagnosisImageState();
}

class _AuthenticatedDiagnosisImageState
    extends State<AuthenticatedDiagnosisImage> {
  Uint8List? _bytes;
  MemoryImage? _imageProvider;
  Object? _error;
  bool _loading = true;
  int _requestGeneration = 0;

  ValueListenable<int> get _sessionListenable =>
      widget.sessionGeneration ?? SessionScope.generation;

  @override
  void initState() {
    super.initState();
    _sessionListenable.addListener(_onSessionChanged);
    _load();
  }

  @override
  void didUpdateWidget(covariant AuthenticatedDiagnosisImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldListenable = oldWidget.sessionGeneration ?? SessionScope.generation;
    if (!identical(oldListenable, _sessionListenable)) {
      oldListenable.removeListener(_onSessionChanged);
      _sessionListenable.addListener(_onSessionChanged);
    }

    if (oldWidget.imageUrl != widget.imageUrl ||
        oldWidget.baseUrlOverride != widget.baseUrlOverride ||
        oldWidget.isReleaseModeOverride != widget.isReleaseModeOverride ||
        !identical(oldListenable, _sessionListenable)) {
      _evictCurrentImage();
      _load();
    }
  }

  @override
  void dispose() {
    _requestGeneration++;
    _sessionListenable.removeListener(_onSessionChanged);
    _evictCurrentImage();
    super.dispose();
  }

  void _onSessionChanged() {
    _evictCurrentImage();
    if (!mounted) return;
    _load();
  }

  void _evictCurrentImage() {
    final provider = _imageProvider;
    if (provider != null) {
      PaintingBinding.instance.imageCache.evict(provider, includeLive: true);
    }
    _imageProvider = null;
    _bytes = null;
  }

  bool _isCurrentRequest(int requestGen, int sessionGen) {
    return mounted &&
        requestGen == _requestGeneration &&
        sessionGen == _sessionListenable.value;
  }

  Future<void> _load() async {
    final requestGen = ++_requestGeneration;
    final sessionGen = _sessionListenable.value;

    setState(() {
      _loading = true;
      _error = null;
      _evictCurrentImage();
    });

    if (!AuthenticatedDiagnosisImage.isTrustedDiagnosisImageUrl(
      widget.imageUrl,
      baseUrl: widget.baseUrlOverride,
      isReleaseMode: widget.isReleaseModeOverride,
    )) {
      if (!_isCurrentRequest(requestGen, sessionGen)) return;
      setState(() {
        _loading = false;
        _error = StateError('URL gambar diagnosis tidak dipercaya.');
      });
      return;
    }

    final String? rawToken;
    try {
      final loader = widget.tokenLoader ?? TokenStorage.getToken;
      rawToken = await loader();
    } catch (e) {
      if (!_isCurrentRequest(requestGen, sessionGen)) return;
      setState(() {
        _loading = false;
        _error = e;
      });
      return;
    }

    if (!_isCurrentRequest(requestGen, sessionGen)) return;

    final token = rawToken?.trim();
    if (token == null || token.isEmpty) {
      setState(() {
        _loading = false;
        _error = StateError('Token autentikasi tidak tersedia.');
      });
      return;
    }

    final ownsClient = widget.httpClient == null;
    final client = widget.httpClient ?? http.Client();

    try {
      final request = http.Request('GET', Uri.parse(widget.imageUrl.trim()))
        ..followRedirects = false
        ..headers['Accept'] = 'image/*'
        ..headers['Authorization'] = 'Bearer $token';

      final streamed = await client
          .send(request)
          .timeout(ApiConfig.connectionTimeout);

      if (!_isCurrentRequest(requestGen, sessionGen)) return;

      if (streamed.statusCode >= 300 && streamed.statusCode < 400) {
        throw StateError('Redirect tidak diizinkan (${streamed.statusCode}).');
      }

      if (streamed.statusCode != 200) {
        throw StateError('Gagal memuat gambar (HTTP ${streamed.statusCode}).');
      }

      final contentType = (streamed.headers['content-type'] ?? '')
          .split(';')
          .first
          .trim()
          .toLowerCase();
      if (!AuthenticatedDiagnosisImage._allowedContentTypes.contains(
        contentType,
      )) {
        throw StateError('Tipe konten gambar tidak valid.');
      }

      final declaredLength = streamed.contentLength;
      if (declaredLength != null && declaredLength > widget.maxImageBytes) {
        throw StateError('Ukuran gambar melebihi batas maksimum.');
      }

      final builder = BytesBuilder(copy: false);
      await for (final chunk in streamed.stream.timeout(
        ApiConfig.connectionTimeout,
      )) {
        if (!_isCurrentRequest(requestGen, sessionGen)) {
          return;
        }
        if (builder.length + chunk.length > widget.maxImageBytes) {
          throw StateError('Ukuran gambar melebihi batas maksimum.');
        }
        builder.add(chunk);
      }

      if (!_isCurrentRequest(requestGen, sessionGen)) return;

      final bytes = builder.takeBytes();
      if (bytes.isEmpty) {
        throw StateError('Data gambar kosong.');
      }

      setState(() {
        _bytes = bytes;
        _imageProvider = MemoryImage(bytes);
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!_isCurrentRequest(requestGen, sessionGen)) return;
      setState(() {
        _evictCurrentImage();
        _loading = false;
        _error = e;
      });
    } finally {
      if (ownsClient) {
        client.close();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = _imageProvider;
    if (_bytes != null && provider != null) {
      return Image(
        image: provider,
        width: widget.width,
        height: widget.height,
        fit: widget.fit,
        errorBuilder: widget.errorBuilder,
      );
    }

    if (_loading) {
      return SizedBox(
        width: widget.width,
        height: widget.height,
        child: const Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    if (widget.errorBuilder != null) {
      return widget.errorBuilder!(
        context,
        _error ?? StateError('Gambar tidak dapat dimuat.'),
        null,
      );
    }

    return SizedBox(width: widget.width, height: widget.height);
  }
}
