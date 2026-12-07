class CrcStep {
  CrcStep(this.index, this.before, this.after, this.applied);
  final int index;
  final String before, after;
  final bool applied;
}
class CrcResult {
  CrcResult(this.data, this.polynomial, this.remainder, List<CrcStep> steps) : steps = List.unmodifiable(steps);
  final String data, polynomial, remainder;
  final List<CrcStep> steps;
  String get codeword => data + remainder;
}
