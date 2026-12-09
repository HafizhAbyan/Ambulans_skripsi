/// Optional runtime hook for cloud demo reset and realtime table change events.
class DemoControlService {
  const DemoControlService({
    this.onResetDemoData,
    this.tableChanges = const Stream<String>.empty(),
  });

  final Future<void> Function()? onResetDemoData;
  final Stream<String> tableChanges;

  bool get canReset => onResetDemoData != null;
}
