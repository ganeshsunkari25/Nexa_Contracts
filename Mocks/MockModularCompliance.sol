//SPDX-License-Identifier:MIT
pragma solidity =0.8.17;



contract MockModularCompliance {
    mapping(address => bool) public boundTokens;

    function bindToken(address token) external {
        boundTokens[token] = true;
    }

    function unbindToken(address token) external {
        boundTokens[token] = false;
    }

    function canTransfer(address, address, uint256) external pure returns (bool) {
        return true;
    }

    function transferred(address, address, uint256) external pure {
        // No-op for testing
    }

    function destroyed(address, uint256) external pure {
        // No-op for testing
    }
}