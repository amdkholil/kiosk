import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/features/kiosk/data/crm/dio_transport.dart';
import 'package:rebuild_flutter/features/kiosk/data/crm/http_transport.dart';

const String _testCertPem = '''
-----BEGIN CERTIFICATE-----
MIIDGjCCAgKgAwIBAgIUQ1FB1ymVZQwpa7KOZgu6huuiPsQwDQYJKoZIhvcNAQEL
BQAwFDESMBAGA1UEAwwJMTI3LjAuMC4xMB4XDTI2MTIyMjExMjU1MVoXDTM2MTIx
OTExMjU1MVowFDESMBAGA1UEAwwJMTI3LjAuMC4xMIIBIjANBgkqhkiG9w0BAQEF
AAOCAQ8AMIIBCgKCAQEAlZKDzsWkIBodSb/vaEk8C/c6hkI8Iw9W5hO+sAFYJoyY
334jqiT0bFdaP6dFbYWyS1lKTRFZLOvPvePOVAgErTZkovKX0t7qVAjXTc7hplku
JvFVnss0emIS5m+EGuUculGyb69IldcPNjE6wjb4dE1J26hl5N2SxUgp1wFCR6qe
MnRvzDr9CKZAplQWtNAjneFwMfwfVyECph90CXQUQaKB7VyqzyQPs+EM6Una3AP6
CFxHOOTYdlRtOndMnJ8KN4BI8vBjG903so6XGC38hes24dIdV7HRhIhKhK6UK6om
OyAJEbKFTtaPz2eGueS5A34+nBiObE3Us7Az3GPibQIDAQABo2QwYjAdBgNVHQ4E
FgQUpWLyA+M3E/sVT9agjMJe73ZbEEUwHwYDVR0jBBgwFoAUpWLyA+M3E/sVT9ag
jMJe73ZbEEUwDwYDVR0TAQH/BAUwAwEB/zAPBgNVHREECDAGhwR/AAABMA0GCSqG
SIb3DQEBCwUAA4IBAQAPMAi87I4rnhSwiv3KB4Gdyy05TVDD0zn6zhf7Xs4OWQyt
wfRY8OBdXDmDDgkV1BFWULUCydcm3I/OHGGN6Y+kJwVw+FxGYDdq1r+RLse7jT37
lgj8l5tYsSlZ7LQ/SM/odLiei2LZTjEa6VM0GsdFKC4dlDfFOFbC4n5urhnLBnk0
53X/7ocRms3UY50jrWPArVzywSXri7J0Bo5HWnZiz9rCyWXcjjakm8ZK7s2EAVQi
zVTTfhNP7aaAnBKraw/RdYcm2zW3scw6Ss/9XqFgaRec0v95nOo5H57nZz/PDNwZ
9QBbgiAJBNkmIl1IqwC5hEU57Aukmrr8UkLP1nzC
-----END CERTIFICATE-----
''';

const String _testKeyPem = '''
-----BEGIN PRIVATE KEY-----
MIIEvAIBADANBgkqhkiG9w0BAQEFAASCBKYwggSiAgEAAoIBAQCVkoPOxaQgGh1J
v+9oSTwL9zqGQjwjD1bmE76wAVgmjJjffiOqJPRsV1o/p0VthbJLWUpNEVks68+9
485UCAStNmSi8pfS3upUCNdNzuGmWS4m8VWeyzR6YhLmb4Qa5Ry6UbJvr0iV1w82
MTrCNvh0TUnbqGXk3ZLFSCnXAUJHqp4ydG/MOv0IpkCmVBa00COd4XAx/B9XIQKm
H3QJdBRBooHtXKrPJA+z4QzpSdrcA/oIXEc45Nh2VG06d0ycnwo3gEjy8GMb3Tey
jpcYLfyF6zbh0h1XsdGEiEqErpQrqiY7IAkRsoVO1o/PZ4a55LkDfj6cGI5sTdSz
sDPcY+JtAgMBAAECggEAFb6p9mzh1j/tq5vhipQBDI1J/xxQgVlYzRSoR46+ecY9
cFp2hWUfesO9TV08WPaTq+Qkiu0/fWof9s+QXsOWqHbsrQrfOysovoRVhsyRnh0/
ei5iP/ZzX+pzrHggaMePxF+dtSJyx0PvhHWmQPd8ae4Vk39ZJut2i8NYv9cBQ4lH
1aqhca821R96LE+q0Ui4VxmDAKb9IMa1EDPdhw0xJGGaJla2TTe1Lae4YEllb7qU
peJwA0F6ZQGYGuHFJtUCa98WEY0McwqilRDpHG2CmR8E6b7GdqVDnKbJO9GQJels
pjKXRMzsDvHyLO1IM3LzZiYfq1CytszjkZ5UxMutmQKBgQDFte8NRYyVZmaC4W81
pRAXUZL3kmBfhvWl+UY7zkbHDmK+PhgmAF3QPfRQPTPJnQOxBLQWCWrMq7YFBTqE
uIZxTkpTWcS9qjDjd1BeEjCKLq86C6gPKBYpGSIsUj95Aur+voTDabOcW0J3kD5i
9k2emqj5KOILqoO5DB2WOMG7pQKBgQDBq1/koVS5BiVZHEvNvMV3Ksxc0r14Cgyk
Sjb6qdEu4G7AIgBh2mpD233qWxiYAO1D7icjDc9ua70DsuZbLT++xAYnjqzPyy9A
ROcRmrgvR3qy3bx6fx7RcaDlj7HUQnOY6ROUE3Pk55FnkuRaF+oGTVvqiLtUX+dD
p8pU2RVxKQKBgCLAEo9TnR0ZTYVNmF1mcMiYdut61+OSdhTBFp4maHxOQ/7KLTZo
tBSI/ysnRrX2GhMAD6Mb7qCgwbJqM9nmEQNTTm8OBS2M/2DLtN2D9vIiuHvMVrKr
ShHZMA94OV3MrH8v/2fVaVNfGvSm7sA4KHZrGq4IiIqiYtqgjYa83RhdAoGATVmk
CA2DaA6TVh7eC8LMX0cBrkUhFVN2LxvRD5ZJjN5ofWZXHr38WTPN+478qKEeIlZ4
3SBD68cuC88k/993qTpjduMeFDQDoDikzTwtOfzjfZLgF1C0P1SRvX4BuVP9FWJp
xmdqj08JnQNnHrCUcIXvIyIPJ6jSFgxq3C6DyNkCgYByoN1fPLfrKZkpEI/O+bir
RrBUVXL6CaWJyKsRxhd8WbzIWdcgUcbLyx1tZ03lFm7G2rD+BgifQSy6STaOmHVE
H04tbf2WyNCpMV2hWmiSCoLM/4UWQjaVAWT3P7tFn2lj2MTzKQle9PpcBbmQv8bz
jLc9rLIcoXUydRrQjS18uw==
-----END PRIVATE KEY-----
''';

void main() {
  late HttpServer server;
  late Uri url;

  setUp(() async {
    final context = SecurityContext()
      ..useCertificateChainBytes(utf8.encode(_testCertPem))
      ..usePrivateKeyBytes(utf8.encode(_testKeyPem));
    server = await HttpServer.bindSecure(
      InternetAddress.loopbackIPv4,
      0,
      context,
    );
    server.listen((request) async {
      request.response
        ..statusCode = 200
        ..write('ok');
      await request.response.close();
    });
    url = Uri.parse('https://127.0.0.1:${server.port}/probe');
  });

  tearDown(() async {
    await server.close(force: true);
  });

  test('tanpa skipTlsVerify sertifikat self-signed ditolak', () async {
    final transport = DioTransport(
      connectTimeout: const Duration(seconds: 2),
    );

    await expectLater(
      transport.get(url, timeout: const Duration(seconds: 2)),
      throwsA(isA<TransportConnectionException>()),
    );
  });

  test('skipTlsVerify true menerima sertifikat self-signed dan HTTP 200', () async {
    final transport = DioTransport(
      connectTimeout: const Duration(seconds: 2),
      skipTlsVerify: true,
    );

    final response = await transport.get(
      url,
      timeout: const Duration(seconds: 2),
    );

    expect(response.statusCode, 200);
    expect(response.body, contains('ok'));
  });
}
