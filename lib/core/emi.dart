class Installment {
  final int principal, interest;
  const Installment(this.principal, this.interest);
}

List<Installment> schedule(
  int principal,
  int annualBasisPoints,
  int months, {
  int? customEmi,
}) {
  if (principal <= 0 ||
      annualBasisPoints < 0 ||
      annualBasisPoints > 100000 ||
      months < 1 ||
      months > 600 ||
      (customEmi != null && customEmi <= 0)) {
    throw const FormatException();
  }
  final p = BigInt.from(principal),
      rate = BigInt.from(annualBasisPoints),
      base = BigInt.from(120000);
  BigInt round(BigInt a, BigInt b) => (a + (b ~/ BigInt.two)) ~/ b;
  final factor = (base + rate).pow(months);
  final emi = customEmi != null
      ? BigInt.from(customEmi)
      : rate == BigInt.zero
      ? round(p, BigInt.from(months))
      : round(p * rate * factor, base * (factor - base.pow(months)));
  var remaining = p;
  final result = <Installment>[];
  for (var i = 1; i <= (customEmi == null ? months : 600); i++) {
    final interest = round(remaining * rate, base);
    var reduction = customEmi == null && i == months
        ? remaining
        : emi - interest;
    // Do not hide negative amortization behind an artificially large final EMI.
    if (customEmi != null && reduction <= BigInt.zero) {
      throw const FormatException();
    }
    if (reduction < BigInt.zero) reduction = BigInt.zero;
    if (reduction > remaining) reduction = remaining;
    if (!(interest + reduction).isValidInt) throw const FormatException();
    result.add(Installment(reduction.toInt(), interest.toInt()));
    remaining -= reduction;
    if (customEmi != null && remaining == BigInt.zero) break;
  }
  if (remaining != BigInt.zero) throw const FormatException();
  return result;
}
