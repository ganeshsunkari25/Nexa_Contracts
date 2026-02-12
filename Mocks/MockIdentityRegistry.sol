//SPDX-License-Identifier:MIT
pragma solidity =0.8.17;

contract MockIdentityRegistry {
    mapping(address => bool) public verified;

    function isVerified(address account) external view returns (bool) {
        return true;
    }

    function setVerified(address account, bool status) external {
        verified[account] = status;
    }
}