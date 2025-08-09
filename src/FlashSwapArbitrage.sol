// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";

interface IUniswapV2Pair {
    function token0() external view returns (address);
    function token1() external view returns (address);
    function getReserves() external view returns (uint112 reserve0, uint112 reserve1, uint32 blockTimestampLast);
    function swap(uint amount0Out, uint amount1Out, address to, bytes calldata data) external;
}

interface IUniswapV2Factory {
    function getPair(address tokenA, address tokenB) external view returns (address pair);
    function createPair(address tokenA, address tokenB) external returns (address pair);
}

interface IUniswapV2Router {
    function factory() external pure returns (address);
    function swapExactTokensForTokens(
        uint amountIn,
        uint amountOutMin,
        address[] calldata path,
        address to,
        uint deadline
    ) external returns (uint[] memory amounts);
}

// Uniswap V2 Library functions
library UniswapV2Library {
    // returns sorted token addresses, used to handle return values from pairs sorted in this order
    function sortTokens(address tokenA, address tokenB) internal pure returns (address token0, address token1) {
        require(tokenA != tokenB, 'UniswapV2Library: IDENTICAL_ADDRESSES');
        (token0, token1) = tokenA < tokenB ? (tokenA, tokenB) : (tokenB, tokenA);
        require(token0 != address(0), 'UniswapV2Library: ZERO_ADDRESS');
    }

    // calculates the CREATE2 address for a pair without making any external calls
    function pairFor(address factory, address tokenA, address tokenB) internal pure returns (address pair) {
        (address token0, address token1) = sortTokens(tokenA, tokenB);
        pair = address(uint160(uint(keccak256(abi.encodePacked(
                hex'ff',
                factory,
                keccak256(abi.encodePacked(token0, token1)),
                hex'96e8ac4277198ff8b6f785478aa9a39f403cb768dd02cbee326c3e7da348845f' // init code hash
            )))));
    }

    // given some amount of an asset and pair reserves, returns an equivalent amount of the other asset
    function quote(uint amountA, uint reserveA, uint reserveB) internal pure returns (uint amountB) {
        require(amountA > 0, 'UniswapV2Library: INSUFFICIENT_AMOUNT');
        require(reserveA > 0 && reserveB > 0, 'UniswapV2Library: INSUFFICIENT_LIQUIDITY');
        amountB = amountA * reserveB / reserveA;
    }

    // given an input amount of an asset and pair reserves, returns the maximum output amount of the other asset
    function getAmountOut(uint amountIn, uint reserveIn, uint reserveOut) internal pure returns (uint amountOut) {
        require(amountIn > 0, 'UniswapV2Library: INSUFFICIENT_INPUT_AMOUNT');
        require(reserveIn > 0 && reserveOut > 0, 'UniswapV2Library: INSUFFICIENT_LIQUIDITY');
        uint amountInWithFee = amountIn * 997;
        uint numerator = amountInWithFee * reserveOut;
        uint denominator = reserveIn * 1000 + amountInWithFee;
        amountOut = numerator / denominator;
    }

    // given an output amount of an asset and pair reserves, returns a required input amount of the other asset
    function getAmountIn(uint amountOut, uint reserveIn, uint reserveOut) internal pure returns (uint amountIn) {
        require(amountOut > 0, 'UniswapV2Library: INSUFFICIENT_OUTPUT_AMOUNT');
        require(reserveIn > 0 && reserveOut > 0, 'UniswapV2Library: INSUFFICIENT_LIQUIDITY');
        uint numerator = reserveIn * amountOut * 1000;
        uint denominator = (reserveOut - amountOut) * 997;
        amountIn = (numerator / denominator) + 1;
    }

    // performs chained getAmountIn calculations on any number of pairs
    function getAmountsIn(address factory, uint amountOut, address[] memory path) internal view returns (uint[] memory amounts) {
        require(path.length >= 2, 'UniswapV2Library: INVALID_PATH');
        amounts = new uint[](path.length);
        amounts[amounts.length - 1] = amountOut;
        for (uint i = path.length - 1; i > 0; i--) {
            (uint reserveIn, uint reserveOut) = getReserves(factory, path[i - 1], path[i]);
            amounts[i - 1] = getAmountIn(amounts[i], reserveIn, reserveOut);
        }
    }

    // fetches and sorts the reserves for a pair
    function getReserves(address factory, address tokenA, address tokenB) internal view returns (uint reserveA, uint reserveB) {
        (address token0,) = sortTokens(tokenA, tokenB);
        address pair = pairFor(factory, tokenA, tokenB);
        (uint reserve0, uint reserve1,) = IUniswapV2Pair(pair).getReserves();
        (reserveA, reserveB) = tokenA == token0 ? (reserve0, reserve1) : (reserve1, reserve0);
    }
}

contract FlashSwapArbitrage {
    address constant FACTORY = 0xF62c03E08ada871A0bEb309762E260a7a6a880E6;
    address constant ROUTER = 0xeE567Fe1712Faf6149d80dA1E6934E354124CfE3;
    
    address public tokenA;
    address public tokenB; 
    address public tokenC;
    address public owner;
    
    event ArbitrageExecuted(uint256 profit);
    
    constructor(address _tokenA, address _tokenB, address _tokenC) {
        tokenA = _tokenA;
        tokenB = _tokenB;
        tokenC = _tokenC;
        owner = msg.sender;
    }
    
    function executeArbitrage(address borrowPair, uint256 amount0Out, uint256 amount1Out) external {
        require(msg.sender == owner, "Not owner");
        
        bytes memory data = abi.encode(borrowPair, amount0Out, amount1Out);
        IUniswapV2Pair(borrowPair).swap(amount0Out, amount1Out, address(this), data);
    }
    
    function uniswapV2Call(address sender, uint amount0, uint amount1, bytes calldata data) external {
        require(sender == address(this), "Invalid sender");
        
        (address borrowPair, uint256 amount0Out, uint256 amount1Out) = abi.decode(data, (address, uint256, uint256));
        require(msg.sender == borrowPair, "Invalid pair");
        
        uint256 amountBorrowed = amount0 > 0 ? amount0 : amount1;
        
        // Simple dual-pool arbitrage: A → B → C → A (only use two pools)
        IERC20(tokenA).approve(ROUTER, amountBorrowed);
        
        // First swap: A → B
        address[] memory path1 = new address[](2);
        path1[0] = tokenA;
        path1[1] = tokenB;
        
        IUniswapV2Router(ROUTER).swapExactTokensForTokens(
            amountBorrowed,
            0,
            path1,
            address(this),
            block.timestamp + 300
        );
        
        uint256 tokenBBalance = IERC20(tokenB).balanceOf(address(this));
        IERC20(tokenB).approve(ROUTER, tokenBBalance);
        
        // Second swap: B → C  
        address[] memory path2 = new address[](2);
        path2[0] = tokenB;
        path2[1] = tokenC;
        
        IUniswapV2Router(ROUTER).swapExactTokensForTokens(
            tokenBBalance,
            0,
            path2,
            address(this),
            block.timestamp + 300
        );
        
        uint256 tokenCBalance = IERC20(tokenC).balanceOf(address(this));
        IERC20(tokenC).approve(ROUTER, tokenCBalance);
        
        // Third swap: C → A
        address[] memory path3 = new address[](2);
        path3[0] = tokenC;
        path3[1] = tokenA;
        
        IUniswapV2Router(ROUTER).swapExactTokensForTokens(
            tokenCBalance,
            0,
            path3,
            address(this),
            block.timestamp + 300
        );
        
        uint256 balanceAfter = IERC20(tokenA).balanceOf(address(this));
        
        // 使用官方方法计算还款金额
        address[] memory repayPath = new address[](2);
        if (amount0Out > 0) {
            // 我们借的是 token0
            address token0 = IUniswapV2Pair(borrowPair).token0();
            address token1 = IUniswapV2Pair(borrowPair).token1(); 
            repayPath[0] = token0;
            repayPath[1] = token1;
        } else {
            // 我们借的是 token1
            address token0 = IUniswapV2Pair(borrowPair).token0();
            address token1 = IUniswapV2Pair(borrowPair).token1();
            repayPath[0] = token1; 
            repayPath[1] = token0;
        }
        
        uint[] memory amountsIn = UniswapV2Library.getAmountsIn(FACTORY, amountBorrowed, repayPath);
        uint amountRequired = amountsIn[0];
        
        // 检查是否有足够的代币来还款
        require(balanceAfter >= amountRequired, "Insufficient funds for repayment");
        
        // 直接转账还款给池子
        IERC20(tokenA).transfer(borrowPair, amountRequired);
        
        uint256 profit = balanceAfter - amountRequired;
        emit ArbitrageExecuted(profit);
    }
}
