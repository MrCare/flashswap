// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import "forge-std/Script.sol";
import "../src/MyToken.sol";
import "../src/FlashSwapArbitrage.sol";

contract DeployScript is Script {
    address constant FACTORY = 0xF62c03E08ada871A0bEb309762E260a7a6a880E6;
    address constant ROUTER = 0xeE567Fe1712Faf6149d80dA1E6934E354124CfE3;
    
    function run() external {
        vm.startBroadcast();
        
        // Deploy tokens
        MyToken tokenA = new MyToken("TokenA", "TKA", 1000000);
        MyToken tokenB = new MyToken("TokenB", "TKB", 1000000);
        MyToken tokenC = new MyToken("TokenC", "TKC", 1000000);
        
        console.log("TokenA deployed:", address(tokenA));
        console.log("TokenB deployed:", address(tokenB));
        console.log("TokenC deployed:", address(tokenC));
        
        // Deploy arbitrage contract
        FlashSwapArbitrage arbitrage = new FlashSwapArbitrage(
            address(tokenA), 
            address(tokenB), 
            address(tokenC)
        );
        
        console.log("Arbitrage deployed:", address(arbitrage));
        
        // Create pairs
        address pairAB = IUniswapV2Factory(FACTORY).createPair(address(tokenA), address(tokenB));
        address pairBC = IUniswapV2Factory(FACTORY).createPair(address(tokenB), address(tokenC));
        address pairCA = IUniswapV2Factory(FACTORY).createPair(address(tokenC), address(tokenA));
        address pairAETH = IUniswapV2Factory(FACTORY).createPair(address(tokenA), 0xfFf9976782d46CC05630D1f6eBAb18b2324d6B14);
        
        console.log("PairAB:", pairAB);
        console.log("PairBC:", pairBC);
        console.log("PairCA:", pairCA);
        console.log("PairA-ETH:", pairAETH);
        
        vm.stopBroadcast();
    }
}
