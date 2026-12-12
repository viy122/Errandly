abstract final class WalletRates {
  static const topUpPesos = 100.0;
  static const topUpCoins = 100.0;
  static const cashOutCoins = 100.0;
  static const cashOutPesos = 100.0;
  static double coinsForTopUp(double pesos) => (pesos * 100).round() / 100;
  static double pesosForCashOut(double coins) => (coins * 100).round() / 100;
  static double serviceFee(double runnerFee) =>
      runnerFee <= 50 ? 5 : (runnerFee * 10).round() / 100;
}
