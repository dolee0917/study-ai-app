class SubnetResult {
  const SubnetResult(this.ip, this.prefix, this.mask, this.network, this.broadcast, this.firstHost, this.lastHost, this.total, this.hosts);
  final BigInt ip, mask, network;
  final BigInt? broadcast, firstHost, lastHost;
  final int prefix;
  final BigInt total, hosts;
}
String ipv4String(BigInt value) => [for (var i = 3; i >= 0; i--) ((value >> (i * 8)) & BigInt.from(255)).toString()].join('.');
String ipv4Bits(BigInt value) => value.toRadixString(2).padLeft(32, '0');
