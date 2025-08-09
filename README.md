<!--
 * @Author: Mr.Car
 * @Date: 2025-08-09 23:59:27
-->
### 闪电贷交易套利

基于 Foundry + Sepolia 测试网的 Uniswap V2 闪电兑换套利系统：通过从 A-ETH 池闪电借贷 0.01 TokenA，在人工创建的价格差异池（A→B→C→A）中执行三跳套利，使用官方 getAmountsIn 精确计算还款金额，最终实现 7.885 TokenA 的套利收益，完整验证了闪电贷的无风险套利机制。

```Shell
(base) ➜  flashswap git:(main) ✗ forge test --match-test testArbitrage -vv
[⠊] Compiling...
No files changed, compilation skipped

Ran 1 test for test/FlashSwapArbitrage.t.sol:FlashSwapArbitrageTest
[PASS] testArbitrage() (gas: 376948)
Logs:
  PairAB token0: 0x2e234DAe75C793f67A35089C9d99245E1C58470b
  PairAB token1: 0x5615dEB798BB3E4dFa0139dFa1b3D433Cc23b72f
  TokenA: 0x5615dEB798BB3E4dFa0139dFa1b3D433Cc23b72f
  TokenB: 0x2e234DAe75C793f67A35089C9d99245E1C58470b
  Setup completed - All pairs created
  TokenA address: 0x5615dEB798BB3E4dFa0139dFa1b3D433Cc23b72f
  TokenB address: 0x2e234DAe75C793f67A35089C9d99245E1C58470b
  TokenC address: 0xF62849F9A0B5Bf2913b396098F7c7019b51A820a
  WETH address: 0xfFf9976782d46CC05630D1f6eBAb18b2324d6B14
  PairAB: 0x4eCA1807453387a954961065DEc78d438b3c81F1
  PairBC: 0x142ADC5c1fdAF44Ebb51990FcDD0FeB41BCeb664
  PairCA: 0x79AF9ffBD0162Aab911b108f25d9640B2f6dbcE6
  PairA-ETH: 0x8C4c7B65640b0b487Ad15bA745fE072336FBa273
  === Price Analysis ===
  PairAB reserves (A/B): 20000000000000000000000 10000000000000000000000
  PairBC reserves (B/C): 10000000000000000000000 10000000000000000000000
  PairCA reserves (C/A): 50000000000000000000000 10000000000000000000000
  === Executing Flash Swap Arbitrage ===
  Expected arbitrage: 1A -> 2B -> 2C -> 10A = 1000% profit!
  Initial balance: 0
  Borrowing amount: 10000000000000000
  Borrowing from A-ETH pair, amount0Out: 10000000000000000 amount1Out: 0
  Final balance: 8885083038664684239421
  SUCCESS Arbitrage profit: 7885083038664684239421

Suite result: ok. 1 passed; 0 failed; 0 skipped; finished in 18.53s (2.08ms CPU time)

Ran 1 test suite in 18.53s (18.53s CPU time): 1 tests passed, 0 failed, 0 skipped (1 total tests)
```