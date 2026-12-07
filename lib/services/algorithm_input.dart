List<int> parseAlgorithmArray(String input, int maxLength) {
  if (!RegExp(r'^\s*-?\d+(?:\s*(?:,\s*|\s+)-?\d+)*\s*$').hasMatch(input)) throw const FormatException('정수를 쉼표 또는 공백으로 구분해 입력하세요.');
  final values = input.trim().split(RegExp(r'[,\s]+')).map(int.parse).toList();
  if (values.length > maxLength || values.any((v) => v < -999 || v > 999)) throw FormatException('원소는 1~$maxLength개, 값은 -999~999입니다.');
  return values;
}
