// SPDX-License-Identifier:MIT
pragma solidity =0.8.17;

interface INexaSPV_Factory {


    function initialize(address _registry, address _spv, address _admin) external;

    function deploySPV(string calldata spvId, string calldata name,  bytes32 metaCID) external;

    function setImpl(string calldata what, address impl) external;
    function updateRegistry(address _registry) external;
    function pause() external;
    function unpause() external;

    function getRegistry() external view returns (address);
    function getSpvImpl() external view returns (address);
    function getSPVAddress(bytes32 spvIdHash) external view returns (address);
}
