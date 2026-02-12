// SPDX-License-Identifier: MIT
pragma solidity =0.8.17;

interface INexaSPV {

    function initialize(string memory _spvId, address _registryContract, address admin, bytes32 metaCID) external;

    function addInvestor(address investor) external;
    function removeInvestor(address investor) external;

    function updateRegistry(address _registry) external;
    function updateMetaCID(bytes32 _metaCID) external;

    function pause() external;
    function unpause() external;

    function isInvestor(address investor) external view returns (bool);
    function getInvestors() external view returns (address[] memory);

    function getSPVId() external view returns (string memory);
    function getRegistry() external view returns (address);
    function getMetaCID() external view returns (bytes32);
}
