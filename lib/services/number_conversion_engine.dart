import '../models/number_conversion.dart';

NumberConversion convertNumber(String input, int from, int to) {
  const bases = [2, 8, 10, 16];
  if (!bases.contains(from) || !bases.contains(to) || input.isEmpty || !RegExp(r'^[0-9a-fA-F]+$').hasMatch(input)) {
    throw const FormatException('진법에 맞는 0 이상의 정수를 입력하세요.');
  }
  final chars = input.toUpperCase().split('');
  var sum = BigInt.zero;
  final places = <PlaceStep>[];
  for (var i = 0; i < chars.length; i++) {
    final digit = int.parse(chars[i], radix: 16);
    if (digit >= from) throw const FormatException('입력 진법에서 사용할 수 없는 숫자입니다.');
    final power = chars.length - i - 1;
    final product = BigInt.from(digit) * BigInt.from(from).pow(power);
    sum += product;
    if (sum > BigInt.from(4294967295)) throw const FormatException('32비트 범위를 초과했습니다.');
    places.add(PlaceStep(digit, power, product, sum));
  }
  final divisions = <DivisionStep>[];
  var n = sum;
  var accumulated = '';
  do {
    final quotient = n ~/ BigInt.from(to);
    final remainder = (n % BigInt.from(to)).toInt();
    accumulated = remainder.toRadixString(16).toUpperCase() + accumulated;
    divisions.add(DivisionStep(n, quotient, remainder, accumulated));
    n = quotient;
  } while (n > BigInt.zero);
  return NumberConversion(from, to, sum, places, divisions);
}
