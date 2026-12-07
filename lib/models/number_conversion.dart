class PlaceStep {
  const PlaceStep(this.digit, this.power, this.product, this.sum);
  final int digit, power;
  final BigInt product, sum;
}
class DivisionStep {
  const DivisionStep(this.value, this.quotient, this.remainder, this.accumulated);
  final BigInt value, quotient;
  final int remainder;
  final String accumulated;
}
class NumberConversion {
  NumberConversion(this.inputBase, this.outputBase, this.value, List<PlaceStep> places, List<DivisionStep> divisions)
      : places = List.unmodifiable(places), divisions = List.unmodifiable(divisions);
  final int inputBase, outputBase;
  final BigInt value;
  final List<PlaceStep> places;
  final List<DivisionStep> divisions;
  String inBase(int base) => value.toRadixString(base).toUpperCase();
}
