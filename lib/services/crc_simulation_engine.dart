import '../models/crc_simulation.dart';
void validatePolynomial(String polynomial) {
  if (!RegExp(r'^1[01]{0,7}1$').hasMatch(polynomial)) throw const FormatException('생성 다항식은 처음과 끝이 1인 2~9비트여야 합니다.');
}
(String, List<CrcStep>) divideCrc(String bits, String polynomial) {
  validatePolynomial(polynomial);
  if (!RegExp(r'^[01]+$').hasMatch(bits) || bits.length < polynomial.length - 1) throw const FormatException('0과 1로 이루어진 비트열을 입력하세요.');
  final work = bits.split('');
  final steps = <CrcStep>[];
  for (var i = 0; i <= work.length - polynomial.length; i++) {
    final before = work.join();
    final applied = work[i] == '1';
    if (applied) { for (var j = 0; j < polynomial.length; j++) { work[i+j] = work[i+j] == polynomial[j] ? '0' : '1'; } }
    steps.add(CrcStep(i, before, work.join(), applied));
  }
  return (work.sublist(work.length - polynomial.length + 1).join(), steps);
}
CrcResult generateCrc(String data, String polynomial) {
  validatePolynomial(polynomial);
  if (!RegExp(r'^[01]{1,32}$').hasMatch(data)) throw const FormatException('원본 데이터는 0과 1로 구성된 1~32비트여야 합니다.');
  final division = divideCrc(data + ('0' * (polynomial.length - 1)), polynomial);
  return CrcResult(data, polynomial, division.$1, division.$2);
}
