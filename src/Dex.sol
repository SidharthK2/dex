// SPDX-License-Identifier: MIT
pragma solidity >=0.8.0 <0.9.0;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/math/Math.sol";

abstract contract DEX is ERC20, Ownable {
    IERC20 public token;
    bool public isInitialized = false;

    constructor() ERC20("DexLpToken", "DLPT") {}

    function init(address tokenAddr, uint256 amountIn) external payable {
        require(isInitialized == false, "Already initialized");
        isInitialized = true;
        token = IERC20(tokenAddr);
        token.transferFrom(msg.sender, address(this), amountIn);
        _mint(msg.sender, msg.value);
    }

    function ethToToken() external payable afterInit {
        require(msg.value > 0, "No value sent");
        uint256 ethReserve = address(this).balance - msg.value;
        uint256 tokenReserve = token.balanceOf(address(this));
        uint256 amountOut = Math.mulDiv(
            tokenReserve,
            msg.value,
            (ethReserve + msg.value)
        );
        require(tokenReserve > amountOut);
        token.transfer(msg.sender, amountOut);
    }

    function tokenToEth(uint256 tokenAmount) external afterInit {
        require(tokenAmount > 0, "No tokens sent");
        uint256 ethReserve = address(this).balance;
        token.transferFrom(msg.sender, address(this), tokenAmount);
        uint256 tokenReserve = token.balanceOf(address(this)) - tokenAmount;
        uint256 amountOut = Math.mulDiv(
            ethReserve,
            tokenAmount,
            (tokenReserve + tokenAmount)
        );
        require(ethReserve > amountOut, "Not enough ether");
        (bool sent, ) = msg.sender.call{value: amountOut}("");
        require(sent, "Failed to send ether");
    }

    function deposit() external payable afterInit {
        require(msg.value > 0, "No ether sent");
        uint256 ethReserve = address(this).balance - msg.value;
        uint256 tokenReserve = token.balanceOf(address(this));
        uint256 requiredTokens = Math.mulDiv(
            msg.value,
            tokenReserve,
            ethReserve
        );
        require(
            token.allowance(msg.sender, address(this)) >= requiredTokens,
            "Not enough token allownace"
        );
        token.transferFrom(msg.sender, address(this), requiredTokens);
        _mint(msg.sender, msg.value);
    }

    modifier afterInit() {
        require(isInitialized, "DEX not initialized");
        _;
    }
}
