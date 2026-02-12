// SPDX-License-Identifier: MIT
pragma solidity =0.8.17;

interface INexaRegistry {
    /*//////////////////////////////////////////////////////////////
                                STRUCTS
    //////////////////////////////////////////////////////////////*/

    struct SPV {
        string name;
        bytes32 metadata;
        bool active;
        address spvAddress;
    }

    struct Asset {
        string name;
        string symbol;
        uint8 decimals;
        uint256 maxSupply;
        bytes32 metadata;
        bool active;
        address assetAddress;
    }



    /*//////////////////////////////////////////////////////////////
                            INITIALIZATION
    //////////////////////////////////////////////////////////////*/

    function initialize(address spvFactory_, address assetFactory_) external;

    /*//////////////////////////////////////////////////////////////
                        REGISTRATION FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    function registerSPV(bytes32 spvIdHash, string calldata name, bytes32 metadata, address spv) external;

    function registerAsset(
        bytes32 assetIdHash,
        bytes32 spvIdHash,
        string calldata name,
        string calldata symbol,
        uint8 decimals,
        uint256 maxSupply,
        bytes32 metadata,
        address assetAddress
    ) external;

    function syncSpvWithAsset(bytes32 spvIdHash, bytes32 assetIdHash) external;

    /*//////////////////////////////////////////////////////////////
                        UPDATE FUNCTIONS (ADMIN)
    //////////////////////////////////////////////////////////////*/

    function updateSPV(bytes32 spvIdHash, string calldata name, bytes32 metadata, address spv) external;

    function updateAsset(
        bytes32 assetIdHash,
        string calldata name,
        string calldata symbol,
        uint8 decimals,
        uint256 maxSupply,
        bytes32 metadata,
        address assetAddress
    ) external;

    function UpdateSPVFactoryAddress(address spvFactory_) external;
    function UpdateAssetFactoryAddress(address assetFactory_) external;

    /*//////////////////////////////////////////////////////////////
                        PAUSE MANAGEMENT
    //////////////////////////////////////////////////////////////*/

    function pause() external;
    function unpause() external;

    /*//////////////////////////////////////////////////////////////
                    AGENT MANAGEMENT — SPV
    //////////////////////////////////////////////////////////////*/

    function registerSPVCreationAgent(address[] calldata spvAgents) external;
    function removeSPVCreationAgent(address[] calldata spvAgents) external;

    function isSPVCreationAgent(address spvAgent) external view returns (bool);

    /*//////////////////////////////////////////////////////////////
                    AGENT MANAGEMENT — ASSET
    //////////////////////////////////////////////////////////////*/

    function registerAssetCreationAgent(address[] calldata assetAgents) external;
    function removeAssetCreationAgent(address[] calldata assetAgents) external;

    function isAssetCreationAgent(address assetAgent) external view returns (bool);

    /*//////////////////////////////////////////////////////////////
                        VIEW FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    function registryCounts() external view returns (uint256 totalSPVs, uint256 totalAssets);

    function getSPV(bytes32 spvIdHash) external view returns (SPV memory);
    function getAsset(bytes32 assetIdHash) external view returns (Asset memory);

    function getSPVAddress(bytes32 spvIdHash) external view returns (address);
    function getAssetAddress(bytes32 assetIdHash) external view returns (address);
    function getAssetAddressWithSPV(bytes32 spvIdHash) external view returns (address);

    function getSPVFactory() external view returns (address);
    function getAssetFactory() external view returns (address);
    function getSPVAddressFromAsset(address asset) external view returns (address);
}
