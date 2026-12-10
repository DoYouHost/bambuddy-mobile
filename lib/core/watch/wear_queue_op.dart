/// What the watch can ask of the print queue. Travels as the `op` of the three
/// queue actions of the relay (`wear_rpc.dart`), whose retry class it picks.
enum WearQueueOp {
  list,
  history,
  mapping,
  reorder,
  start,
  saveMapping,
  cancel,
  stop,
  delete,
  duplicate,
  resumePrinter,
  resumeModel,
  clearHistory,
  rereadAms;

  bool get isRead => this == list || this == history || this == mapping;
}
