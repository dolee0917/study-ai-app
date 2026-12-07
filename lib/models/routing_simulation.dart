class RoutingChange {
  const RoutingChange(this.router, this.destination, this.via, this.oldCost, this.newCost, this.linkCost, this.neighborCost, this.oldHop, this.newHop);
  final int router, destination, via, newCost, linkCost, neighborCost;
  final int? oldCost, oldHop, newHop;
}
class RoutingRound {
  RoutingRound(this.round, List<List<int?>> costs, List<List<int?>> hops, List<RoutingChange> changes)
    : costs = List.unmodifiable(costs.map((row) => List<int?>.unmodifiable(row))),
      hops = List.unmodifiable(hops.map((row) => List<int?>.unmodifiable(row))), changes = List.unmodifiable(changes);
  final int round;
  final List<List<int?>> costs, hops;
  final List<RoutingChange> changes;
}
class DistanceVectorResult {
  DistanceVectorResult(List<RoutingRound> rounds, this.converged) : rounds = List.unmodifiable(rounds);
  final List<RoutingRound> rounds;
  final bool converged;
  RoutingRound get last => rounds.last;
}
