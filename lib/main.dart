import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:dartssh2/dartssh2.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:flutter_v2ray/flutter_v2ray.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:url_launcher/url_launcher.dart';

// ========== VALEURS PAR DÉFAUT KCORP TECH (SSH - PAYLOAD) ==========
const String kDefaultRemark = "KCORP TECH";
const String kDefaultSshHost = "www.peddygist.com";
const int kDefaultSshPort = 80;
const int kDefaultUdpgwPort = 7300;
const String kDefaultSshUser = "kcorp5";
const String kDefaultSshPass = "Aerrty31";
const int kDefaultDays = 5;
const int kDefaultLimit = 1;
const String kDefaultPayload =
    "GET / HTTP/1.1[crlf]FoxNews.com;www.epicgames.com;us.shop.battle.net;unity3d.com;www.icloud.com;www.bing.com;www.samsung.com;store.nintendo.com.br;www.garena.com;n41-06-05.opera-mini.net[crlf]Host: m.batch.com[crlf][crlf]X / HTTP/1.1[crlf]FoxNews.com;www.epicgames.com;us.shop.battle.net;unity3d.com;www.icloud.com;www.bing.com;www.samsung.com;store.nintendo.com.br;www.garena.com;n41-06-05.opera-mini.net[crlf]Host: [host][crlf][crlf]GET /bradel HTTP/1.1[crlf]Host:d1r2a1n5962uuc.cloudfront.net [crlf]Backend: crashlyticsreports-pa.googleapis.com[crlf]Upgrade: websocket[crlf]Connection: Upgrade[crlf]User-agent:[ua][crlf][crlf]";

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

String? _pendingNotifTitle;
String? _pendingNotifBody;

Future<void> _initNotifications() async {
  tz_data.initializeTimeZones();
  try {
    final String timeZoneName = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(timeZoneName));
  } catch (_) {
    tz.setLocalLocation(tz.getLocation('UTC'));
  }

  const AndroidInitializationSettings androidInit =
      AndroidInitializationSettings('@mipmap/ic_launcher');
  const DarwinInitializationSettings iosInit = DarwinInitializationSettings();
  const InitializationSettings initSettings = InitializationSettings(
    android: androidInit,
    iOS: iosInit,
  );

  await flutterLocalNotificationsPlugin.initialize(
    initSettings,
    onDidReceiveNotificationResponse: (NotificationResponse response) async {
      final payload = response.payload;
      if (payload != null && payload.startsWith('http')) {
        final uri = Uri.tryParse(payload);
        if (uri != null) {
          try {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          } catch (_) {
            try {
              await launchUrl(uri, mode: LaunchMode.platformDefault);
            } catch (_) {}
          }
        }
        return;
      }

      if (payload != null && payload.contains('|||')) {
        final parts = payload.split('|||');
        _pendingNotifTitle = parts[0];
        _pendingNotifBody = parts.length > 1 ? parts.sublist(1).join('|||') : '';
      } else if (payload != null && payload.isNotEmpty) {
        _pendingNotifTitle = "XB TUNNEL";
        _pendingNotifBody = payload;
      }

      _showPendingNotificationDialog();
    },
  );

  final androidPlugin = flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  await androidPlugin?.createNotificationChannel(
    const AndroidNotificationChannel(
      'xb_tunnel_channel',
      'XB TUNNEL',
      description: 'Notifications XB TUNNEL (expiration, quota, broadcast)',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
      showBadge: true,
    ),
  );

  await androidPlugin?.requestNotificationsPermission();
}

void _showPendingNotificationDialog() {
  if (_pendingNotifTitle == null && _pendingNotifBody == null) return;

  final title = _pendingNotifTitle ?? "XB TUNNEL";
  final body = _pendingNotifBody ?? "";
  _pendingNotifTitle = null;
  _pendingNotifBody = null;

  Future.delayed(const Duration(milliseconds: 400), () {
    final ctx = navigatorKey.currentContext;
    if (ctx == null) return;

    showDialog(
      context: ctx,
      barrierDismissible: false,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: const Color(0xFF15101A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.notifications_active,
                color: Color(0xFFEC4899), size: 26),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Text(
            body,
            style: const TextStyle(
              color: Color(0xFFF3E8F2),
              fontSize: 15,
              height: 1.45,
            ),
          ),
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(dialogCtx),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEC4899),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                "J'ai lu",
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
              ),
            ),
          ),
        ],
      ),
    );
  });
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  await _initNotifications();
  runApp(const XbTunnelApp());
}

class XbTunnelApp extends StatelessWidget {
  const XbTunnelApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'XB TUNNEL',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFFDF7FA),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFEC4899),
          brightness: Brightness.light,
          primary: const Color(0xFFEC4899),
          secondary: const Color(0xFF10B981),
          surface: Colors.white,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          foregroundColor: Color(0xFF1E1019),
        ),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF1A1221),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          contentTextStyle: const TextStyle(color: Colors.white),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}

/// Génère un ID unique d'installation (format XB-XXXX-XXXX)
String _generateInstallationId() {
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final rnd = Random.secure();
  final part1 = List.generate(4, (_) => chars[rnd.nextInt(chars.length)]).join();
  final part2 = List.generate(4, (_) => chars[rnd.nextInt(chars.length)]).join();
  return 'XB-$part1-$part2';
}

// ========== BOUCLIER ROSE PRO (LOGO WIDGET) ==========
class XbShield extends StatelessWidget {
  final double size;
  final bool isGlowing;
  final bool isConnected;

  const XbShield({
    super.key,
    this.size = 36,
    this.isGlowing = false,
    this.isConnected = false,
  });

  @override
  Widget build(BuildContext context) {
    final glowColor =
        isConnected ? const Color(0xFF10B981) : const Color(0xFFEC4899);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: isGlowing
            ? [
                BoxShadow(
                  color: glowColor.withOpacity(0.45),
                  blurRadius: size * 0.45,
                  spreadRadius: 2,
                )
              ]
            : null,
      ),
      child: Center(
        child: CustomPaint(
          size: Size(size, size),
          painter: _XbShieldPainter(isConnected: isConnected),
        ),
      ),
    );
  }
}

class _XbShieldPainter extends CustomPainter {
  final bool isConnected;
  _XbShieldPainter({this.isConnected = false});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final path = Path();
    path.moveTo(w * 0.5, h * 0.05);
    path.lineTo(w * 0.88, h * 0.22);
    path.cubicTo(w * 0.88, h * 0.62, w * 0.5, h * 0.88, w * 0.5, h * 0.95);
    path.cubicTo(w * 0.5, h * 0.88, w * 0.12, h * 0.62, w * 0.12, h * 0.22);
    path.close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isConnected
            ? const [Color(0xFF34D399), Color(0xFF10B981), Color(0xFF059669)]
            : const [Color(0xFFF472B6), Color(0xFFEC4899), Color(0xFFBE185D)],
      ).createShader(Rect.fromLTWH(0, 0, w, h))
      ..style = PaintingStyle.fill;

    canvas.drawPath(path, fillPaint);

    final borderPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isConnected
            ? const [Color(0xFFA7F3D0), Color(0xFF059669)]
            : const [Color(0xFFFBCFE8), Color(0xFFEC4899)],
      ).createShader(Rect.fromLTWH(0, 0, w, h))
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.065;

    canvas.drawPath(path, borderPaint);

    final emblemPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.08
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final checkPath = Path();
    checkPath.moveTo(w * 0.35, h * 0.50);
    checkPath.lineTo(w * 0.47, h * 0.62);
    checkPath.lineTo(w * 0.68, h * 0.38);

    canvas.drawPath(checkPath, emblemPaint);
  }

  @override
  bool shouldRepaint(covariant _XbShieldPainter oldDelegate) =>
      oldDelegate.isConnected != isConnected;
}

// ========== LECTEUR SOCKET MONO-ÉCOUTE (SAFE POUR HANDSHAKE TCP) ==========
class _SocketStreamReader {
  final Socket socket;
  final List<int> _buffer = [];
  Completer<void>? _notify;
  bool _done = false;
  StreamSubscription<Uint8List>? _sub;

  _SocketStreamReader(this.socket) {
    _sub = socket.listen(
      (Uint8List chunk) {
        _buffer.addAll(chunk);
        _wake();
      },
      onError: (_) {
        _done = true;
        _wake();
      },
      onDone: () {
        _done = true;
        _wake();
      },
      cancelOnError: true,
    );
  }

  void _wake() {
    final c = _notify;
    _notify = null;
    if (c != null && !c.isCompleted) c.complete();
  }

  Future<bool> waitForData({Duration timeout = const Duration(seconds: 12)}) async {
    if (_buffer.isNotEmpty) return true;
    if (_done) return false;
    final c = Completer<void>();
    _notify = c;
    try {
      await c.future.timeout(timeout);
    } catch (_) {
      return _buffer.isNotEmpty;
    }
    return _buffer.isNotEmpty;
  }

  List<int> get buffer => _buffer;
  bool get isDone => _done;

  Future<Uint8List?> readExact(int count,
      {Duration timeout = const Duration(seconds: 10)}) async {
    final deadline = DateTime.now().add(timeout);
    while (_buffer.length < count) {
      if (_done) return null;
      final remaining = deadline.difference(DateTime.now());
      if (remaining.isNegative) return null;
      final got = await waitForData(timeout: remaining);
      if (!got && _buffer.length < count) return null;
    }
    final out = Uint8List.fromList(_buffer.sublist(0, count));
    _buffer.removeRange(0, count);
    return out;
  }

  Uint8List takeAllBuffered() {
    final out = Uint8List.fromList(_buffer);
    _buffer.clear();
    return out;
  }

  void attachPipeToSink(dynamic sink, VoidCallback onClosed) {
    if (_buffer.isNotEmpty) {
      try {
        sink.add(takeAllBuffered());
      } catch (_) {
        onClosed();
        return;
      }
    }
    if (_done) {
      onClosed();
      return;
    }
    _sub?.onData((Uint8List data) {
      try {
        sink.add(data);
      } catch (_) {
        onClosed();
      }
    });
    _sub?.onError((_) => onClosed());
    _sub?.onDone(onClosed);
  }

  Future<void> close() async {
    await _sub?.cancel();
    try {
      socket.destroy();
    } catch (_) {}
  }
}

// ========== MOTEUR RÉEL DARK TUNNEL (SSH + HTTP PAYLOAD + SOCKS5 + UDPGW + DNS) ==========
class SshPayloadTunnelService {
  SshPayloadTunnelService._();
  static final SshPayloadTunnelService instance = SshPayloadTunnelService._();

  ServerSocket? _bridgeServer;
  ServerSocket? _socksServer;
  SSHSocket? _sshSocket;
  SSHClient? _sshClient;
  int? localSocksPort;
  bool _loggedUdpFallback = false;

  bool get isRunning => _sshClient != null && localSocksPort != null;

  /// Remplace les macros Dark Tunnel / HTTP Injector ([host], [crlf], [ua], [ssh], ...)
  static List<String> expandPayloadSegments({
    required String rawPayload,
    required String sshHost,
    required int sshPort,
  }) {
    final expanded = rawPayload
        .replaceAll('[host_port]', '$sshHost:$sshPort')
        .replaceAll('[Host_Port]', '$sshHost:$sshPort')
        .replaceAll('[ssh]', '$sshHost:$sshPort')
        .replaceAll('[SSH]', '$sshHost:$sshPort')
        .replaceAll('[host]', sshHost)
        .replaceAll('[Host]', sshHost)
        .replaceAll('[port]', sshPort.toString())
        .replaceAll('[Port]', sshPort.toString())
        .replaceAll('[protocol]', 'HTTP/1.1')
        .replaceAll('[method]', 'GET')
        .replaceAll('[netdata]', 'GET / HTTP/1.1')
        .replaceAll('[raw]', 'GET / HTTP/1.1')
        .replaceAll('[real_raw]', 'GET / HTTP/1.1')
        .replaceAll(
            '[ua]', 'Mozilla/5.0 (Linux; Android 13; Mobile) AppleWebKit/537.36')
        .replaceAll('[crlf]', '\r\n')
        .replaceAll('[CRLF]', '\r\n')
        .replaceAll('[lf]', '\n')
        .replaceAll('[LF]', '\n')
        .replaceAll('[cr]', '\r')
        .replaceAll('[CR]', '\r');

    return expanded
        .split(RegExp(r'\[(?:split|delay_split)\]', caseSensitive: false))
        .where((s) => s.isNotEmpty)
        .toList();
  }

  Future<int> start({
    required String sshHost,
    required int sshPort,
    required int udpgwPort,
    required String sshUser,
    required String sshPass,
    required String payload,
    required Function(String) onLog,
  }) async {
    await stop();
    _loggedUdpFallback = false;

    // 1. Démarrer le pont TCP local qui injecte le Payload HTTP/WS avant le handshake SSH
    _bridgeServer = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final bridgePort = _bridgeServer!.port;
    onLog("Dark Tunnel : $sshHost:$sshPort@$sshUser:$sshPass");
    onLog("Pont HTTP-Payload prêt sur 127.0.0.1:$bridgePort");

    _bridgeServer!.listen((Socket localClient) {
      _handleBridgeConnection(
        localClient: localClient,
        sshHost: sshHost,
        sshPort: sshPort,
        rawPayload: payload,
        onLog: onLog,
      );
    });

    // 2. Connecter dartssh2 via notre pont local (qui ouvre la socket vers sshHost:sshPort)
    onLog("Connexion SSH -> $sshHost:$sshPort@$sshUser...");
    _sshSocket = await SSHSocket.connect(
      '127.0.0.1',
      bridgePort,
      timeout: const Duration(seconds: 20),
    );

    _sshClient = SSHClient(
      _sshSocket!,
      username: sshUser,
      onPasswordRequest: () => sshPass,
      keepAliveInterval: const Duration(seconds: 25),
    );

    await _sshClient!.authenticated.timeout(
      const Duration(seconds: 20),
      onTimeout: () {
        throw TimeoutException("Délai d'authentification SSH dépassé");
      },
    );
    onLog("Authentification SSH réussie ($sshHost:$sshPort@$sshUser) ✓");

    // 3. Ouvrir le serveur SOCKS5 local pour le TUN VPN + relais BadVPN UDPGW & DNS-over-TCP
    _socksServer = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    localSocksPort = _socksServer!.port;
    onLog(
        "Proxy SOCKS5 actif sur 127.0.0.1:$localSocksPort (UDPGW:${udpgwPort > 0 ? udpgwPort : 'DNS-TCP'})");

    _socksServer!.listen((Socket client) {
      _handleSocks5Client(client, udpgwPort, onLog);
    });

    return localSocksPort!;
  }

  /// Vérifie en arrière-plan que le tunnel SSH forwarde bien du trafic Internet réel
  Future<void> verifyInternetReachability(Function(String) onLog) async {
    final ssh = _sshClient;
    if (ssh == null) return;
    try {
      // Requête DNS minimale (A pour google.com) via TCP 53 à travers le tunnel SSH
      final query = _buildMinimalDnsQuery('google.com');
      final resp = await _queryDnsOverTcpViaSsh(
        ssh: ssh,
        dnsQuery: query,
        serverIp: '1.1.1.1',
        timeout: const Duration(seconds: 4),
      );
      if (resp != null && resp.length >= 12) {
        onLog("Trafic Internet vérifié via tunnel SSH (DNS OK) ✓");
      } else {
        onLog("Tunnel SSH ouvert (relais actif)");
      }
    } catch (_) {
      // Non-bloquant : certains serveurs bloquent 1.1.1.1:53 TCP et utilisent uniquement UDPGW/SNI
    }
  }

  Future<void> _handleBridgeConnection({
    required Socket localClient,
    required String sshHost,
    required int sshPort,
    required String rawPayload,
    required Function(String) onLog,
  }) async {
    Socket? remoteSocket;
    _SocketStreamReader? remoteReader;
    bool closed = false;

    void closeAll() {
      if (closed) return;
      closed = true;
      try {
        localClient.destroy();
      } catch (_) {}
      try {
        remoteReader?.close();
      } catch (_) {}
      try {
        remoteSocket?.destroy();
      } catch (_) {}
    }

    try {
      try {
        localClient.setOption(SocketOption.tcpNoDelay, true);
      } catch (_) {}

      remoteSocket = await Socket.connect(
        sshHost,
        sshPort,
        timeout: const Duration(seconds: 12),
      );
      try {
        remoteSocket.setOption(SocketOption.tcpNoDelay, true);
      } catch (_) {}
      remoteReader = _SocketStreamReader(remoteSocket);

      // Envoi du Payload HTTP/WebSocket si défini
      final segments = expandPayloadSegments(
        rawPayload: rawPayload,
        sshHost: sshHost,
        sshPort: sshPort,
      );

      if (segments.isNotEmpty) {
        onLog("Injection Payload Dark Tunnel (${segments.length} bloc(s))...");
        int expectedResponses = 0;
        for (int i = 0; i < segments.length; i++) {
          expectedResponses += RegExp(r'\r\n\r\n').allMatches(segments[i]).length;
          remoteSocket.add(utf8.encode(segments[i]));
          await remoteSocket.flush();
          if (i < segments.length - 1) {
            await Future.delayed(const Duration(milliseconds: 120));
          }
        }
        if (expectedResponses < 1) expectedResponses = 1;

        // Consommer proprement les réponses HTTP intermédiaires (ex: 400/403/200) jusqu'à 101 Switching Protocols ou SSH-2.0-
        final deadline = DateTime.now().add(const Duration(seconds: 12));
        bool upgraded = false;
        int responsesSeen = 0;
        while (!upgraded && DateTime.now().isBefore(deadline)) {
          if (remoteReader.buffer.isEmpty) {
            final got = await remoteReader.waitForData(
              timeout: Duration(
                milliseconds: responsesSeen < expectedResponses ? 2500 : 450,
              ),
            );
            if (!got) break;
          }

          final buf = remoteReader.buffer;

          // 1. Détection directe de la bannière SSH-2.0- n'importe où dans le flux
          final sshIdx = _indexOfAscii(buf, 'SSH-2.0-');
          if (sshIdx != -1) {
            if (sshIdx > 0) {
              final pre = latin1.decode(buf.sublist(0, sshIdx));
              final preMatches =
                  RegExp(r'HTTP/\d\.\d\s+\d+[^\r\n]*').allMatches(pre).toList();
              if (preMatches.isNotEmpty) {
                onLog("Réponse Proxy : ${preMatches.last.group(0)!.trim()}");
              }
              buf.removeRange(0, sshIdx);
            }
            upgraded = true;
            break;
          }

          // Resynchroniser si du HTML/bruit précède le prochain bloc HTTP/1.
          final firstHttpIdx = _indexOfAscii(buf, 'HTTP/1.');
          if (firstHttpIdx > 0) {
            buf.removeRange(0, firstHttpIdx);
          }

          // 2. Chercher fin d'en-tête HTTP \r\n\r\n uniquement si un en-tête HTTP est en tête
          final startsWithHttp = buf.length >= 5 &&
              latin1.decode(buf.sublist(0, 5)).toUpperCase() == 'HTTP/';
          final headerEnd = startsWithHttp ? _indexOfCrlfCrlf(buf) : -1;
          if (headerEnd != -1) {
            final headerBytes = buf.sublist(0, headerEnd);
            final headerStr = latin1.decode(headerBytes);
            final httpMatches = RegExp(r'HTTP/\d\.\d\s+(\d{3})[^\r\n]*')
                .allMatches(headerStr)
                .toList();
            final httpMatch = httpMatches.isNotEmpty ? httpMatches.last : null;
            final statusLine = httpMatch?.group(0)?.trim() ??
                headerStr.split('\r\n').first.trim();
            final statusCode = httpMatch?.group(1) ?? '';

            responsesSeen++;
            if (statusLine.isNotEmpty) {
              onLog("Réponse Proxy ($responsesSeen) : $statusLine");
            }
            buf.removeRange(0, headerEnd + 4);

            if (statusCode == '101' ||
                statusLine.toLowerCase().contains('switching protocols') ||
                statusLine.toLowerCase().contains('connection established')) {
              upgraded = true;
              break;
            }

            // Sauter un éventuel corps HTTP (Content-Length ou Chunked) avant la réponse suivante du pipeline
            int contentLen = 0;
            bool isChunked = false;
            for (final line in headerStr.split('\r\n')) {
              final lower = line.toLowerCase();
              if (lower.startsWith('content-length:')) {
                contentLen =
                    int.tryParse(line.substring('content-length:'.length).trim()) ??
                        0;
              } else if (lower.contains('transfer-encoding:') &&
                  lower.contains('chunked')) {
                isChunked = true;
              }
            }

            if (contentLen > 0 && contentLen <= 65536) {
              while (buf.length < contentLen && DateTime.now().isBefore(deadline)) {
                final gotBody = await remoteReader.waitForData(
                  timeout: const Duration(milliseconds: 1200),
                );
                if (!gotBody) break;
              }
              final toRemove =
                  buf.length >= contentLen ? contentLen : buf.length;
              buf.removeRange(0, toRemove);
            } else if (isChunked) {
              final endChunkDeadline = DateTime.now().add(const Duration(seconds: 2));
              while (DateTime.now().isBefore(endChunkDeadline)) {
                final nextHttp = _indexOfAscii(buf, 'HTTP/1.');
                if (nextHttp != -1) {
                  buf.removeRange(0, nextHttp);
                  break;
                }
                final chunkEnd = _indexOfAscii(buf, '0\r\n\r\n');
                if (chunkEnd != -1) {
                  buf.removeRange(0, chunkEnd + 5);
                  break;
                }
                final gotMore = await remoteReader.waitForData(
                  timeout: const Duration(milliseconds: 300),
                );
                if (!gotMore) break;
              }
            } else {
              // Si une page HTML d'erreur précède la prochaine réponse HTTP/1., resynchroniser
              final nextHttp = _indexOfAscii(buf, 'HTTP/1.');
              if (nextHttp > 0) {
                buf.removeRange(0, nextHttp);
              }
            }

            if (responsesSeen >= expectedResponses && buf.isEmpty) {
              await remoteReader.waitForData(
                timeout: const Duration(milliseconds: 250),
              );
              if (remoteReader.buffer.isEmpty) {
                upgraded = true;
                break;
              }
            }
          } else {
            final gotMore = await remoteReader.waitForData(
              timeout: const Duration(milliseconds: 600),
            );
            if (!gotMore) {
              upgraded = true;
              break;
            }
          }
        }
      }

      // Flux bidirectionnel transparent vers SSHSocket
      remoteReader.attachPipeToSink(localClient, closeAll);
      localClient.listen(
        (Uint8List data) {
          try {
            remoteSocket?.add(data);
          } catch (_) {
            closeAll();
          }
        },
        onError: (_) => closeAll(),
        onDone: closeAll,
        cancelOnError: true,
      );
    } catch (e) {
      onLog("Erreur pont HTTP-Payload : $e");
      closeAll();
    }
  }

  static int _indexOfCrlfCrlf(List<int> data) {
    for (int i = 0; i <= data.length - 4; i++) {
      if (data[i] == 13 &&
          data[i + 1] == 10 &&
          data[i + 2] == 13 &&
          data[i + 3] == 10) {
        return i;
      }
    }
    return -1;
  }

  static int _indexOfAscii(List<int> data, String pattern) {
    final pat = ascii.encode(pattern);
    if (pat.isEmpty || data.length < pat.length) return -1;
    for (int i = 0; i <= data.length - pat.length; i++) {
      bool match = true;
      for (int j = 0; j < pat.length; j++) {
        if (data[i + j] != pat[j]) {
          match = false;
          break;
        }
      }
      if (match) return i;
    }
    return -1;
  }

  Future<void> _handleSocks5Client(
      Socket client, int udpgwPort, Function(String) onLog) async {
    try {
      client.setOption(SocketOption.tcpNoDelay, true);
    } catch (_) {}

    final reader = _SocketStreamReader(client);
    SSHForwardChannel? sshChannel;
    RawDatagramSocket? udpSocket;
    SSHForwardChannel? udpgwChannel;
    bool closed = false;

    void closeAll() {
      if (closed) return;
      closed = true;
      reader.close();
      try {
        sshChannel?.close();
      } catch (_) {}
      try {
        udpgwChannel?.close();
      } catch (_) {}
      try {
        udpSocket?.close();
      } catch (_) {}
    }

    try {
      // 1. SOCKS5 Greeting: [VER, NMETHODS]
      final greet = await reader.readExact(2);
      if (greet == null || greet[0] != 0x05) {
        closeAll();
        return;
      }
      final nMethods = greet[1];
      if (nMethods > 0) {
        final methods = await reader.readExact(nMethods);
        if (methods == null) {
          closeAll();
          return;
        }
      }
      client.add(Uint8List.fromList([0x05, 0x00]));

      // 2. SOCKS5 Request: [VER, CMD, RSV, ATYP]
      final req = await reader.readExact(4);
      if (req == null || req[0] != 0x05) {
        closeAll();
        return;
      }
      final cmd = req[1];
      final atyp = req[3];

      String destHost = '';
      if (atyp == 0x01) {
        final ipBytes = await reader.readExact(4);
        if (ipBytes == null) {
          closeAll();
          return;
        }
        destHost = ipBytes.join('.');
      } else if (atyp == 0x03) {
        final lenByte = await reader.readExact(1);
        if (lenByte == null) {
          closeAll();
          return;
        }
        final domainBytes = await reader.readExact(lenByte[0]);
        if (domainBytes == null) {
          closeAll();
          return;
        }
        destHost = utf8.decode(domainBytes, allowMalformed: true);
      } else if (atyp == 0x04) {
        final ip6Bytes = await reader.readExact(16);
        if (ip6Bytes == null) {
          closeAll();
          return;
        }
        destHost = InternetAddress.fromRawAddress(ip6Bytes).address;
      } else {
        closeAll();
        return;
      }

      final portBytes = await reader.readExact(2);
      if (portBytes == null) {
        closeAll();
        return;
      }
      final destPort = (portBytes[0] << 8) | portBytes[1];

      final ssh = _sshClient;
      if (ssh == null) {
        closeAll();
        return;
      }

      if (cmd == 0x01) {
        // TCP CONNECT via SSH direct-tcpip
        try {
          sshChannel = await ssh
              .forwardLocal(destHost, destPort)
              .timeout(const Duration(seconds: 12));
        } catch (_) {
          try {
            client.add(
                Uint8List.fromList([0x05, 0x05, 0x00, 0x01, 0, 0, 0, 0, 0, 0]));
          } catch (_) {}
          closeAll();
          return;
        }

        client.add(
            Uint8List.fromList([0x05, 0x00, 0x00, 0x01, 0, 0, 0, 0, 0, 0]));

        reader.attachPipeToSink(sshChannel.sink, closeAll);
        sshChannel.stream.listen(
          (Uint8List data) {
            try {
              client.add(data);
            } catch (_) {
              closeAll();
            }
          },
          onError: (_) => closeAll(),
          onDone: closeAll,
          cancelOnError: true,
        );
      } else if (cmd == 0x03) {
        // UDP ASSOCIATE -> BadVPN udpgw sur le serveur SSH + Fallback DNS-over-TCP automatique
        udpSocket = await RawDatagramSocket.bind(InternetAddress.loopbackIPv4, 0);
        final uPort = udpSocket.port;
        client.add(Uint8List.fromList([
          0x05,
          0x00,
          0x00,
          0x01,
          127,
          0,
          0,
          1,
          (uPort >> 8) & 0xFF,
          uPort & 0xFF,
        ]));

        if (udpgwPort > 0) {
          try {
            udpgwChannel = await ssh
                .forwardLocal('127.0.0.1', udpgwPort)
                .timeout(const Duration(seconds: 6));
          } catch (_) {
            udpgwChannel = null;
            if (!_loggedUdpFallback) {
              _loggedUdpFallback = true;
              onLog(
                  "UDPGW:$udpgwPort indisponible -> relais DNS-over-TCP SSH activé ✓");
            }
          }
        }

        _bridgeUdpAssociateWithUdgpw(
          ssh: ssh,
          udpSocket: udpSocket,
          udpgwChannel: udpgwChannel,
          onClosed: closeAll,
        );
        // Maintenir le contrôle TCP ouvert jusqu'à fermeture du client SOCKS5
        reader.attachPipeToSink(_NullStreamSink(), closeAll);
      } else {
        client.add(
            Uint8List.fromList([0x05, 0x07, 0x00, 0x01, 0, 0, 0, 0, 0, 0]));
        closeAll();
      }
    } catch (_) {
      closeAll();
    }
  }

  static bool _isVirtualOrPrivateDnsIpv4(List<int> ip) {
    if (ip.length != 4) return false;
    final a = ip[0];
    final b = ip[1];
    if (a == 26 && b == 26) return true; // tun2socks / flutter_v2ray TUN gateway
    if (a == 10 || a == 127 || a == 0) return true;
    if (a == 192 && b == 168) return true;
    if (a == 172 && b >= 16 && b <= 31) return true;
    if (a == 169 && b == 254) return true;
    return false;
  }

  static Uint8List _buildMinimalDnsQuery(String domain) {
    final out = BytesBuilder();
    // Transaction ID, standard query RD=1, QDCOUNT=1
    out.add([0xAB, 0xCD, 0x01, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00]);
    for (final label in domain.split('.')) {
      final bytes = ascii.encode(label);
      out.addByte(bytes.length);
      out.add(bytes);
    }
    out.add([0x00, 0x00, 0x01, 0x00, 0x01]); // QTYPE=A, QCLASS=IN
    return out.toBytes();
  }

  static Future<Uint8List?> _queryDnsOverTcpViaSsh({
    required SSHClient ssh,
    required Uint8List dnsQuery,
    required String serverIp,
    Duration timeout = const Duration(seconds: 5),
  }) async {
    SSHForwardChannel? ch;
    try {
      ch = await ssh.forwardLocal(serverIp, 53).timeout(timeout);
      final framed = BytesBuilder()
        ..addByte((dnsQuery.length >> 8) & 0xFF)
        ..addByte(dnsQuery.length & 0xFF)
        ..add(dnsQuery);
      ch.sink.add(framed.toBytes());

      final buf = <int>[];
      int? expectedLen;
      final completer = Completer<Uint8List?>();
      final timer = Timer(timeout, () {
        if (!completer.isCompleted) completer.complete(null);
      });

      late StreamSubscription<Uint8List> sub;
      sub = ch.stream.listen(
        (chunk) {
          buf.addAll(chunk);
          if (expectedLen == null && buf.length >= 2) {
            expectedLen = (buf[0] << 8) | buf[1];
          }
          if (expectedLen != null && buf.length >= 2 + expectedLen!) {
            timer.cancel();
            sub.cancel();
            if (!completer.isCompleted) {
              completer.complete(
                  Uint8List.fromList(buf.sublist(2, 2 + expectedLen!)));
            }
          }
        },
        onError: (_) {
          timer.cancel();
          if (!completer.isCompleted) completer.complete(null);
        },
        onDone: () {
          timer.cancel();
          if (!completer.isCompleted) completer.complete(null);
        },
      );

      final res = await completer.future;
      await sub.cancel();
      return res;
    } catch (_) {
      return null;
    } finally {
      try {
        ch?.close();
      } catch (_) {}
    }
  }

  /// Relais UDP SOCKS5 <-> BadVPN udpgw (flags corrigés: 0x00/0x08, jamais 0x01 KEEPALIVE) + secours DNS-over-TCP
  void _bridgeUdpAssociateWithUdgpw({
    required SSHClient ssh,
    required RawDatagramSocket udpSocket,
    required SSHForwardChannel? udpgwChannel,
    required VoidCallback onClosed,
  }) {
    InternetAddress? lastPeerAddr;
    int? lastPeerPort;
    final List<int> gwBuf = [];
    final Map<String, int> destToConId = {};
    final Map<int, ({int atyp, List<int> origAddr, List<int> portBytes})>
        conIdMeta = {};
    final Set<int> answeredConIds = {};
    int nextConId = 1;
    bool gwOpen = udpgwChannel != null;

    Future<void> sendDnsFallback({
      required InternetAddress peerAddr,
      required int peerPort,
      required int origAtyp,
      required List<int> origAddr,
      required List<int> portBytes,
      required List<int> upstreamIp,
      required Uint8List queryPayload,
    }) async {
      final serverIp = upstreamIp.length == 4 ? upstreamIp.join('.') : '1.1.1.1';
      Uint8List? resp = await _queryDnsOverTcpViaSsh(
        ssh: ssh,
        dnsQuery: queryPayload,
        serverIp: serverIp,
      );
      if (resp == null && serverIp != '8.8.8.8') {
        resp = await _queryDnsOverTcpViaSsh(
          ssh: ssh,
          dnsQuery: queryPayload,
          serverIp: '8.8.8.8',
        );
      }
      if (resp == null) return;
      final socksUdp = BytesBuilder()
        ..add([0x00, 0x00, 0x00])
        ..addByte(origAtyp)
        ..add(origAddr)
        ..add(portBytes)
        ..add(resp);
      try {
        udpSocket.send(socksUdp.toBytes(), peerAddr, peerPort);
      } catch (_) {}
    }

    udpSocket.listen(
      (RawSocketEvent event) {
        if (event == RawSocketEvent.read) {
          final dg = udpSocket.receive();
          if (dg == null || dg.data.length < 10) return;
          lastPeerAddr = dg.address;
          lastPeerPort = dg.port;

          // Parse SOCKS5 UDP header: [RSV(2), FRAG(1), ATYP(1), ADDR, PORT(2), PAYLOAD]
          final d = dg.data;
          if (d[2] != 0) return;
          final atyp = d[3];
          int offset = 4;
          bool isIpv6 = false;
          List<int> origAddrBytes = [];
          List<int> sendAddrBytes = [];

          if (atyp == 0x01 && d.length >= offset + 4 + 2) {
            origAddrBytes = d.sublist(offset, offset + 4);
            sendAddrBytes = List<int>.from(origAddrBytes);
            offset += 4;
          } else if (atyp == 0x04 && d.length >= offset + 16 + 2) {
            isIpv6 = true;
            origAddrBytes = d.sublist(offset, offset + 16);
            sendAddrBytes = List<int>.from(origAddrBytes);
            offset += 16;
          } else if (atyp == 0x03 && d.length >= offset + 1 + 2) {
            final dLen = d[offset];
            offset += 1;
            if (d.length < offset + dLen + 2) return;
            final domain = utf8.decode(
                d.sublist(offset, offset + dLen), allowMalformed: true);
            origAddrBytes = [dLen, ...d.sublist(offset, offset + dLen)];
            offset += dLen;
            final parsedIp = InternetAddress.tryParse(domain);
            if (parsedIp != null) {
              sendAddrBytes = parsedIp.rawAddress;
              isIpv6 = parsedIp.type == InternetAddressType.IPv6;
            } else {
              // Domaine non résolu en UDP : si DNS (port 53), utiliser 1.1.1.1
              sendAddrBytes = [1, 1, 1, 1];
            }
          } else {
            return;
          }

          final targetPortBytes = d.sublist(offset, offset + 2);
          final targetPort = (targetPortBytes[0] << 8) | targetPortBytes[1];
          offset += 2;
          final payload = Uint8List.fromList(d.sublist(offset));

          // Si requête DNS vers une IP TUN virtuelle/privée (ex: 26.26.26.2), router vers 1.1.1.1
          if (targetPort == 53 &&
              !isIpv6 &&
              _isVirtualOrPrivateDnsIpv4(sendAddrBytes)) {
            sendAddrBytes = [1, 1, 1, 1];
          }

          if (!gwOpen || udpgwChannel == null) {
            if (targetPort == 53 && lastPeerAddr != null && lastPeerPort != null) {
              sendDnsFallback(
                peerAddr: lastPeerAddr!,
                peerPort: lastPeerPort!,
                origAtyp: atyp,
                origAddr: origAddrBytes,
                portBytes: targetPortBytes,
                upstreamIp: sendAddrBytes,
                queryPayload: payload,
              );
            }
            return;
          }

          final flowKey =
              '${isIpv6 ? '6' : '4'}:${sendAddrBytes.join('.')}:$targetPort';
          final conId = destToConId.putIfAbsent(flowKey, () {
            final id = nextConId;
            nextConId = nextConId >= 65000 ? 1 : nextConId + 1;
            return id;
          });
          conIdMeta[conId] = (
            atyp: atyp,
            origAddr: origAddrBytes,
            portBytes: targetPortBytes,
          );

          // IMPORTANT BadVPN udpgw_proto.h :
          // 0x01 = KEEPALIVE (ignoré par le serveur !), 0x02 = REBIND, 0x04 = DNS, 0x08 = IPV6
          final int gwFlags = isIpv6 ? 0x08 : 0x00;

          // Format paquet BadVPN udpgw: [uint16 len LE][uint8 flags][uint16 conid LE][addr][port][payload]
          final inner = BytesBuilder()
            ..addByte(gwFlags)
            ..addByte(conId & 0xFF)
            ..addByte((conId >> 8) & 0xFF)
            ..add(sendAddrBytes)
            ..add(targetPortBytes)
            ..add(payload);
          final body = inner.toBytes();
          final pkt = BytesBuilder()
            ..addByte(body.length & 0xFF)
            ..addByte((body.length >> 8) & 0xFF)
            ..add(body);
          try {
            udpgwChannel.sink.add(pkt.toBytes());
          } catch (_) {
            gwOpen = false;
          }

          // Secours automatique si udpgw ne répond pas aux paquets DNS en 900ms
          if (targetPort == 53 &&
              !answeredConIds.contains(conId) &&
              lastPeerAddr != null &&
              lastPeerPort != null) {
            final pAddr = lastPeerAddr!;
            final pPort = lastPeerPort!;
            Future.delayed(const Duration(milliseconds: 900), () {
              if (!answeredConIds.contains(conId)) {
                sendDnsFallback(
                  peerAddr: pAddr,
                  peerPort: pPort,
                  origAtyp: atyp,
                  origAddr: origAddrBytes,
                  portBytes: targetPortBytes,
                  upstreamIp: sendAddrBytes,
                  queryPayload: payload,
                );
              }
            });
          }
        }
      },
      onError: (_) => onClosed(),
      onDone: onClosed,
    );

    udpgwChannel?.stream.listen(
      (Uint8List chunk) {
        gwBuf.addAll(chunk);
        while (gwBuf.length >= 2) {
          final len = gwBuf[0] | (gwBuf[1] << 8);
          if (gwBuf.length < 2 + len) break;
          final body = gwBuf.sublist(2, 2 + len);
          gwBuf.removeRange(0, 2 + len);

          if (body.length < 9 || lastPeerAddr == null || lastPeerPort == null) {
            continue;
          }
          final flags = body[0];
          final conId = body[1] | (body[2] << 8);
          answeredConIds.add(conId);

          final isIpv6 = (flags & 0x08) != 0;
          final addrLen = isIpv6 ? 16 : 4;
          if (body.length < 3 + addrLen + 2) continue;

          final meta = conIdMeta[conId];
          final outAtyp = meta?.atyp ?? (isIpv6 ? 0x04 : 0x01);
          final addr = meta?.origAddr ?? body.sublist(3, 3 + addrLen);
          final port = meta?.portBytes ??
              body.sublist(3 + addrLen, 3 + addrLen + 2);
          final payload = body.sublist(3 + addrLen + 2);

          final socksUdp = BytesBuilder()
            ..add([0x00, 0x00, 0x00])
            ..addByte(outAtyp)
            ..add(addr)
            ..add(port)
            ..add(payload);

          try {
            udpSocket.send(socksUdp.toBytes(), lastPeerAddr!, lastPeerPort!);
          } catch (_) {}
        }
      },
      onError: (_) {
        gwOpen = false;
      },
      onDone: () {
        gwOpen = false;
      },
    );
  }

  /// Génère la config Xray qui route tout le trafic TCP + UDP (y compris DNS) vers le SOCKS5 SSH Dark Tunnel
  String buildXraySshBridgeConfig(int socksPort) {
    // stats + policy + tag "proxy" sont indispensables pour que flutter_v2ray
    // remonte correctement upload / download / vitesses live.
    // Le tag "proxy" est celui que la plupart des builds natifs interrogent
    // (queryStats / queryAllOutboundTrafficStats).
    final configMap = {
      "log": {"loglevel": "warning"},
      "stats": {},
      "policy": {
        "levels": {
          "0": {
            "statsUserUplink": true,
            "statsUserDownlink": true,
          }
        },
        "system": {
          "statsInboundUplink": true,
          "statsInboundDownlink": true,
          "statsOutboundUplink": true,
          "statsOutboundDownlink": true,
        }
      },
      "dns": {
        "servers": ["1.1.1.1", "8.8.8.8"]
      },
      "inbounds": [
        {
          "tag": "socks-in",
          "port": 10808,
          "listen": "127.0.0.1",
          "protocol": "socks",
          "sniffing": {
            "enabled": true,
            "destOverride": ["http", "tls"]
          },
          "settings": {
            "auth": "noauth",
            "udp": true,
            "ip": "127.0.0.1"
          }
        },
        {
          "tag": "http-hotspot",
          "port": 10809,
          "listen": "127.0.0.1",
          "protocol": "http",
          "settings": {"allowTransparent": false}
        }
      ],
      "outbounds": [
        {
          "tag": "proxy",
          "protocol": "socks",
          "settings": {
            "servers": [
              {"address": "127.0.0.1", "port": socksPort}
            ]
          }
        },
        {
          "tag": "direct",
          "protocol": "freedom",
          "settings": {}
        },
        {
          "tag": "block",
          "protocol": "blackhole",
          "settings": {}
        }
      ],
      "routing": {
        "domainStrategy": "AsIs",
        "rules": [
          {
            "type": "field",
            "network": "tcp,udp",
            "outboundTag": "proxy"
          }
        ]
      }
    };
    return jsonEncode(configMap);
  }

  Future<void> stop() async {
    localSocksPort = null;
    try {
      _sshClient?.close();
    } catch (_) {}
    _sshClient = null;
    try {
      await _sshSocket?.close();
    } catch (_) {}
    _sshSocket = null;
    try {
      await _socksServer?.close();
    } catch (_) {}
    _socksServer = null;
    try {
      await _bridgeServer?.close();
    } catch (_) {}
    _bridgeServer = null;
  }
}

class _NullStreamSink implements StreamSink<List<int>> {
  @override
  void add(List<int> event) {}
  @override
  void addError(Object error, [StackTrace? stackTrace]) {}
  @override
  Future addStream(Stream<List<int>> stream) async {
    await stream.drain<void>();
  }

  @override
  Future close() async {}
  @override
  Future get done => Future.value();
}

// ========== HOME SCREEN ==========
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  late FlutterV2ray v2ray;
  late AnimationController _pulseController;
  late AnimationController _rotateController;

  String statut = "DÉCONNECTÉ";
  bool estConnecte = false;
  bool enCours = false;
  static const String modeSelectionne = "VPN Auto-Config";
  bool isLocked = true;

  DateTime? connectedAt;
  String connectionTime = "00:00";

  // Paramètres SSH - Payload (reçus uniquement depuis le Panel Admin, jamais saisis manuellement)
  String sshRemark = "";
  String sshHost = "";
  int sshPort = kDefaultSshPort;
  int udpgwPort = kDefaultUdpgwPort;
  String sshUser = "";
  String sshPass = "";
  String sshPayload = "";
  int sshLimit = kDefaultLimit;

  DateTime? lockedExpireDate;
  String profileName = "";
  bool hasConfig = false;
  int serverRevision = 0;
  String? lastServerNotice;

  String installationId = "";
  final List<String> logs = [];
  List<String> blockedApps = [];

  List<double> uploadPoints = [];
  List<double> downloadPoints = [];
  static const int maxGraphPoints = 60;
  int uploadTotal = 0;
  int downloadTotal = 0;
  double currentUpSpeed = 0;
  double currentDownSpeed = 0;
  int lastUpSession = 0;
  int lastDownSession = 0;

  String? usageKey;
  int? dataQuotaBytes; // null ou <= 0 = Datos: Ilimitado
  int consumedBytes = 0;
  bool get isQuotaExhausted =>
      dataQuotaBytes != null && dataQuotaBytes! > 0 && consumedBytes >= dataQuotaBytes!;

  String userName = "";
  bool hasUserName = false;
  String lastBroadcastId = "";
  bool hasShown200MoAlert = false;
  int lastNotified100MbThreshold = 0;
  Timer? _clockTimer;
  Timer? _broadcastPollTimer;
  Timer? _panelSyncTimer;
  Timer? _trafficUiTimer;
  bool _isPanelSuspended = false;
  bool _isSyncingPanel = false;

  static const String _panelProjectId = "learned-osprey-43rp2";
  static const String _panelDatabaseId =
      "ai-studio-waaaaaa-2c6c3d45-a1c7-4bba-a02c-294f8675118c";
  static const String _panelApiKey =
      "AIzaSyCHZ5dnKVX2XSDGeV6XbAPIA9_yKPXsNjc";
  static const String _broadcastUrl =
      "https://raw.githubusercontent.com/meta-jeady/Versan/main/public/broadcast.json";
  static const String _updateUrl =
      "https://raw.githubusercontent.com/meta-jeady/Versan/main/public/app-update.json";
  static const int _threshold200Mo = 200 * 1024 * 1024;
  static const int _threshold100Mo = 100 * 1024 * 1024;

  static const List<List<int>> _expirationReminderTimes = [
    [5, 0],
    [12, 30],
    [14, 0],
    [20, 45],
    [22, 6],
  ];

  // Palette Pearl Rose (thème clair uniquement)
  Color get bg => const Color(0xFFFDF7FA);
  Color get card => Colors.white;
  Color get surface => const Color(0xFFFCE7F3).withOpacity(0.55);
  Color get text => const Color(0xFF1E1019);
  Color get text2 => const Color(0xFF6B4C5E);
  Color get text3 => const Color(0xFF9D7A8F);
  Color get border => const Color(0xFFFBCFE8);
  Color get roseAccent => const Color(0xFFEC4899);
  Color get roseDark => const Color(0xFFBE185D);
  Color get green => const Color(0xFF10B981);
  Color get greenDark => const Color(0xFF059669);
  Color get red => const Color(0xFFF43F5E);

  Color get statusColor {
    if (estConnecte) return green;
    if (enCours) return roseAccent;
    return text3;
  }

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1600),
      vsync: this,
    );
    _rotateController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );

    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (estConnecte && connectedAt != null && mounted) {
        final d = DateTime.now().difference(connectedAt!);
        setState(() {
          connectionTime =
              "${d.inMinutes.toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}";
        });
      }
    });

    v2ray = FlutterV2ray(
      onStatusChanged: (status) {
        if (!mounted) return;
        final state = (status.state ?? '').toString().toUpperCase().trim();

        // Extraction robuste des compteurs (différentes versions du package)
        int sessionUp = 0;
        int sessionDown = 0;
        int nativeUpSpeed = 0;
        int nativeDownSpeed = 0;
        try {
          final dyn = status as dynamic;
          // Totaux (bytes depuis le démarrage de la session VPN)
          final u = dyn.upload ?? dyn.uploadTotal ?? dyn.uplink ?? dyn.tx;
          final d = dyn.download ?? dyn.downloadTotal ?? dyn.downlink ?? dyn.rx;
          if (u is int) {
            sessionUp = u;
          } else if (u is num) {
            sessionUp = u.toInt();
          } else if (u != null) {
            sessionUp = int.tryParse(u.toString()) ?? 0;
          }
          if (d is int) {
            sessionDown = d;
          } else if (d is num) {
            sessionDown = d.toInt();
          } else if (d != null) {
            sessionDown = int.tryParse(d.toString()) ?? 0;
          }
          // Vitesses natives (bytes/s)
          final us = dyn.uploadSpeed ?? dyn.upSpeed ?? dyn.uplinkSpeed;
          final ds = dyn.downloadSpeed ?? dyn.downSpeed ?? dyn.downlinkSpeed;
          if (us is int) {
            nativeUpSpeed = us;
          } else if (us is num) {
            nativeUpSpeed = us.toInt();
          } else if (us != null) {
            nativeUpSpeed = int.tryParse(us.toString()) ?? 0;
          }
          if (ds is int) {
            nativeDownSpeed = ds;
          } else if (ds is num) {
            nativeDownSpeed = ds.toInt();
          } else if (ds != null) {
            nativeDownSpeed = int.tryParse(ds.toString()) ?? 0;
          }
        } catch (_) {
          try {
            sessionUp = status.upload ?? 0;
            sessionDown = status.download ?? 0;
          } catch (_) {}
        }

        final bool isConnectedState = state == "CONNECTED" ||
            state == "RUNNING" ||
            (state.contains("CONNECT") &&
                !state.contains("DISCONNECT") &&
                !state.contains("CONNECTING"));

        if (isConnectedState ||
            (estConnecte &&
                state.isNotEmpty &&
                !state.contains("DISCONNECT") &&
                state != "CONNECTING")) {
          // Deltas strictement positifs depuis le dernier tick de CETTE session
          final int deltaUp =
              sessionUp >= lastUpSession ? (sessionUp - lastUpSession) : 0;
          final int deltaDown = sessionDown >= lastDownSession
              ? (sessionDown - lastDownSession)
              : 0;

          // Ne mettre à jour les baselines que si on a reçu des totaux cohérents
          if (sessionUp > 0 || sessionDown > 0 || lastUpSession == 0) {
            lastUpSession = sessionUp;
            lastDownSession = sessionDown;
          }

          // Cumul lifetime (ne repart jamais à 0 à la déconnexion)
          if (deltaUp > 0) uploadTotal += deltaUp;
          if (deltaDown > 0) downloadTotal += deltaDown;

          // Vitesse : priorité aux valeurs natives, sinon delta (approx. depuis le dernier tick)
          final double upKb =
              (nativeUpSpeed > 0 ? nativeUpSpeed : deltaUp) / 1024.0;
          final double downKb =
              (nativeDownSpeed > 0 ? nativeDownSpeed : deltaDown) / 1024.0;

          // Graphique = vitesses live (KB/s) — on ajoute toujours un point
          // pour que la courbe apparaisse dès la connexion
          if (uploadPoints.length >= maxGraphPoints) {
            uploadPoints.removeAt(0);
          }
          if (downloadPoints.length >= maxGraphPoints) {
            downloadPoints.removeAt(0);
          }
          uploadPoints.add(upKb);
          downloadPoints.add(downKb);

          // Consommation quota : persistée, ne retombe jamais à 0
          int previousConsumed = consumedBytes;
          if (usageKey != null && usageKey!.isNotEmpty) {
            final added = deltaUp + deltaDown;
            if (added > 0) {
              consumedBytes += added;
              _saveConsumedBytes();
              _checkAndNotify100MbThresholds(previousConsumed, consumedBytes);
              if (!hasShown200MoAlert &&
                  previousConsumed < _threshold200Mo &&
                  consumedBytes >= _threshold200Mo) {
                _trigger200MoAlert();
              }
            }
          }

          saveTrafficData();

          setState(() {
            currentUpSpeed = upKb;
            currentDownSpeed = downKb;

            if (statut != "CONNECTÉ") {
              addLog("→ Tunnel XB TUNNEL (SSH - Payload) établi avec succès");
              statut = "CONNECTÉ";
              estConnecte = true;
              enCours = false;
              connectedAt = DateTime.now();
              _pulseController.repeat(reverse: true);
              _rotateController.stop();
              showSnack("XB TUNNEL connecté ($sshRemark) 🛡️", greenDark);
              _startTrafficUiTimer();
            }
          });

          // Déconnexion auto dès que le quota est plein
          if (isQuotaExhausted) {
            Future.microtask(() async {
              try {
                await v2ray.stopV2Ray();
                await SshPayloadTunnelService.instance.stop();
              } catch (_) {}
              if (mounted) {
                _stopTrafficUiTimer();
                setState(() {
                  estConnecte = false;
                  enCours = false;
                  statut = "QUOTA ÉPUISÉ";
                  currentUpSpeed = 0;
                  currentDownSpeed = 0;
                  connectedAt = null;
                  connectionTime = "00:00";
                  _pulseController.stop();
                  _rotateController.stop();
                });
                showSnack(
                  "🚨 Quota de données épuisé. VPN déconnecté automatiquement.",
                  red,
                );
                addLog("🚨 Quota épuisé → déconnexion automatique");
              }
            });
          }
        } else if (state == "CONNECTING" || state.contains("CONNECTING")) {
          setState(() {
            statut = "CONNEXION...";
            enCours = true;
            estConnecte = false;
            _rotateController.repeat();
          });
        } else {
          // Déconnexion : on garde consumedBytes + uploadTotal/downloadTotal
          _stopTrafficUiTimer();
          if (estConnecte) {
            SshPayloadTunnelService.instance.stop();
          }
          setState(() {
            statut = isQuotaExhausted ? "QUOTA ÉPUISÉ" : "DÉCONNECTÉ";
            estConnecte = false;
            enCours = false;
            currentUpSpeed = 0;
            currentDownSpeed = 0;
            connectedAt = null;
            connectionTime = "00:00";
            _pulseController.stop();
            _rotateController.stop();
            // Réinitialiser uniquement les compteurs de SESSION V2Ray
            lastUpSession = 0;
            lastDownSession = 0;
          });
        }
      },
    );

    initCore();
    _ensureInstallationId().then((_) {
      if (mounted) _startPanelSyncPolling();
    });
    loadTrafficData();
    loadSettingsData();
    _loadUserProfile();

    loadSavedConfig().then((_) {
      if (mounted) {
        _scheduleDailyExpirationNotification();
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkForAppUpdate();
      _startBroadcastPolling();
      _showPendingNotificationDialog();
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _broadcastPollTimer?.cancel();
    _panelSyncTimer?.cancel();
    _trafficUiTimer?.cancel();
    _pulseController.dispose();
    _rotateController.dispose();
    super.dispose();
  }

  /// Garde le graphique et les vitesses vivants même si le plugin
  /// n'envoie pas de status à chaque seconde (certaines versions).
  void _startTrafficUiTimer() {
    _trafficUiTimer?.cancel();
    _trafficUiTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !estConnecte) return;
      // Réinjecte le dernier point connu pour que la courbe continue
      // de défiler (évite un graphique figé si le callback est rare).
      setState(() {
        if (uploadPoints.isNotEmpty || downloadPoints.isNotEmpty) {
          final lastUp = uploadPoints.isNotEmpty ? uploadPoints.last : 0.0;
          final lastDown =
              downloadPoints.isNotEmpty ? downloadPoints.last : 0.0;
          // Décroissance légère si pas de nouveau tick natif → courbe réaliste
          final decayedUp = lastUp > 0.05 ? lastUp * 0.72 : 0.0;
          final decayedDown = lastDown > 0.05 ? lastDown * 0.72 : 0.0;
          if (uploadPoints.length >= maxGraphPoints) {
            uploadPoints.removeAt(0);
          }
          if (downloadPoints.length >= maxGraphPoints) {
            downloadPoints.removeAt(0);
          }
          uploadPoints.add(decayedUp);
          downloadPoints.add(decayedDown);
          currentUpSpeed = decayedUp;
          currentDownSpeed = decayedDown;
        }
      });
    });
  }

  void _stopTrafficUiTimer() {
    _trafficUiTimer?.cancel();
    _trafficUiTimer = null;
  }

  Future<void> _loadUserProfile() async {
    final p = await SharedPreferences.getInstance();
    final name = p.getString('userName') ?? "";
    final lastId = p.getString('lastBroadcastId') ?? "";
    final shown200 = p.getBool('hasShown200MoAlert') ?? false;
    final last100 = p.getInt('lastNotified100MbThreshold') ?? 0;
    if (mounted) {
      setState(() {
        userName = name;
        hasUserName = name.trim().isNotEmpty;
        lastBroadcastId = lastId;
        hasShown200MoAlert = shown200;
        lastNotified100MbThreshold = last100;
      });
    }
  }

  String get _displayName =>
      userName.trim().isEmpty ? "Client XB" : userName.trim();

  Future<void> _trigger200MoAlert() async {
    if (hasShown200MoAlert) return;
    hasShown200MoAlert = true;
    final p = await SharedPreferences.getInstance();
    await p.setBool('hasShown200MoAlert', true);

    final savedName = (p.getString('userName') ?? "").trim();
    final displayName = savedName.isEmpty ? "Utilisateur" : savedName;

    String remaining = "Ilimitado";
    if (dataQuotaBytes != null && dataQuotaBytes! > 0) {
      final left = (dataQuotaBytes! - consumedBytes).clamp(0, dataQuotaBytes!);
      remaining = formatBytes(left);
    }

    const title = "XB TUNNEL • Consommation";
    final body =
        "Cher $displayName, vous venez de consommer 200 Mo ! Reste : $remaining.";

    await _showSystemNotification(id: 200, title: title, body: body);

    if (mounted) {
      showSnack(body, roseAccent);
      addLog("📊 Alerte 200 Mo déclenchée pour $displayName");
    }
  }

  Future<void> _showSystemNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    final p = await SharedPreferences.getInstance();
    final savedName = (p.getString('userName') ?? "").trim();
    final displayName = savedName.isEmpty ? "Utilisateur" : savedName;

    String finalBody = body;
    if (savedName.isNotEmpty) {
      finalBody = body.replaceAllMapped(
        RegExp(r'Cher\s+[^,]+'),
        (m) => "Cher $displayName",
      );
    }

    final String finalPayload = (payload != null && payload.startsWith('http'))
        ? payload
        : "$title|||$finalBody";

    final AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'xb_tunnel_channel',
      'XB TUNNEL',
      channelDescription:
          'Notifications XB TUNNEL (expiration, quota, broadcast)',
      importance: Importance.max,
      priority: Priority.max,
      showWhen: true,
      icon: '@mipmap/ic_launcher',
      color: const Color(0xFFEC4899),
      playSound: true,
      enableVibration: true,
      autoCancel: true,
      ongoing: false,
      category: AndroidNotificationCategory.message,
      visibility: NotificationVisibility.public,
      channelShowBadge: true,
      styleInformation: BigTextStyleInformation(
        finalBody,
        contentTitle: title,
        summaryText: 'XB TUNNEL • Touchez pour lire',
      ),
    );

    final NotificationDetails details =
        NotificationDetails(android: androidDetails);

    await flutterLocalNotificationsPlugin.show(
      id,
      title,
      finalBody,
      details,
      payload: finalPayload,
    );
  }

  void _startBroadcastPolling() {
    _checkBroadcastOnce();
    _broadcastPollTimer?.cancel();
    _broadcastPollTimer = Timer.periodic(const Duration(seconds: 45), (_) {
      _checkBroadcastOnce();
    });
  }

  Future<void> _checkBroadcastOnce() async {
    try {
      final resp = await http
          .get(Uri.parse(_broadcastUrl))
          .timeout(const Duration(seconds: 8));
      if (resp.statusCode != 200) return;
      final map = jsonDecode(resp.body) as Map<String, dynamic>;
      final id = map['id']?.toString() ?? "";
      if (id.isEmpty || id == lastBroadcastId) return;

      final title = map['title']?.toString() ?? "XB TUNNEL • Info";
      final message = map['message']?.toString() ?? "";
      final actionUrl = map['actionUrl']?.toString();

      lastBroadcastId = id;
      final p = await SharedPreferences.getInstance();
      await p.setString('lastBroadcastId', id);

      await _showSystemNotification(
        id: 100 + (id.hashCode % 900),
        title: title,
        body: message.isNotEmpty
            ? message
            : "Nouveau message de diffusion XB TUNNEL",
        payload: actionUrl,
      );

      if (mounted) {
        addLog("📡 Broadcast reçu : $id");
        showSnack("$title\n$message", roseAccent);
      }
    } catch (_) {}
  }

  // ========== SYNCHRONISATION TEMPS RÉEL AVEC LE PANEL VPS ==========
  String _fsString(Map<String, dynamic> fields, String key) {
    final val = fields[key];
    if (val is Map && val['stringValue'] != null) {
      return val['stringValue'].toString();
    }
    return '';
  }

  int _fsInt(Map<String, dynamic> fields, String key) {
    final val = fields[key];
    if (val is Map) {
      if (val['integerValue'] != null) {
        return int.tryParse(val['integerValue'].toString()) ?? 0;
      }
      if (val['doubleValue'] != null) {
        final d = double.tryParse(val['doubleValue'].toString()) ?? 0.0;
        return d.round();
      }
    }
    return 0;
  }

  void _startPanelSyncPolling() {
    _syncFromVpsPanel(manual: false);
    _panelSyncTimer?.cancel();
    _panelSyncTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _syncFromVpsPanel(manual: false);
    });
  }

  Future<void> _syncFromVpsPanel({bool manual = false}) async {
    if (installationId.isEmpty || _isSyncingPanel) return;
    _isSyncingPanel = true;
    try {
      final url = Uri.parse(
        "https://firestore.googleapis.com/v1/projects/$_panelProjectId/databases/$_panelDatabaseId/documents/vpn_clients/$installationId?key=$_panelApiKey",
      );
      final resp = await http.get(url).timeout(const Duration(seconds: 8));
      final p = await SharedPreferences.getInstance();

      if (resp.statusCode == 404) {
        final wasPanelManaged = p.getBool('isPanelManaged') ?? false;
        if (wasPanelManaged) {
          if (estConnecte || enCours) {
            await _stopActiveTunnel();
          }
          await p.setBool('isPanelManaged', false);
          await p.remove('ssh_has_config');
          await p.remove('panelLastRevision');
          await p.remove('panelLastServerRevision');
          if (mounted) {
            setState(() {
              hasConfig = false;
              isLocked = true;
              sshRemark = "";
              profileName = "";
              sshHost = "";
              sshUser = "";
              sshPass = "";
              sshPayload = "";
              lockedExpireDate = null;
              dataQuotaBytes = null;
              estConnecte = false;
              enCours = false;
              statut = "EN ATTENTE D'ACTIVATION";
            });
          }
        }
        if (manual && mounted) {
          showSnack(
              "En attente d'activation. Envoyez votre ID ($installationId) à l'administrateur.",
              roseAccent);
        }
        return;
      }

      if (resp.statusCode != 200) {
        if (manual && mounted) {
          showSnack("Serveur Panel inaccessible (${resp.statusCode})", red);
        }
        return;
      }

      final decoded = jsonDecode(resp.body);
      if (decoded is! Map<String, dynamic> || decoded['fields'] is! Map) return;
      final fields = Map<String, dynamic>.from(decoded['fields'] as Map);

      final status = _fsString(fields, 'status');
      final clientName = _fsString(fields, 'clientName').trim();
      final remoteRemark = _fsString(fields, 'remark').trim();
      final remoteHost = _fsString(fields, 'sshHost').trim();
      final remotePort = _fsInt(fields, 'sshPort');
      final remoteUdpgw = _fsInt(fields, 'udpgwPort');
      final remoteUser = _fsString(fields, 'sshUser').trim();
      final remotePass = _fsString(fields, 'sshPass').trim();
      final remotePayload = _fsString(fields, 'payload').trim();
      final remoteLimit = _fsInt(fields, 'maxConnections');
      final quotaBytes = _fsInt(fields, 'quotaBytes');
      final expireDateStr = _fsString(fields, 'expireDate').trim();
      final remoteUsageKey = _fsString(fields, 'usageKey').trim();
      final remoteRev = _fsInt(fields, 'configRevision');
      final remoteServerRevRaw = _fsInt(fields, 'serverRevision');
      final remoteServerRev = remoteServerRevRaw > 0 ? remoteServerRevRaw : 1;
      final remoteServerNotice = _fsString(fields, 'serverNotice').trim();

      if (status == 'suspended') {
        final alreadySuspended = _isPanelSuspended;
        if (estConnecte || enCours) {
          await _stopActiveTunnel();
        }
        if (mounted) {
          setState(() {
            _isPanelSuspended = true;
            estConnecte = false;
            enCours = false;
            statut = "SUSPENDU";
          });
          if (!alreadySuspended || manual) {
            addLog("⛔ Accès VPN suspendu par l'administrateur");
            showSnack("⛔ Accès suspendu par l'administrateur.", red);
          }
        }
        return;
      }

      final lastRev = p.getInt('panelLastRevision') ?? 0;
      final lastServerRev = p.getInt('panelLastServerRevision') ?? 0;
      final prevHost = p.getString('ssh_host') ?? "";
      final prevUser = p.getString('ssh_user') ?? "";
      final prevPass = p.getString('ssh_pass') ?? "";
      final prevPayload = p.getString('ssh_payload') ?? "";

      final wasSuspended = _isPanelSuspended;
      if (_isPanelSuspended && mounted) {
        setState(() {
          _isPanelSuspended = false;
          if (!estConnecte && !enCours) statut = "DÉCONNECTÉ";
        });
      }

      if (remoteHost.isEmpty || remoteUser.isEmpty) return;

      final effectiveRemark =
          remoteRemark.isNotEmpty ? remoteRemark : kDefaultRemark;
      final effectivePort = remotePort > 0 ? remotePort : kDefaultSshPort;
      final effectiveUdpgw =
          remoteUdpgw >= 0 ? remoteUdpgw : kDefaultUdpgwPort;
      final effectivePayload =
          remotePayload.isNotEmpty ? remotePayload : kDefaultPayload;

      final bool serverCredentialsChanged = prevHost.isNotEmpty &&
          (remoteHost != prevHost ||
              remoteUser != prevUser ||
              remotePass != prevPass ||
              effectivePayload != prevPayload);
      final bool serverChanged = (lastServerRev > 0 && remoteServerRev > lastServerRev) ||
          (hasConfig && serverCredentialsChanged);

      final shouldApply = remoteRev != lastRev ||
          remoteServerRev != lastServerRev ||
          serverCredentialsChanged ||
          wasSuspended ||
          !hasConfig ||
          manual;
      if (!shouldApply) return;

      final wasTunnelRunning = estConnecte || enCours;

      await p.setBool('isPanelManaged', true);
      await p.setInt('panelLastRevision', remoteRev);
      await p.setInt('panelLastServerRevision', remoteServerRev);

      if (clientName.isNotEmpty) {
        await p.setString('userName', clientName);
        if (mounted) {
          setState(() {
            userName = clientName;
            hasUserName = true;
          });
        }
      }

      final parsedExpire =
          expireDateStr.isNotEmpty ? DateTime.tryParse(expireDateStr) : null;
      final effectiveUsageKey = remoteUsageKey.isNotEmpty
          ? remoteUsageKey
          : "uk_panel_$installationId";
      await _loadConsumedBytes(effectiveUsageKey);

      // Toujours verrouillé (locked: true)
      await _saveSshProfileToPrefs(
        remark: effectiveRemark,
        host: remoteHost,
        port: effectivePort,
        udpgw: effectiveUdpgw,
        user: remoteUser,
        pass: remotePass,
        payload: effectivePayload,
        limit: remoteLimit > 0 ? remoteLimit : kDefaultLimit,
        locked: true,
        expireDate: expireDateStr,
        quotaBytes: quotaBytes > 0 ? quotaBytes : null,
        usageKeyParam: effectiveUsageKey,
      );

      if (mounted) {
        setState(() {
          isLocked = true;
          hasConfig = true;
          serverRevision = remoteServerRev;
          sshRemark = effectiveRemark;
          profileName = effectiveRemark;
          sshHost = remoteHost;
          sshPort = effectivePort;
          udpgwPort = effectiveUdpgw;
          sshUser = remoteUser;
          sshPass = remotePass;
          sshPayload = effectivePayload;
          sshLimit = remoteLimit > 0 ? remoteLimit : kDefaultLimit;
          lockedExpireDate = parsedExpire;
          dataQuotaBytes = quotaBytes > 0 ? quotaBytes : null;
          usageKey = effectiveUsageKey;
          if (!wasTunnelRunning && statut == "EN ATTENTE D'ACTIVATION") {
            statut = "DÉCONNECTÉ";
          }
        });
      }

      if (parsedExpire != null) {
        await _scheduleDailyExpirationNotification();
      }

      if (serverChanged) {
        final noticeBody = remoteServerNotice.isNotEmpty
            ? remoteServerNotice
            : "Nouveau serveur SSH #$remoteServerRev activé ! Basculement automatique en cours.";
        if (mounted) {
          setState(() => lastServerNotice = noticeBody);
        }
        await _showSystemNotification(
          id: 778,
          title: "XB TUNNEL • Nouveau Serveur #$remoteServerRev",
          body: noticeBody,
        );
        if (mounted) {
          addLog("🔄 Nouveau serveur #$remoteServerRev reçu ($effectiveRemark)");
          showSnack("🔄 $noticeBody", greenDark);
        }
        // Reconnexion automatique sur le nouveau serveur si le VPN tournait déjà
        if (wasTunnelRunning) {
          addLog("🔄 Reconnexion automatique sur le nouveau serveur #$remoteServerRev...");
          await _stopActiveTunnel();
          await Future.delayed(const Duration(milliseconds: 650));
          if (mounted) {
            await toggle();
          }
        }
      } else if (remoteRev != lastRev) {
        final quotaText =
            quotaBytes > 0 ? formatBytes(quotaBytes) : "Ilimitado";
        await _showSystemNotification(
          id: 777,
          title: "XB TUNNEL • Compte Activé",
          body:
              "Bonjour ${clientName.isNotEmpty ? clientName : effectiveRemark}, votre accès verrouillé ($quotaText) est prêt. Touchez START.",
        );
        if (mounted) {
          addLog("☁️ Compte activé & verrouillé ($effectiveRemark • $quotaText)");
          showSnack("✅ Compte activé ($effectiveRemark). Appuyez sur START !", greenDark);
        }
      } else if (manual && mounted) {
        showSnack("Compte synchronisé (Serveur #$remoteServerRev).", greenDark);
      }
    } catch (_) {
      if (manual && mounted) {
        showSnack("Erreur réseau lors de la synchronisation.", red);
      }
    } finally {
      _isSyncingPanel = false;
    }
  }

  Future<void> _checkForAppUpdate() async {
    try {
      final resp = await http
          .get(Uri.parse(_updateUrl))
          .timeout(const Duration(seconds: 8));
      if (resp.statusCode != 200) return;
      final map = jsonDecode(resp.body) as Map<String, dynamic>;
      final remoteVersion = map['currentVersion']?.toString() ?? "";
      final force = map['forceUpdate'] == true;
      final notes = map['releaseNotes']?.toString() ?? "";
      final downloadUrl = map['downloadUrl']?.toString() ?? "";

      if (remoteVersion.isEmpty) return;

      final packageInfo = await PackageInfo.fromPlatform();
      final localVersion = packageInfo.version;

      if (_isVersionGreater(remoteVersion, localVersion)) {
        if (!mounted) return;
        showDialog(
          context: context,
          barrierDismissible: !force,
          builder: (ctx) => AlertDialog(
            backgroundColor: card,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            title: Text(
              "Mise à jour XB TUNNEL !",
              style: TextStyle(color: text, fontWeight: FontWeight.w800),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Version $remoteVersion (installée : $localVersion)",
                  style: TextStyle(color: text2, fontSize: 14),
                ),
                if (notes.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(notes,
                      style: TextStyle(color: text, fontSize: 13, height: 1.4)),
                ],
              ],
            ),
            actions: [
              if (!force)
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text("Plus tard", style: TextStyle(color: text3)),
                ),
              ElevatedButton(
                onPressed: () async {
                  Navigator.pop(ctx);
                  await _openDownloadUrl(downloadUrl);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: roseAccent,
                  foregroundColor: Colors.white,
                ),
                child: const Text("Télécharger maintenant"),
              ),
            ],
          ),
        );
      }
    } catch (_) {}
  }

  Future<void> _openDownloadUrl(String? rawUrl) async {
    const fallbackUrl =
        "https://github.com/meta-jeady/Versan/releases/latest";
    final url = (rawUrl != null && rawUrl.trim().isNotEmpty)
        ? rawUrl.trim()
        : fallbackUrl;
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    try {
      final launched =
          await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) {
        await launchUrl(uri, mode: LaunchMode.platformDefault);
      }
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: url));
      if (mounted) {
        showSnack("Lien copié dans le presse-papier.", roseAccent);
      }
    }
  }

  bool _isVersionGreater(String remote, String local) {
    try {
      final r = remote.split('.').map((e) => int.tryParse(e) ?? 0).toList();
      final l = local.split('.').map((e) => int.tryParse(e) ?? 0).toList();
      for (int i = 0; i < 3; i++) {
        final rv = i < r.length ? r[i] : 0;
        final lv = i < l.length ? l[i] : 0;
        if (rv > lv) return true;
        if (rv < lv) return false;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (scheduled.isBefore(now) || scheduled.isAtSameMomentAs(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  Future<Map<String, String>> _buildExpirationMessage() async {
    final expire = lockedExpireDate!;
    final now = DateTime.now();
    final daysLeft = expire.difference(now).inDays;
    final dateStr =
        "${expire.day.toString().padLeft(2, '0')}/${expire.month.toString().padLeft(2, '0')}/${expire.year}";

    final p = await SharedPreferences.getInstance();
    final savedName = (p.getString('userName') ?? "").trim();
    final displayName = savedName.isEmpty ? "Utilisateur" : savedName;

    const title = "XB TUNNEL • Expiration";
    final body =
        "Cher $displayName, votre compte SSH XB TUNNEL expire le $dateStr (dans $daysLeft jour${daysLeft > 1 ? 's' : ''}).";
    return {"title": title, "body": body};
  }

  Future<void> _scheduleDailyExpirationNotification() async {
    if (lockedExpireDate == null) return;

    final expire = lockedExpireDate!;
    final now = DateTime.now();
    if (expire.isBefore(now)) {
      for (int i = 0; i < _expirationReminderTimes.length; i++) {
        await flutterLocalNotificationsPlugin.cancel(60 + i);
      }
      return;
    }

    final msg = await _buildExpirationMessage();
    final title = msg["title"]!;
    final body = msg["body"]!;

    final p = await SharedPreferences.getInstance();
    final lastDay = p.getString('lastExpirationNotifDay') ?? "";
    final today = "${now.year}-${now.month}-${now.day}";
    if (lastDay != today) {
      await p.setString('lastExpirationNotifDay', today);
      await _showSystemNotification(id: 50, title: title, body: body);
    }

    final androidDetails = AndroidNotificationDetails(
      'xb_tunnel_channel',
      'XB TUNNEL',
      channelDescription:
          'Notifications XB TUNNEL (expiration, quota, broadcast)',
      importance: Importance.max,
      priority: Priority.max,
      icon: '@mipmap/ic_launcher',
      color: const Color(0xFFEC4899),
      playSound: true,
      enableVibration: true,
      autoCancel: true,
      styleInformation: BigTextStyleInformation(
        body,
        contentTitle: title,
        summaryText: 'XB TUNNEL • Touchez pour lire',
      ),
    );
    final details = NotificationDetails(android: androidDetails);
    final payload = "$title|||$body";

    for (int i = 0; i < _expirationReminderTimes.length; i++) {
      final hour = _expirationReminderTimes[i][0];
      final minute = _expirationReminderTimes[i][1];
      final scheduledDate = _nextInstanceOfTime(hour, minute);
      final notifId = 60 + i;
      try {
        await flutterLocalNotificationsPlugin.cancel(notifId);
        await flutterLocalNotificationsPlugin.zonedSchedule(
          notifId,
          title,
          body,
          scheduledDate,
          details,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time,
          payload: payload,
        );
      } catch (_) {}
    }
  }

  Future<void> _checkAndNotify100MbThresholds(
      int previousBytes, int currentBytes) async {
    final prevThreshold = previousBytes ~/ _threshold100Mo;
    final currThreshold = currentBytes ~/ _threshold100Mo;
    if (currThreshold <= prevThreshold) return;
    if (currThreshold <= lastNotified100MbThreshold) return;

    for (int t = prevThreshold + 1; t <= currThreshold; t++) {
      if (t <= lastNotified100MbThreshold) continue;
      final consumedMb = t * 100;
      final p = await SharedPreferences.getInstance();
      final savedName = (p.getString('userName') ?? "").trim();
      final displayName = savedName.isEmpty ? "Utilisateur" : savedName;

      String remainingInfo = "";
      if (dataQuotaBytes != null && dataQuotaBytes! > 0) {
        final left =
            (dataQuotaBytes! - currentBytes).clamp(0, dataQuotaBytes!);
        remainingInfo = " Il vous reste ${formatBytes(left)}.";
      }

      const title = "XB TUNNEL • Consommation";
      final body =
          "Cher $displayName, vous venez de consommer $consumedMb Mo.$remainingInfo";

      await _showSystemNotification(
        id: 300 + (t % 100),
        title: title,
        body: body,
      );

      lastNotified100MbThreshold = t;
      await p.setInt('lastNotified100MbThreshold', t);

      if (mounted) {
        addLog("📊 Alerte $consumedMb Mo déclenchée pour $displayName");
        showSnack(body, roseAccent);
      }
    }
  }

  void _showWelcomeDialog({bool canDismissForever = false}) {
    bool dontShowAgain = false;
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: card,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(color: border),
          ),
          contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const XbShield(size: 56, isGlowing: true),
                const SizedBox(height: 14),
                Text(
                  "XB TUNNEL Pro",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: text,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "Mode Exclusif SSH - Payload • @kcorp-tech",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: roseAccent,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Fonctionnement automatique",
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: text,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "1. Copiez votre ID unique ($installationId) et envoyez-le à l'administrateur.",
                        style:
                            TextStyle(fontSize: 12, height: 1.4, color: text2),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "2. Votre configuration verrouillée est reçue automatiquement (serveur mis à jour en temps réel).",
                        style:
                            TextStyle(fontSize: 12, height: 1.4, color: text2),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "3. Appuyez simplement sur START pour activer le tunnel VPN.",
                        style:
                            TextStyle(fontSize: 12, height: 1.4, color: text2),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextButton.icon(
                        onPressed: () async {
                          const url = "https://wa.me/237687960259";
                          final uri = Uri.parse(url);
                          try {
                            await launchUrl(uri,
                                mode: LaunchMode.externalApplication);
                          } catch (_) {
                            await Clipboard.setData(
                                const ClipboardData(text: "687960259"));
                            if (mounted) {
                              showSnack("Numéro DEV copié : 687960259", roseAccent);
                            }
                          }
                        },
                        icon: const Icon(Icons.support_agent_rounded,
                            size: 17, color: Color(0xFF059669)),
                        label: const Text(
                          "Support DEV",
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF059669),
                          ),
                        ),
                        style: TextButton.styleFrom(
                          backgroundColor:
                              const Color(0xFF10B981).withOpacity(0.10),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _openWhatsAppGroup();
                        },
                        icon: const Icon(Icons.groups_rounded,
                            size: 17, color: Color(0xFF059669)),
                        label: const Text(
                          "Communauté",
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF059669),
                          ),
                        ),
                        style: TextButton.styleFrom(
                          backgroundColor: surface,
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (canDismissForever) ...[
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Checkbox(
                        value: dontShowAgain,
                        activeColor: roseAccent,
                        onChanged: (v) {
                          setDialogState(() => dontShowAgain = v ?? false);
                        },
                      ),
                      Text(
                        "Ne plus afficher au démarrage",
                        style: TextStyle(fontSize: 11.5, color: text3),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          actionsAlignment: MainAxisAlignment.center,
          actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          actions: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  if (dontShowAgain) {
                    final p = await SharedPreferences.getInstance();
                    await p.setBool('xb_welcome_seen', true);
                  }
                  Navigator.pop(ctx);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: roseAccent,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  "Commencer",
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _ensureInstallationId() async {
    final p = await SharedPreferences.getInstance();
    String? id = p.getString('installationId');
    if (id == null || id.isEmpty) {
      id = _generateInstallationId();
      await p.setString('installationId', id);
      addLog("Nouvel identifiant XB TUNNEL généré : $id");
    }
    if (mounted) {
      setState(() => installationId = id!);
    }
  }

  void showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    final isSuccess = color == green || color == greenDark;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isSuccess ? Icons.check_circle_rounded : Icons.info_outline_rounded,
              color: color,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                msg,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isSuccess ? const Color(0xFFA7F3D0) : Colors.white,
                ),
              ),
            ),
          ],
        ),
        backgroundColor:
            isSuccess ? const Color(0xFF064E3B) : const Color(0xFF1A1221),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        duration: Duration(seconds: msg.length > 40 ? 4 : 2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: color.withOpacity(0.45), width: 1),
        ),
      ),
    );
  }

  void addDataPoint(List<double> list, double value) {
    setState(() {
      list.add(value);
      if (list.length > maxGraphPoints) list.removeAt(0);
    });
  }

  Future<void> saveTrafficData() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('uploadTotal', uploadTotal);
    await p.setInt('downloadTotal', downloadTotal);
  }

  Future<void> loadTrafficData() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      uploadTotal = p.getInt('uploadTotal') ?? 0;
      downloadTotal = p.getInt('downloadTotal') ?? 0;
      // lastUp/DownSession = compteurs de la session V2Ray en cours (partent de 0)
      // NE PAS les initialiser avec les totaux lifetime, sinon les deltas deviennent négatifs
      // et les vitesses / la consommation restent bloqués à 0.
      lastUpSession = 0;
      lastDownSession = 0;
    });
  }

  Future<void> loadSettingsData() async {
    final p = await SharedPreferences.getInstance();
    setState(() => blockedApps = p.getStringList('blockedApps') ?? []);
  }

  String formatBytes(int bytes) {
    if (bytes < 1024) return "$bytes B";
    if (bytes < 1024 * 1024) return "${(bytes / 1024).toStringAsFixed(1)} KB";
    if (bytes < 1024 * 1024 * 1024) {
      return "${(bytes / 1024 / 1024).toStringAsFixed(2)} MB";
    }
    return "${(bytes / 1024 / 1024 / 1024).toStringAsFixed(2)} GB";
  }

  String _usageStorageKey(String key) => 'xb_usage_$key';

  Future<void> _saveConsumedBytes() async {
    if (usageKey == null || usageKey!.isEmpty) return;
    final p = await SharedPreferences.getInstance();
    await p.setInt(_usageStorageKey(usageKey!), consumedBytes);
  }

  Future<void> _loadConsumedBytes(String key) async {
    final p = await SharedPreferences.getInstance();
    final saved = p.getInt(_usageStorageKey(key)) ?? 0;
    final existingThreshold = p.getInt('lastNotified100MbThreshold') ?? 0;
    final computedThreshold = saved ~/ _threshold100Mo;
    final syncedThreshold =
        existingThreshold > computedThreshold ? existingThreshold : computedThreshold;
    if (mounted) {
      setState(() {
        usageKey = key;
        consumedBytes = saved;
        lastNotified100MbThreshold = syncedThreshold;
      });
    }
  }

  double get quotaProgress {
    if (dataQuotaBytes == null || dataQuotaBytes! <= 0) return 0.0;
    return (consumedBytes / dataQuotaBytes!).clamp(0.0, 1.0);
  }

  Future<void> initCore() async {
    addLog("Initialisation XB TUNNEL Core (SSH - Payload + TUN)...");
    await v2ray.initializeV2Ray();
    try {
      final v = await v2ray.getCoreVersion();
      addLog("Noyau TUN opérationnel (v$v) • Mode exclusif SSH - Payload");
    } catch (e) {
      addLog("Core: $e");
    }
  }

  Future<void> _saveSshProfileToPrefs({
    required String remark,
    required String host,
    required int port,
    required int udpgw,
    required String user,
    required String pass,
    required String payload,
    required int limit,
    required bool locked,
    String? expireDate,
    int? quotaBytes,
    String? usageKeyParam,
  }) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('ssh_has_config', true);
    await p.setBool('isLocked', locked);
    await p.setString('ssh_remark', remark);
    await p.setString('ssh_host', host);
    await p.setInt('ssh_port', port);
    await p.setInt('ssh_udpgw', udpgw);
    await p.setString('ssh_user', user);
    await p.setString('ssh_pass', pass);
    await p.setString('ssh_payload', payload);
    await p.setInt('ssh_limit', limit);

    if (expireDate != null && expireDate.isNotEmpty) {
      await p.setString('lockedExpireDate', expireDate);
    } else {
      await p.remove('lockedExpireDate');
    }
    if (quotaBytes != null && quotaBytes > 0) {
      await p.setInt('lockedQuotaBytes', quotaBytes);
    } else {
      await p.remove('lockedQuotaBytes');
    }
    if (usageKeyParam != null && usageKeyParam.isNotEmpty) {
      await p.setString('lockedUsageKey', usageKeyParam);
    } else {
      await p.remove('lockedUsageKey');
    }
  }

  Future<void> loadSavedConfig() async {
    final p = await SharedPreferences.getInstance();
    final hasSaved = p.getBool('ssh_has_config') ?? false;
    final savedServerRev = p.getInt('panelLastServerRevision') ?? 1;

    if (!hasSaved) {
      setState(() {
        isLocked = true;
        hasConfig = false;
        serverRevision = 0;
        sshRemark = "";
        profileName = "";
        sshHost = "";
        sshPort = kDefaultSshPort;
        udpgwPort = kDefaultUdpgwPort;
        sshUser = "";
        sshPass = "";
        sshPayload = "";
        sshLimit = kDefaultLimit;
        lockedExpireDate = null;
        dataQuotaBytes = null;
        statut = "EN ATTENTE D'ACTIVATION";
      });
      addLog("Application prête — En attente d'activation depuis le Panel Admin");
      return;
    }

    final expStr = p.getString('lockedExpireDate');
    final savedQuota = p.getInt('lockedQuotaBytes');
    final savedUsageKey = p.getString('lockedUsageKey');

    final effectiveKey = (savedUsageKey != null && savedUsageKey.isNotEmpty)
        ? savedUsageKey
        : (installationId.isNotEmpty ? "uk_panel_$installationId" : null);

    setState(() {
      isLocked = true;
      hasConfig = true;
      serverRevision = savedServerRev;
      sshRemark = p.getString('ssh_remark') ?? kDefaultRemark;
      profileName = sshRemark;
      sshHost = p.getString('ssh_host') ?? "";
      sshPort = p.getInt('ssh_port') ?? kDefaultSshPort;
      udpgwPort = p.getInt('ssh_udpgw') ?? kDefaultUdpgwPort;
      sshUser = p.getString('ssh_user') ?? "";
      sshPass = p.getString('ssh_pass') ?? "";
      sshPayload = p.getString('ssh_payload') ?? "";
      sshLimit = p.getInt('ssh_limit') ?? kDefaultLimit;
      lockedExpireDate = expStr != null ? DateTime.tryParse(expStr) : null;
      dataQuotaBytes = (savedQuota != null && savedQuota > 0) ? savedQuota : null;
      usageKey = effectiveKey;
    });

    if (effectiveKey != null && effectiveKey.isNotEmpty) {
      await _loadConsumedBytes(effectiveKey);
    }
    addLog("Profil VPN verrouillé chargé : $sshRemark (Serveur #$serverRevision)");
  }

  void addLog(String msg) {
    String safe = msg;
    if (sshHost.isNotEmpty) safe = safe.replaceAll(sshHost, "*******");
    if (sshUser.isNotEmpty) safe = safe.replaceAll(sshUser, "*******");
    if (sshPass.isNotEmpty) safe = safe.replaceAll(sshPass, "*******");
    safe = safe
        .replaceAll(kDefaultSshHost, "*******")
        .replaceAll(kDefaultSshUser, "*******")
        .replaceAll(kDefaultSshPass, "*******");
    final t = DateTime.now().toString().substring(11, 19);
    if (mounted) {
      setState(() => logs.add("[$t] $safe"));
    }
  }

  Future<void> _stopActiveTunnel() async {
    try {
      await v2ray.stopV2Ray();
    } catch (_) {}
    try {
      await SshPayloadTunnelService.instance.stop();
    } catch (_) {}
  }

  /// Démarre ou arrête le vrai tunnel VPN Android via SSH + Payload + Xray TUN
  Future<void> toggle() async {
    if (estConnecte || enCours) {
      addLog("Arrêt du tunnel XB TUNNEL...");
      _stopTrafficUiTimer();
      await _stopActiveTunnel();
      // IMPORTANT : on ne touche PAS à consumedBytes ni à la barre de quota
      setState(() {
        estConnecte = false;
        enCours = false;
        statut = isQuotaExhausted ? "QUOTA ÉPUISÉ" : "DÉCONNECTÉ";
        currentUpSpeed = 0;
        currentDownSpeed = 0;
        connectedAt = null;
        connectionTime = "00:00";
        lastUpSession = 0;
        lastDownSession = 0;
        _pulseController.stop();
        _rotateController.stop();
      });
      addLog(
          "Déconnecté - Consommé : ${formatBytes(consumedBytes)} • Session lifetime : ${formatBytes(uploadTotal + downloadTotal)}");
      return;
    }

    if (_isPanelSuspended) {
      addLog("Connexion bloquée : accès suspendu par le Panel Admin");
      setState(() => statut = "SUSPENDU");
      showSnack("⛔ Accès suspendu depuis le Panel administrateur.", red);
      return;
    }

    if (!hasConfig || sshHost.isEmpty || sshUser.isEmpty || sshPass.isEmpty) {
      await _syncFromVpsPanel(manual: false);
    }

    if (!hasConfig || sshHost.isEmpty || sshUser.isEmpty || sshPass.isEmpty) {
      addLog("En attente d'activation pour l'ID $installationId");
      showSnack(
        "Compte non activé. Envoyez votre ID ($installationId) à l'administrateur.",
        roseAccent,
      );
      return;
    }

    if (lockedExpireDate != null && DateTime.now().isAfter(lockedExpireDate!)) {
      addLog("Compte VPN expiré");
      setState(() => statut = "EXPIRÉ");
      showSnack("🚨 Compte expiré. Contactez l'administrateur.", red);
      return;
    }

    if (isQuotaExhausted) {
      addLog("Quota de données épuisé");
      setState(() => statut = "QUOTA ÉPUISÉ");
      showSnack("🚨 Quota de données épuisé.", red);
      return;
    }

    // Nouvelle session V2Ray : compteurs session à 0, graphique vidé pour le live
    lastUpSession = 0;
    lastDownSession = 0;
    uploadPoints.clear();
    downloadPoints.clear();

    setState(() {
      enCours = true;
      statut = "CONNEXION...";
      currentUpSpeed = 0;
      currentDownSpeed = 0;
    });
    _rotateController.repeat();
    addLog("Démarrage XB TUNNEL • Serveur verrouillé #$serverRevision");

    try {
      final ok = await v2ray.requestPermission();
      if (!ok) {
        addLog("Permission VPN Android refusée par l'utilisateur");
        setState(() {
          enCours = false;
          statut = "PERMISSION REFUSÉE";
        });
        _rotateController.stop();
        return;
      }

      // IMPORTANT : Exclure notre propre app du TUN Android pour éviter toute boucle de routage SSH
      final pkgInfo = await PackageInfo.fromPlatform();
      final effectiveBlocked = <String>{
        ...blockedApps,
        pkgInfo.packageName,
      }.toList();

      final localSocks = await SshPayloadTunnelService.instance.start(
        sshHost: sshHost,
        sshPort: sshPort,
        udpgwPort: udpgwPort,
        sshUser: sshUser,
        sshPass: sshPass,
        payload: sshPayload,
        onLog: addLog,
      );

      final xrayJson =
          SshPayloadTunnelService.instance.buildXraySshBridgeConfig(localSocks);
      HotspotProxyService.instance
          .setUpstreamPorts(httpPort: 10809, socksPort: 10808);

      addLog("Activation VPN Android TUN (tun2socks -> SSH SOCKS5:$localSocks)...");
      await v2ray.startV2Ray(
        remark: "XB TUNNEL • $sshRemark",
        config: xrayJson,
        blockedApps: effectiveBlocked,
      );
      unawaited(SshPayloadTunnelService.instance.verifyInternetReachability(addLog));
    } catch (e) {
      await _stopActiveTunnel();
      addLog("Échec connexion VPN : $e");
      if (mounted) {
        setState(() {
          enCours = false;
          estConnecte = false;
          statut = "ÉCHEC";
        });
        _rotateController.stop();
        showSnack("Échec connexion VPN : $e", red);
      }
    }
  }

  Future<void> _resetEntireApp() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text("Réinitialiser XB TUNNEL ?",
            style: TextStyle(color: text, fontWeight: FontWeight.w700)),
        content: Text(
          "Supprime les statistiques et le cache local tout en conservant votre ID ($installationId).",
          style: TextStyle(color: text2, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text("Annuler", style: TextStyle(color: text2)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: red,
              foregroundColor: Colors.white,
            ),
            child: const Text("Réinitialiser"),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    if (estConnecte || enCours) await _stopActiveTunnel();
    final p = await SharedPreferences.getInstance();
    final keepId = p.getString('installationId');
    await p.clear();
    if (keepId != null) await p.setString('installationId', keepId);

    setState(() {
      uploadTotal = 0;
      downloadTotal = 0;
      lastUpSession = 0;
      lastDownSession = 0;
      currentUpSpeed = 0;
      currentDownSpeed = 0;
      uploadPoints.clear();
      downloadPoints.clear();
      consumedBytes = 0;
      logs.clear();
      blockedApps = [];
      lastServerNotice = null;
    });
    await loadSavedConfig();
    await _syncFromVpsPanel(manual: false);
    showSnack("XB TUNNEL réinitialisé.", green);
  }

  void _copyInstallationId() {
    if (installationId.isEmpty) return;
    Clipboard.setData(ClipboardData(text: installationId));
    showSnack("ID copié : $installationId", green);
  }

  Future<void> _openWhatsAppGroup() async {
    const url =
        "https://chat.whatsapp.com/GtBg9UmAV0k0ZwyfA07NkX?s=cl&p=a&mlu=4&ilr=4&iam=2";
    final uri = Uri.parse(url);
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      await Clipboard.setData(const ClipboardData(text: url));
      if (mounted) {
        showSnack("Lien WhatsApp copié", roseAccent);
      }
    }
  }

  // ========== BUILD UI ==========
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: ValueListenableBuilder<bool>(
        valueListenable: HotspotProxyService.instance.isRunningNotifier,
        builder: (context, isHotspotActive, _) {
          return FloatingActionButton.extended(
            heroTag: 'hotspot_share_fab',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => HotspotSharePage(
                    isVpnConnected: estConnecte,
                    onLog: addLog,
                  ),
                ),
              );
            },
            backgroundColor: isHotspotActive ? green : roseAccent,
            foregroundColor: Colors.white,
            elevation: 4,
            icon: const Icon(Icons.wifi_tethering_rounded, size: 20),
            label: Text(
              isHotspotActive ? "Hotspot Actif" : "Partager VPN",
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 12.5,
              ),
            ),
          );
        },
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _buildHeader(),
                const SizedBox(height: 14),
                _buildDeviceIdCard(),
                if (lastServerNotice != null) ...[
                  const SizedBox(height: 12),
                  _buildServerNoticeBanner(),
                ],
                const SizedBox(height: 14),
                _buildModeAndSpeedBar(),
                const SizedBox(height: 22),
                _buildPowerButtonSection(),
                const SizedBox(height: 22),
                _buildQuotaAndTrafficSection(),
                const SizedBox(height: 24),
                _buildFooter(),
                const SizedBox(height: 76),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        XbShield(
          size: 38,
          isGlowing: estConnecte || enCours,
          isConnected: estConnecte,
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "XB TUNNEL",
              style: TextStyle(
                fontWeight: FontWeight.w900,
                color: text,
                fontSize: 20,
                letterSpacing: 0.4,
              ),
            ),
            Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: statusColor,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  estConnecte
                      ? "Protégé • VPN Actif"
                      : enCours
                          ? "Connexion en cours..."
                          : _isPanelSuspended
                              ? "Compte suspendu"
                              : !hasConfig
                                  ? "En attente d'activation"
                                  : "Prêt à démarrer",
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ],
            ),
          ],
        ),
        const Spacer(),
        IconButton(
          icon: Icon(Icons.info_outline_rounded, color: text2, size: 21),
          tooltip: "À propos",
          onPressed: () => _showWelcomeDialog(canDismissForever: false),
        ),
        IconButton(
          icon: Icon(Icons.terminal_rounded, color: text2, size: 21),
          tooltip: "Journaux",
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => LogsScreen(
                  logs: logs,
                  onClear: () => setState(() => logs.clear()),
                ),
              ),
            );
          },
        ),
        IconButton(
          icon: Icon(Icons.settings_rounded, color: text2, size: 21),
          tooltip: "Paramètres",
          onPressed: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => SettingsPage(
                  v2ray: v2ray,
                  installationId: installationId,
                  onCopyId: _copyInstallationId,
                ),
              ),
            );
            loadSettingsData();
          },
        ),
        PopupMenuButton<String>(
          icon: Icon(Icons.more_vert_rounded, color: text2),
          color: card,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          onSelected: (v) {
            if (v == 'sync') _syncFromVpsPanel(manual: true);
            if (v == 'whatsapp') _openWhatsAppGroup();
            if (v == 'reset_app') _resetEntireApp();
          },
          itemBuilder: (_) => [
            PopupMenuItem(
              value: 'sync',
              child: Row(
                children: [
                  Icon(Icons.sync_rounded, size: 18, color: roseAccent),
                  const SizedBox(width: 12),
                  Text("Actualiser mon compte",
                      style: TextStyle(color: text, fontSize: 13.5)),
                ],
              ),
            ),
            PopupMenuItem(
              value: 'whatsapp',
              child: Row(
                children: [
                  const Icon(Icons.chat_rounded,
                      size: 18, color: Color(0xFF25D366)),
                  const SizedBox(width: 12),
                  Text("Groupe WhatsApp",
                      style: TextStyle(color: text, fontSize: 13.5)),
                ],
              ),
            ),
            const PopupMenuDivider(),
            PopupMenuItem(
              value: 'reset_app',
              child: Row(
                children: [
                  Icon(Icons.restart_alt_rounded, size: 18, color: red),
                  const SizedBox(width: 12),
                  Text("Réinitialiser l'application",
                      style: TextStyle(
                          color: red,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildServerNoticeBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: green.withOpacity(0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: green.withOpacity(0.4)),
      ),
      child: Row(
        children: [
          Icon(Icons.sync_lock_rounded, color: green, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              lastServerNotice ?? "",
              style: TextStyle(
                color: text,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            icon: Icon(Icons.close_rounded, size: 16, color: text2),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            onPressed: () => setState(() => lastServerNotice = null),
          ),
        ],
      ),
    );
  }

  Widget _buildDeviceIdCard() {
    String subtitle;
    if (_isPanelSuspended) {
      subtitle = "Accès suspendu • Contactez l'administrateur";
    } else if (!hasConfig) {
      subtitle = "Copiez cet ID et envoyez-le pour activer votre accès";
    } else if (lockedExpireDate != null) {
      final daysLeft = lockedExpireDate!.difference(DateTime.now()).inDays;
      final d = lockedExpireDate!;
      final dateStr =
          "${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}";
      subtitle = daysLeft >= 0
          ? "Actif ($sshRemark) • Expire $dateStr (${daysLeft}j)"
          : "Expiré le $dateStr";
    } else {
      subtitle = "Actif ($sshRemark) • Configuration verrouillée";
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasConfig && !_isPanelSuspended
              ? green.withOpacity(0.45)
              : border,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: hasConfig && !_isPanelSuspended
                    ? [green, greenDark]
                    : [roseAccent, roseDark],
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Icon(
              hasConfig ? Icons.lock_rounded : Icons.vpn_key_rounded,
              color: Colors.white,
              size: 19,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasUserName ? "Compte : $_displayName" : "Mon ID Appareil",
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: text,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: text2,
                    fontSize: 11.2,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: _copyInstallationId,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: roseAccent.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: roseAccent.withOpacity(0.35)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    installationId.isEmpty ? "..." : installationId,
                    style: TextStyle(
                      color: roseAccent,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      fontFamily: 'monospace',
                    ),
                  ),
                  const SizedBox(width: 5),
                  Icon(Icons.copy_rounded, size: 13, color: roseAccent),
                ],
              ),
            ),
          ),
          const SizedBox(width: 2),
          IconButton(
            onPressed: () => _syncFromVpsPanel(manual: true),
            tooltip: "Actualiser depuis le Panel",
            icon: Icon(Icons.sync_rounded, color: roseAccent, size: 20),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          ),
        ],
      ),
    );
  }

  /// Barre unique indiquant le mode exclusif SSH - Payload + débits live
  Widget _buildModeAndSpeedBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [roseAccent, roseDark]),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.terminal_rounded,
                        size: 13, color: Colors.white),
                    SizedBox(width: 5),
                    Text(
                      modeSelectionne,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Row(
            children: [
              _speedTag(
                  Icons.arrow_upward_rounded, currentUpSpeed, roseAccent),
              const SizedBox(width: 8),
              _speedTag(Icons.arrow_downward_rounded, currentDownSpeed, green),
            ],
          ),
        ],
      ),
    );
  }

  Widget _speedTag(IconData icon, double speed, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            "${speed.toStringAsFixed(1)} KB/s",
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPowerButtonSection() {
    final bool isActive = estConnecte || enCours;
    final Color ringColor =
        estConnecte ? green : (enCours ? roseAccent : border);

    return Column(
      children: [
        GestureDetector(
          onTap: toggle,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 280),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: card,
              border: Border.all(
                color: isActive ? ringColor.withOpacity(0.65) : border,
                width: isActive ? 2.8 : 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: isActive
                      ? ringColor.withOpacity(0.28)
                      : roseAccent.withOpacity(0.10),
                  blurRadius: isActive ? 32 : 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 320),
              child: Image.asset(
                isActive ? 'assets/character_on.png' : 'assets/character_off.png',
                key: ValueKey(isActive ? 'on' : 'off'),
                width: 210,
                height: 210,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: 210,
          child: ElevatedButton.icon(
            onPressed: toggle,
            icon: Icon(
              estConnecte
                  ? Icons.stop_rounded
                  : enCours
                      ? Icons.hourglass_top_rounded
                      : Icons.play_arrow_rounded,
              size: 24,
            ),
            label: Text(
              estConnecte
                  ? "ARRÊTER"
                  : enCours
                      ? "CONNEXION..."
                      : "START",
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.4,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: estConnecte
                  ? greenDark
                  : (hasConfig && !_isPanelSuspended
                      ? roseAccent
                      : roseAccent.withOpacity(0.7)),
              foregroundColor: Colors.white,
              elevation: 4,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (estConnecte)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
            decoration: BoxDecoration(
              color: green.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: green.withOpacity(0.35)),
            ),
            child: Text(
              "Tunnel VPN  $connectionTime",
              style: TextStyle(
                color: greenDark,
                fontSize: 14,
                fontWeight: FontWeight.w800,
                fontFamily: 'monospace',
                letterSpacing: 1.0,
              ),
            ),
          ),
        const SizedBox(height: 8),
        Text(
          estConnecte
              ? "Tunnel actif ($sshRemark • Serveur #$serverRevision)"
              : enCours
                  ? "Connexion sécurisée au serveur #$serverRevision..."
                  : hasConfig
                      ? "Appuyez sur START pour vous connecter ($sshRemark)"
                      : "Envoyez votre ID ($installationId) pour activer",
          textAlign: TextAlign.center,
          style: TextStyle(
            color: estConnecte ? green : (enCours ? roseAccent : text2),
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildQuotaAndTrafficSection() {
    final totalSession = uploadTotal + downloadTotal;
    final hasQuota = dataQuotaBytes != null && dataQuotaBytes! > 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                hasQuota ? "VOLUME CONSOMMÉ" : "DATOS : ILIMITADO",
                style: TextStyle(
                  color: roseAccent,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                ),
              ),
              Text(
                formatBytes(hasQuota ? consumedBytes : totalSession),
                style: TextStyle(
                  color: text,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (hasQuota) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isQuotaExhausted ? "QUOTA ÉPUISÉ" : "Quota restant",
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isQuotaExhausted ? red : text2,
                  ),
                ),
                Text(
                  "${formatBytes(consumedBytes)} / ${formatBytes(dataQuotaBytes!)}",
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: isQuotaExhausted ? red : text,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: quotaProgress,
                minHeight: 10,
                backgroundColor: surface,
                valueColor: AlwaysStoppedAnimation<Color>(
                  isQuotaExhausted
                      ? red
                      : (quotaProgress > 0.85 ? Colors.amber : roseAccent),
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          if (uploadPoints.isNotEmpty || downloadPoints.isNotEmpty) ...[
            Text(
              "DÉBIT LIVE (KB/s)",
              style: TextStyle(
                color: roseAccent,
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.7,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 70,
              width: double.infinity,
              child: CustomPaint(
                painter: _TrafficGraphPainter(
                  uploadPoints: List.from(uploadPoints),
                  downloadPoints: List.from(downloadPoints),
                  upColor: roseAccent,
                  downColor: green,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(width: 10, height: 3, color: roseAccent),
                const SizedBox(width: 4),
                Text("Upload", style: TextStyle(fontSize: 9.5, color: text3)),
                const SizedBox(width: 14),
                Container(width: 10, height: 3, color: green),
                const SizedBox(width: 4),
                Text("Download", style: TextStyle(fontSize: 9.5, color: text3)),
              ],
            ),
          ] else ...[
            Center(
              child: Text(
                "Le graphique s'affichera dès l'ouverture du tunnel SSH",
                style: TextStyle(fontSize: 11, color: text3),
              ),
            ),
          ],
        ],
      ),
    );
  }



  Widget _buildFooter() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const XbShield(size: 14),
            const SizedBox(width: 6),
            Text(
              "powered :@kcorp-tech",
              style: TextStyle(
                color: roseAccent,
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          "XB TUNNEL Pro v3.0.0  •  Mode SSH - Payload",
          style: TextStyle(
            color: text3,
            fontSize: 10,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

// ========== PARAMÈTRES (SETTINGS) ==========
class SettingsPage extends StatefulWidget {
  final FlutterV2ray v2ray;
  final String installationId;
  final VoidCallback onCopyId;

  const SettingsPage({
    super.key,
    required this.v2ray,
    required this.installationId,
    required this.onCopyId,
  });

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  // Palette Pearl Rose (clair uniquement)
  Color get bg => const Color(0xFFFDF7FA);
  Color get card => Colors.white;
  Color get text => const Color(0xFF1E1019);
  Color get text2 => const Color(0xFF6B4C5E);
  Color get border => const Color(0xFFFBCFE8);
  Color get roseAccent => const Color(0xFFEC4899);

  Future<void> _clearAll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text("Réinitialiser XB TUNNEL ?",
            style: TextStyle(color: text, fontWeight: FontWeight.w700)),
        content: Text(
          "Supprime la configuration, les statistiques et les quotas consommés.",
          style: TextStyle(color: text2, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text("Annuler", style: TextStyle(color: text2)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFF43F5E),
              foregroundColor: Colors.white,
            ),
            child: const Text("Tout réinitialiser"),
          ),
        ],
      ),
    );
    if (ok == true) {
      try {
        await widget.v2ray.stopV2Ray();
        await SshPayloadTunnelService.instance.stop();
      } catch (_) {}

      final p = await SharedPreferences.getInstance();
      final keepId = p.getString('installationId');
      await p.clear();
      if (keepId != null) await p.setString('installationId', keepId);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        title: Text(
          "Paramètres XB TUNNEL",
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: text),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: text),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          _sectionTitle("Identifiant Appareil XB TUNNEL"),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: border),
            ),
            child: ListTile(
              leading: const XbShield(size: 28),
              title: Text(
                widget.installationId.isEmpty
                    ? "Chargement..."
                    : widget.installationId,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  fontFamily: 'monospace',
                  color: roseAccent,
                ),
              ),
              subtitle: Text(
                "Identifiant unique à envoyer à l'administrateur pour activation",
                style: TextStyle(fontSize: 11, color: text2),
              ),
              trailing: IconButton(
                icon: Icon(Icons.copy_rounded, color: roseAccent, size: 20),
                onPressed: widget.onCopyId,
              ),
            ),
          ),
          const SizedBox(height: 24),
          _sectionTitle("Maintenance", color: const Color(0xFFF43F5E)),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _clearAll,
              icon: const Icon(Icons.restart_alt_rounded, size: 22),
              label: const Text(
                "Réinitialiser l'application",
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF43F5E).withOpacity(0.12),
                foregroundColor: const Color(0xFFF43F5E),
                side: const BorderSide(color: Color(0xFFF43F5E), width: 1.2),
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 32),
          Center(
            child: Column(
              children: [
                const XbShield(size: 24),
                const SizedBox(height: 6),
                Text(
                  "XB TUNNEL Pro v3.0.0",
                  style: TextStyle(
                      color: text, fontWeight: FontWeight.w700, fontSize: 13),
                ),
                const SizedBox(height: 4),
                Text(
                  "powered :@kcorp-tech",
                  style: TextStyle(
                    color: roseAccent,
                    fontWeight: FontWeight.w800,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String t, {Color? color}) {
    return Text(
      t,
      style: TextStyle(
        color: color ?? roseAccent,
        fontWeight: FontWeight.w800,
        fontSize: 12,
        letterSpacing: 0.5,
      ),
    );
  }
}

// ========== LOGS SCREEN ==========
class LogsScreen extends StatelessWidget {
  final List<String> logs;
  final VoidCallback onClear;

  const LogsScreen({
    super.key,
    required this.logs,
    required this.onClear,
  });

  Color get bg => const Color(0xFFFDF7FA);
  Color get text => const Color(0xFF1E1019);

  Color _color(String log) {
    if (log.contains("succès") ||
        log.contains("établi") ||
        log.contains("réussie") ||
        log.contains("chargé")) {
      return const Color(0xFF10B981);
    }
    if (log.contains("Erreur") ||
        log.contains("Échec") ||
        log.contains("invalide") ||
        log.contains("refusée")) {
      return const Color(0xFFF43F5E);
    }
    if (log.contains("Payload") ||
        log.contains("SSH") ||
        log.contains("XB TUNNEL")) {
      return const Color(0xFFEC4899);
    }
    return const Color(0xFF6B4C5E);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        title: Text(
          "Logs XB TUNNEL",
          style: TextStyle(color: text, fontSize: 17, fontWeight: FontWeight.w800),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: text),
        actions: [
          if (logs.isNotEmpty)
            TextButton(
              onPressed: () {
                onClear();
                Navigator.pop(context);
              },
              child: const Text(
                "EFFACER",
                style: TextStyle(
                  color: Color(0xFFF43F5E),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
      body: logs.isEmpty
          ? const Center(
              child: Text(
                "Aucun événement enregistré",
                style: TextStyle(
                  color: Color(0xFF9D7A8F),
                  fontSize: 13,
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: logs.length,
              separatorBuilder: (_, __) => const Divider(
                height: 1,
                color: Color(0xFFFBCFE8),
              ),
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  logs[i],
                  style: TextStyle(
                    fontSize: 11.5,
                    fontFamily: 'monospace',
                    color: _color(logs[i]),
                  ),
                ),
              ),
            ),
    );
  }
}



// ========== GRAPHIQUE DE TRAFIC ==========
class _TrafficGraphPainter extends CustomPainter {
  final List<double> uploadPoints;
  final List<double> downloadPoints;
  final Color upColor;
  final Color downColor;

  _TrafficGraphPainter({
    required this.uploadPoints,
    required this.downloadPoints,
    required this.upColor,
    required this.downColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (uploadPoints.isEmpty && downloadPoints.isEmpty) return;

    // Échelle min 10 KB/s pour que de petits débits restent visibles
    final maxVal = [
      ...uploadPoints,
      ...downloadPoints,
      10.0,
    ].reduce((a, b) => a > b ? a : b);

    void drawLine(List<double> points, Color color) {
      if (points.isEmpty) return;
      final stroke = Paint()
        ..color = color.withOpacity(0.92)
        ..strokeWidth = 2.0
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final fill = Paint()
        ..color = color.withOpacity(0.12)
        ..style = PaintingStyle.fill;

      final path = Path();
      final fillPath = Path();
      final n = points.length;
      final stepX = n <= 1 ? size.width : size.width / (n - 1);

      for (int i = 0; i < n; i++) {
        final x = i * stepX;
        final y = size.height - (points[i] / maxVal) * size.height * 0.90;
        if (i == 0) {
          path.moveTo(x, y);
          fillPath.moveTo(x, size.height);
          fillPath.lineTo(x, y);
        } else {
          path.lineTo(x, y);
          fillPath.lineTo(x, y);
        }
      }
      if (n >= 1) {
        fillPath.lineTo((n - 1) * stepX, size.height);
        fillPath.close();
        canvas.drawPath(fillPath, fill);
      }
      if (n >= 2) {
        canvas.drawPath(path, stroke);
      } else if (n == 1) {
        canvas.drawCircle(
          Offset(0, size.height - (points[0] / maxVal) * size.height * 0.90),
          2.5,
          Paint()..color = color,
        );
      }
    }

    drawLine(downloadPoints, downColor);
    drawLine(uploadPoints, upColor);
  }

  @override
  bool shouldRepaint(covariant _TrafficGraphPainter oldDelegate) => true;
}

// ========== SERVICE RELAIS PROXY HOTSPOT ==========
class HotspotProxyService {
  HotspotProxyService._();
  static final HotspotProxyService instance = HotspotProxyService._();

  final ValueNotifier<bool> isRunningNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<int> activeClientsNotifier = ValueNotifier<int>(0);
  final ValueNotifier<int> relayedBytesNotifier = ValueNotifier<int>(0);

  ServerSocket? _server;
  int listenPort = 8080;
  String protocolMode = 'HTTP';
  int upstreamHttpPort = 10809;
  int upstreamSocksPort = 10808;

  bool get isRunning => isRunningNotifier.value;

  void setUpstreamPorts({required int httpPort, required int socksPort}) {
    upstreamHttpPort = httpPort;
    upstreamSocksPort = socksPort;
  }

  Future<String> detectHotspotIp() async {
    try {
      final interfaces = await NetworkInterface.list(
        includeLoopback: false,
        type: InternetAddressType.IPv4,
      );
      for (final iface in interfaces) {
        final name = iface.name.toLowerCase();
        for (final addr in iface.addresses) {
          final ip = addr.address;
          if (ip.startsWith('192.168.43.') ||
              ip.startsWith('192.168.49.') ||
              ip.startsWith('192.168.137.')) {
            return ip;
          }
          if ((name.contains('ap') ||
                  name.contains('swlan') ||
                  name.contains('rndis')) &&
              ip.startsWith('192.168.')) {
            return ip;
          }
        }
      }
      for (final iface in interfaces) {
        final name = iface.name.toLowerCase();
        if (name.contains('tun') || name.contains('rmnet')) continue;
        for (final addr in iface.addresses) {
          final ip = addr.address;
          if (ip.startsWith('192.168.') || ip.startsWith('10.')) return ip;
        }
      }
    } catch (_) {}
    return '192.168.43.1';
  }

  Future<void> start({required int port, required String mode}) async {
    await stop();
    listenPort = port;
    protocolMode = mode;
    _server = await ServerSocket.bind(InternetAddress.anyIPv4, listenPort, shared: true);
    isRunningNotifier.value = true;
    _server!.listen(
      (Socket client) => _handleClient(client),
      onError: (_) {},
      onDone: () => isRunningNotifier.value = false,
    );
  }

  Future<void> _handleClient(Socket client) async {
    activeClientsNotifier.value = activeClientsNotifier.value + 1;
    Socket? upstream;
    bool closed = false;

    void closeBoth() {
      if (closed) return;
      closed = true;
      activeClientsNotifier.value =
          (activeClientsNotifier.value - 1).clamp(0, 9999);
      try {
        client.destroy();
      } catch (_) {}
      try {
        upstream?.destroy();
      } catch (_) {}
    }

    try {
      final targetPort =
          protocolMode == 'SOCKS5' ? upstreamSocksPort : upstreamHttpPort;
      upstream = await Socket.connect(
        InternetAddress.loopbackIPv4,
        targetPort,
        timeout: const Duration(seconds: 6),
      );
      client.listen(
        (Uint8List data) {
          relayedBytesNotifier.value = relayedBytesNotifier.value + data.length;
          try {
            upstream?.add(data);
          } catch (_) {
            closeBoth();
          }
        },
        onError: (_) => closeBoth(),
        onDone: closeBoth,
        cancelOnError: true,
      );
      upstream.listen(
        (Uint8List data) {
          relayedBytesNotifier.value = relayedBytesNotifier.value + data.length;
          try {
            client.add(data);
          } catch (_) {
            closeBoth();
          }
        },
        onError: (_) => closeBoth(),
        onDone: closeBoth,
        cancelOnError: true,
      );
    } catch (_) {
      closeBoth();
    }
  }

  Future<void> stop() async {
    try {
      await _server?.close();
    } catch (_) {}
    _server = null;
    isRunningNotifier.value = false;
    activeClientsNotifier.value = 0;
  }
}

// ========== PAGE PARTAGE VPN VIA HOTSPOT ==========
class HotspotSharePage extends StatefulWidget {
  final bool isVpnConnected;
  final Function(String) onLog;

  const HotspotSharePage({
    super.key,
    required this.isVpnConnected,
    required this.onLog,
  });

  @override
  State<HotspotSharePage> createState() => _HotspotSharePageState();
}

class _HotspotSharePageState extends State<HotspotSharePage> {
  final TextEditingController _portCtrl = TextEditingController(text: '8080');
  String _hotspotIp = '192.168.43.1';
  String _protocolMode = 'HTTP';
  bool _detectingIp = false;

  // Palette Pearl Rose (clair uniquement)
  Color get bg => const Color(0xFFFDF7FA);
  Color get card => Colors.white;
  Color get surface => const Color(0xFFFCE7F3).withOpacity(0.55);
  Color get text => const Color(0xFF1E1019);
  Color get text2 => const Color(0xFF6B4C5E);
  Color get border => const Color(0xFFFBCFE8);
  Color get roseAccent => const Color(0xFFEC4899);
  Color get green => const Color(0xFF10B981);

  @override
  void initState() {
    super.initState();
    _loadPrefsAndIp();
  }

  Future<void> _loadPrefsAndIp() async {
    final p = await SharedPreferences.getInstance();
    final savedPort = p.getInt('hotspot_proxy_port') ?? 8080;
    final savedMode = p.getString('hotspot_proxy_mode') ?? 'HTTP';
    if (mounted) {
      setState(() {
        _portCtrl.text = savedPort.toString();
        _protocolMode = savedMode == 'SOCKS5' ? 'SOCKS5' : 'HTTP';
      });
    }
    await _refreshIp();
  }

  Future<void> _refreshIp() async {
    if (mounted) setState(() => _detectingIp = true);
    final ip = await HotspotProxyService.instance.detectHotspotIp();
    if (mounted) {
      setState(() {
        _hotspotIp = ip;
        _detectingIp = false;
      });
    }
  }

  Future<void> _toggleHotspotRelay() async {
    final service = HotspotProxyService.instance;
    if (service.isRunning) {
      await service.stop();
      widget.onLog("Partage Hotspot VPN arrêté");
      return;
    }
    final parsedPort = int.tryParse(_portCtrl.text.trim());
    if (parsedPort == null || parsedPort < 1024 || parsedPort > 65535) return;

    final p = await SharedPreferences.getInstance();
    await p.setInt('hotspot_proxy_port', parsedPort);
    await p.setString('hotspot_proxy_mode', _protocolMode);
    await service.start(port: parsedPort, mode: _protocolMode);
    await _refreshIp();
    widget.onLog("Partage Hotspot actif sur $_hotspotIp:$parsedPort ($_protocolMode)");
  }

  @override
  void dispose() {
    _portCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        title: Row(
          children: [
            const XbShield(size: 26),
            const SizedBox(width: 10),
            Text("Partage VPN via Hotspot",
                style: TextStyle(
                    fontSize: 16.5, fontWeight: FontWeight.w800, color: text)),
          ],
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: text),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: ValueListenableBuilder<bool>(
          valueListenable: HotspotProxyService.instance.isRunningNotifier,
          builder: (context, isRunning, _) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: card,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                        color: isRunning ? green.withOpacity(0.5) : border),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.wifi_tethering_rounded,
                          size: 40, color: isRunning ? green : roseAccent),
                      const SizedBox(height: 10),
                      Text(
                        isRunning
                            ? "Relais Hotspot Actif ($_hotspotIp:${_portCtrl.text})"
                            : "Partager XB TUNNEL via Hotspot",
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: text),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _toggleHotspotRelay,
                          icon: Icon(isRunning
                              ? Icons.stop_circle_rounded
                              : Icons.play_circle_fill_rounded),
                          label: Text(isRunning
                              ? "Arrêter le partage"
                              : "Activer le partage"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isRunning
                                ? const Color(0xFFF43F5E)
                                : roseAccent,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _detectingIp
                            ? "Détection IP..."
                            : "Hôte Proxy : $_hotspotIp",
                        style: TextStyle(
                            color: roseAccent,
                            fontWeight: FontWeight.w800,
                            fontFamily: 'monospace'),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _portCtrl,
                        enabled: !isRunning,
                        keyboardType: TextInputType.number,
                        style: TextStyle(color: text, fontFamily: 'monospace'),
                        decoration: InputDecoration(
                          labelText: "Port Proxy",
                          filled: true,
                          fillColor: surface,
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
