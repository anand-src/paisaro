import 'dart:convert';
import 'dart:io';

import 'package:flutter_driver/flutter_driver.dart';
import 'package:integration_test/common.dart';

Future<void> main() async {
  final driver = await FlutterDriver.connect();
  final service = driver.serviceClient;
  final isolate = driver.appIsolate.id!;
  final path =
      Platform.environment['PAISARO_PROFILE_OUTPUT'] ??
      'docs/tester-evidence/profile.json';
  final diagnostic = Platform.environment['PAISARO_WIDGET_TRACE'] == 'true';
  final evidence = <String, dynamic>{
    'mode': 'profile',
    'widget_tracing': diagnostic,
    'device':
        Platform.environment['PAISARO_PROFILE_DEVICE'] ??
        'Android x86_64 QA emulator with SwiftShader',
  };
  await File(path).parent.create(recursive: true);
  var passed = false;
  try {
    try {
      await service.setFlag('profiler', 'true');
    } catch (error) {
      evidence['cpu_enable_error'] = error.toString();
    }
    if (diagnostic) {
      await service.callServiceExtension(
        'ext.flutter.profileWidgetBuilds',
        isolateId: isolate,
        args: {'enabled': 'true'},
      );
    }
    evidence['memory_before'] = (await service.getAllocationProfile(isolate))
        .memoryUsage
        ?.toJson();
    final start = (await service.getVMTimelineMicros()).timestamp!;
    late Response result;
    final timeline = await driver.traceAction(
      () async {
        result = Response.fromJson(
          await driver.requestData(null, timeout: const Duration(minutes: 5)),
        );
      },
      streams: [
        TimelineStream.dart,
        TimelineStream.embedder,
        TimelineStream.gc,
      ],
    );
    final end = (await service.getVMTimelineMicros()).timestamp!;
    evidence['frames'] = result.data;
    evidence['failures'] = result.formattedFailureDetails;
    evidence['memory_after'] = (await service.getAllocationProfile(isolate))
        .memoryUsage
        ?.toJson();
    try {
      final cpu = await service.getCpuSamples(isolate, start, end - start);
      await File('$path.cpu.json').writeAsString(jsonEncode(cpu.toJson()));
      evidence['cpu_samples'] = cpu.sampleCount;
    } catch (error) {
      evidence['cpu_capture_error'] = error.toString();
    }
    await File('$path.timeline.json').writeAsString(jsonEncode(timeline.json));
    evidence['timeline_events'] = timeline.events?.length ?? 0;
    passed = result.allTestsPassed;
  } finally {
    await File(path).parent.create(recursive: true);
    await File(path)
        .writeAsString(const JsonEncoder.withIndent('  ').convert(evidence));
    await driver.close();
  }
  if (!passed) exitCode = 1;
}
