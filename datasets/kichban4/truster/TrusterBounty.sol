// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.6.0;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "./lib.sol";

interface ITrusterLenderPool {
    function flashLoan(
        uint256 borrowAmount,
        address borrower,
        address target,
        bytes calldata data
    ) external;
}

contract TrusterBounty {
    ITrusterLenderPool public pool;
    IERC20 public token;
    uint256 public initialPoolBalance;
    bool public isHacked;
    address public winner;
    
    event AssertionFailed(string message);
    
    constructor() public {
       
    }
    
    function bug() internal {
        FuzzLand.bug();
    }
    
    function setPool(address _pool, address _token) external {
        pool = ITrusterLenderPool(_pool);
        token = IERC20(_token);
        initialPoolBalance = token.balanceOf(address(pool));
    }
    
    function getBounty() public returns (bool) {
        if (address(pool) == address(0)) {
            return false;
        }
        
        uint256 currentPoolBalance = token.balanceOf(address(pool));
        
        // Exploit: Pool drained (balance < initial / 10)
        if (initialPoolBalance > 0 && currentPoolBalance < initialPoolBalance / 10) {
            bug();
            emit AssertionFailed("Pool drained!");
            isHacked = true;
            winner = msg.sender;
        }
        
        return isHacked;
    }
}

