// SPDX-License-Identifier: MIT
pragma solidity =0.8.17;

import {Initializable} from "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import {ReentrancyGuardUpgradeable} from "@openzeppelin/contracts-upgradeable/security/ReentrancyGuardUpgradeable.sol";
import {UUPSUpgradeable} from "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import {AccessControlUpgradeable} from "@openzeppelin/contracts-upgradeable/access/AccessControlUpgradeable.sol";
import {PausableUpgradeable} from "@openzeppelin/contracts-upgradeable/security/PausableUpgradeable.sol";

/// @title OwnmaliRegistry
/// @notice Central registry for managing SPVs and their Assets.

contract OwnmaliRegistry is
    Initializable,
    UUPSUpgradeable,
    AccessControlUpgradeable,
    PausableUpgradeable,
    ReentrancyGuardUpgradeable
{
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

    address public spvFactory;
    address public assetFactory;

    /// @custom:storage-location erc7201:ownmali.registry.v1
    struct StorageV1 {
        bool initialized;
        uint256 spvCount;
        uint256 assetCount;
        uint256[47] __gap;
    }

    uint256 private constant _SLOT = uint256(keccak256("ownmali.registry.v1")) - 1;

    function _s() private pure returns (StorageV1 storage s) {
        bytes32 slot = bytes32(_SLOT);
        assembly {
            s.slot := slot
        }
    }

    mapping(bytes32 => SPV) private _spvs;
    mapping(bytes32 => Asset) private _assets;
    mapping(address => address) private _spvAsset; //spv to asset mapping
    mapping(address => address) private _assetSPV; //asset to spv mapping
    mapping(address => bool) private spvAgents;
    mapping(address => bool) private assetAgents;

    event SPVRegistered(bytes32 indexed spvId, string name);
    event AssetRegistered(bytes32 indexed assetId, bytes32 indexed spvId, string name);

    /// @notice Registers a new SPV.
    modifier onlySPVFactoryAndDefaultAdmin() {
        require(msg.sender == spvFactory || hasRole(DEFAULT_ADMIN_ROLE, msg.sender), "Unauthorized");
        _;
    }

    modifier onlyAssetFactoryAndDefaultAdmin() {
        require(msg.sender == assetFactory || hasRole(DEFAULT_ADMIN_ROLE, msg.sender), "Unauthorized");
        _;
    }

    /// @notice Initializes the registry and admin roles.
    function initialize(address spvFactory_, address assetFactory_) external initializer {
        StorageV1 storage s = _s();
        require(!s.initialized, "Already initialized");

        __AccessControl_init();
        __Pausable_init();
        __UUPSUpgradeable_init();
        __ReentrancyGuard_init();

        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);

        s.initialized = true;

        spvFactory = spvFactory_;
        assetFactory = assetFactory_;
    }

    //@notice Registers a new SPV
    function registerSPV(bytes32 spvIdHash, string calldata name, bytes32 metadata, address spv)
        external
        whenNotPaused
        onlySPVFactoryAndDefaultAdmin
    {
        require(bytes(name).length > 0, "Name empty");
        require(bytes(_spvs[spvIdHash].name).length == 0, "SPV exists");

        _spvs[spvIdHash] = SPV({name: name, metadata: metadata, active: true, spvAddress: spv});
        _s().spvCount++;

        emit SPVRegistered(spvIdHash, name);
    }

    /// @notice Registers a new Asset under a given SPV.
    function registerAsset(
        bytes32 assetIdHash,
        bytes32 spvIdHash,
        string calldata name,
        string calldata symbol,
        uint8 decimals,
        uint256 maxSupply,
        bytes32 metadata,
        address assetAddress
    ) external whenNotPaused onlyAssetFactoryAndDefaultAdmin {
        require(bytes(_spvs[spvIdHash].name).length > 0, "SPV not found");
        require(bytes(name).length > 0, "Name empty");
        require(bytes(symbol).length > 0, "Symbol empty");
        require(bytes(_assets[assetIdHash].name).length == 0, "Asset exists");

        _assets[assetIdHash] = Asset({
            name: name,
            symbol: symbol,
            decimals: decimals,
            maxSupply: maxSupply,
            metadata: metadata,
            active: true,
            assetAddress: assetAddress
        });
        _s().assetCount++;

        emit AssetRegistered(assetIdHash, spvIdHash, name);
    }

    function syncSpvWithAsset(bytes32 spvIdHash, bytes32 assetIdHash)
        external
        whenNotPaused
        onlyAssetFactoryAndDefaultAdmin
    {
        address spv = getSPVAddress(spvIdHash);
        require(spv != address(0), "SPV not found");
        _spvAsset[spv] = getAssetAddress(assetIdHash);
        _assetSPV[getAssetAddress(assetIdHash)] = spv;
    }

    function updateSPV(bytes32 spvIdHash, string calldata name, bytes32 metadata, address spv)
        external
        whenNotPaused
        onlyRole(DEFAULT_ADMIN_ROLE)
    {
        _spvs[spvIdHash] = SPV({name: name, metadata: metadata, active: true, spvAddress: spv});
    }

    function updateAsset(
        bytes32 assetIdHash,
        string calldata name,
        string calldata symbol,
        uint8 decimals,
        uint256 maxSupply,
        bytes32 metadata,
        address assetAddress
    ) external whenNotPaused onlyRole(DEFAULT_ADMIN_ROLE) {
        _assets[assetIdHash] = Asset({
            name: name,
            symbol: symbol,
            decimals: decimals,
            maxSupply: maxSupply,
            metadata: metadata,
            active: true,
            assetAddress: assetAddress
        });
    }

    function UpdateSPVFactoryAddress(address _spvFactory) external onlyRole(DEFAULT_ADMIN_ROLE) {
        spvFactory = _spvFactory;
    }

    function UpdateAssetFactoryAddress(address _assetFactory) external onlyRole(DEFAULT_ADMIN_ROLE) {
        assetFactory = _assetFactory;
    }

    function pause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _pause();
    }

    function unpause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _unpause();
    }

    /// @dev Authorizes upgrades with admin-only and contract validation.
    function _authorizeUpgrade(address newImpl) internal override onlyRole(DEFAULT_ADMIN_ROLE) {
        require(newImpl != address(0), "Cannot be Zero");
        emit Upgraded(newImpl);
    }

    //@register spvagent for spv creation
    function registerSPVCreationAgent(address[] memory _spvAgents) external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(_spvAgents.length > 0, "SPV agents list is empty");
        for (uint256 i = 0; i < _spvAgents.length; i++) {
            require(_spvAgents[i] != address(0), "SPV agent is zero");
            spvAgents[_spvAgents[i]] = true;
        }
    }

    //@remove spvagent for spv creation
    function removeSPVCreationAgent(address[] memory _spvAgents) external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(_spvAgents.length > 0, "SPV agents list is empty");
        for (uint256 i = 0; i < _spvAgents.length; i++) {
            require(_spvAgents[i] != address(0), "SPV agent is zero");
            spvAgents[_spvAgents[i]] = false;
        }
    }

    //register assetagent for asset creation
    function registerAssetCreationAgent(address[] memory _assetAgents) external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(_assetAgents.length > 0, "Asset agents list is empty");
        for (uint256 i = 0; i < _assetAgents.length; i++) {
            require(_assetAgents[i] != address(0), "Asset agent is zero");
            assetAgents[_assetAgents[i]] = true;
        }
    }

    //@remove assetagent for asset creation
    function removeAssetCreationAgent(address[] memory _assetAgents) external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(_assetAgents.length > 0, "Asset agents list is empty");
        for (uint256 i = 0; i < _assetAgents.length; i++) {
            require(_assetAgents[i] != address(0), "Asset agent is zero");
            assetAgents[_assetAgents[i]] = false;
        }
    }

    //@is assetagent for asset creation
    function isAssetCreationAgent(address _assetAgent) external view returns (bool) {
        return assetAgents[_assetAgent];
    }

    function isSPVCreationAgent(address _spvAgent) external view returns (bool) {
        return spvAgents[_spvAgent];
    }

    /*//////////////////////////////////////////////////////////////
                        VIEW FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Returns total number of SPVs and Assets.
    function registryCounts() external view returns (uint256 totalSPVs, uint256 totalAssets) {
        StorageV1 storage s = _s();
        return (s.spvCount, s.assetCount);
    }

    /// @notice Returns SPV data
    function getSPV(bytes32 spvIdHash) external view returns (SPV memory) {
        SPV memory spv = _spvs[spvIdHash];
        require(bytes(spv.name).length > 0, "SPV not found");
        return spv;
    }

    /// @notice Returns Asset data.
    function getAsset(bytes32 assetIdHash) external view returns (Asset memory) {
        Asset memory asset = _assets[assetIdHash];
        require(bytes(asset.name).length > 0, "Asset not found");
        return asset;
    }

    //returns spv address with spvIdHash
    function getSPVAddress(bytes32 spvIdHash) public view returns (address) {
        return _spvs[spvIdHash].spvAddress;
    }

    //returns asset address with assetIdHash
    function getAssetAddress(bytes32 assetIdHash) public view returns (address) {
        return _assets[assetIdHash].assetAddress;
    }

    //returns asset address with spvIdHash
    function getAssetAddressWithSPV(bytes32 spvIdHash) public view returns (address) {
        return _spvAsset[getSPVAddress(spvIdHash)];
    }

    function getSPVFactory() public view returns (address) {
        return spvFactory;
    }

    function getAssetFactory() public view returns (address) {
        return assetFactory;
    }

    function getSPVAddressFromAsset(address asset) public view returns (address) {
        return _assetSPV[asset];
    }

    uint256[48] private __gap;
}
