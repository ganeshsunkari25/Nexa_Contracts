// SPDX-License-Identifier:MIT
pragma solidity =0.8.17;

interface INexaAssetFactory {

    struct DeployAssetParams {
        /* ───── Asset metadata ───── */
        string spvId;
        string assetId;
        string name;
        string symbol;
        uint8 decimals;
        uint256 totalSupply;
        bytes32 metaCID;

        /* ───── Ownership & config ───── */
        address spv;
        address assetOwner;
        uint256 lockUpDuration;
    }


    function initialize(address _registry, address _asset, address _assetMgr, address _orderMgr, address _admin, address _ownmaliAuthority)
        external;


    function deployAsset(DeployAssetParams calldata p) external returns (address asset, address assetManager, address orderManager);

    function setImpl(string calldata what, address impl) external;


    function addRelayer(address _relayer) external;
    function removeRelayer(address _relayer) external;

    function bindToken(address _asset) external;
    function unbindToken(address _asset) external;

    function addModuleToToken(address _asset, address _module) external;
    function removeModuleFromToken(address _asset, address _module) external;

    function pause() external;
    function unpause() external;

    function assetManagerOf(address asset) external view returns (address);
    function orderManagerOf(address asset) external view returns (address);

    function getAsset(bytes32 spvIdHash) external view returns (address);
    function getSPVIDHash(address asset) external view returns (bytes32);

    function getAssetModularCompliance(address asset) external view returns (address);
    function getAssetSPV(address asset) external view returns (address);

    function isRelayer(address relayer) external view returns (bool);
}
