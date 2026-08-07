// Dart consumer of oresoftware/flags-2-env.
//
// Asserts the contract in EXPECTED.md. Exits non-zero on the first
// disagreement, which is what makes `docker run` the whole test.

import 'dart:io';

import 'package:flags2env/flags2env.dart';

const _defaults = <String, String>{
  'PORT': '3000',
  'DEBUG': 'false',
  'APP_ENV': 'development',
  'COLOR': 'true',
};

const _overridden = <String, String>{
  'PORT': '8181',
  'DEBUG': 'true',
  'APP_ENV': 'production',
  'COLOR': 'true',
};

class _Case {
  const _Case(this.label, this.flags, this.expected);
  final String label;
  final List<String> flags;
  final Map<String, String> expected;
}

bool _same(Map<String, String> a, Map<String, String> b) {
  if (a.length != b.length) return false;
  for (final entry in a.entries) {
    if (b[entry.key] != entry.value) return false;
  }
  return true;
}

void main(List<String> args) {
  final config = args.isNotEmpty ? args.first : '.cli-flags.toml';

  // The Dart client takes the library path as an argument; the Dockerfile
  // exports FLAGS2ENV_NATIVE_LIB for consistency with the other FFI clients, so
  // honour it when it is set.
  final library = Platform.environment['FLAGS2ENV_NATIVE_LIB'] ??
      '.vendor/.zed/oresoftware/flags-2-env/build/libflags2env.so';

  final f2e = Flags2Env.load(library);

  final negated = Map<String, String>.from(_defaults)..['COLOR'] = 'false';

  final cases = <_Case>[
    const _Case('defaults', <String>[], _defaults),
    const _Case('long flags', ['--port', '8181', '--debug=t', '--mode', 'production'], _overridden),
    const _Case('short flags', ['-p', '8181', '-d', '1', '--env', 'production'], _overridden),
    const _Case('long aliases', ['--listen-port', '8181', '--debug', '1', '--mode', 'production'],
        _overridden),
    const _Case('joined by =', ['--port=8181', '--debug=yes', '--mode=production'], _overridden),
    _Case('negation', const ['--no-color'], negated),
  ];

  var failures = 0;

  for (final testCase in cases) {
    final got = f2e.parse(['demo', ...testCase.flags], configPath: config);
    final ok = _same(testCase.expected, got);
    if (!ok) failures++;

    stdout.writeln(
        '${(ok ? 'ok' : 'FAIL').padRight(4)} ${testCase.label.padRight(13)} demo ${testCase.flags.join(' ')}');
    for (final key in testCase.expected.keys.toList()..sort()) {
      stdout.writeln('       $key=${got[key] ?? '<missing>'}');
    }
    if (!ok) {
      stderr.writeln('       expected ${testCase.expected}');
      stderr.writeln('       got      $got');
    }
  }

  if (failures > 0) {
    stderr.writeln('\ndart-app: $failures of ${cases.length} cases disagree with the contract');
    exit(1);
  }

  stdout.writeln('\ndart-app OK: ${cases.length} cases, via dart:ffi into oresoftware/flags-2-env');
}
