import '../models/subnetting.dart';
SubnetResult calculateSubnet(String input, int prefix) {
  if (prefix < 0 || prefix > 32 || !RegExp(r'^\d+\.\d+\.\d+\.\d+$').hasMatch(input)) throw const FormatException('IPv4 주소와 프리픽스 0~32를 확인하세요.');
  final octets = input.split('.').map(int.tryParse).toList();
  if (octets.any((n) => n == null || n > 255)) throw const FormatException('각 옥텟은 0~255 정수여야 합니다.');
  var ip = BigInt.zero;
  for (final value in octets) { ip = (ip << 8) | BigInt.from(value!); }
  final all = (BigInt.one << 32) - BigInt.one;
  final hostBits = 32 - prefix;
  final total = BigInt.one << hostBits;
  final mask = all ^ (total - BigInt.one);
  final network = ip & mask;
  final end = network | (all ^ mask);
  final first = prefix >= 31 ? network : network + BigInt.one;
  final last = prefix >= 31 ? end : end - BigInt.one;
  return SubnetResult(ip, prefix, mask, network, prefix >= 31 ? null : end, first, last, total, prefix >= 31 ? total : total - BigInt.two);
}
