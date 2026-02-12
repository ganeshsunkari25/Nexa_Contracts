// SPDX-License-Identifier: MIT
pragma solidity =0.8.17;

/* ─────────────── OpenZeppelin Upgradeable ─────────────── */
import {Initializable} from "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import {UUPSUpgradeable} from "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import {AccessControlUpgradeable} from "@openzeppelin/contracts-upgradeable/access/AccessControlUpgradeable.sol";
import {PausableUpgradeable} from "@openzeppelin/contracts-upgradeable/security/PausableUpgradeable.sol";
import {ReentrancyGuardUpgradeable} from "@openzeppelin/contracts-upgradeable/security/ReentrancyGuardUpgradeable.sol";
import {ERC1967Proxy} from "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";

import {INexaRegistry} from "../interfaces/INexa_Registry.sol";
import {INexaSPV} from "../interfaces/INexa_SPV.sol";
import {INexaAsset} from "../interfaces/INexa_Asset.sol";
import {INexaAssetManager} from "../interfaces/INexa_AssetManager.sol";
import {INexaOrderManager} from "../interfaces/INexa_OrderManager.sol";
import "@erc3643/compliance/modular/ModularCompliance.sol";
import "@erc3643/compliance/modular/IModularCompliance.sol";

import {INexaAuthority} from "../interfaces/INexa_Authority.sol";

/* ====================================================================
                           FACTORY CONTRACT
==================================================================== */
contract NexaAssetFactory is
    Initializable,
    AccessControlUpgradeable,
    UUPSUpgradeable,
    PausableUpgradeable,
    ReentrancyGuardUpgradeable
{
    /* ---------------------------------------------------- limits */
    uint256 private constant MAX_STRING_LEN = 256;

    /* ---------------------------------------------------- state */
    INexaRegistry public registry;
    address public assetImpl;
    address public assetMgrImpl;
    address public orderMgrImpl;
    INexaAuthority public nexaAuthority;

    mapping(address => bytes32) public assetToSPVIdHash; // asset → spvIdHash
    mapping(address => address) private _assetManagers;
    mapping(address => address) private _orderManagers;
    mapping(bytes32 => address) public spvIdToAsset; // spvIdHash → asset
    mapping(address => address) public assetToModularCompliance;
    mapping(address => address) public assetToSpv;
    mapping(address => bool) public relayerWhitelist;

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

    /* ---------------------------------------------------- events */
    event AssetSuiteDeployed(
        bytes32 indexed spvIdHash,
        bytes32 indexed assetId,
        address indexed asset,
        address assetManager,
        address orderManager
    );
    event ImplUpdated(string indexed what, address indexed impl);
    event Initialized(address indexed admin);

    /* ---------------------------------------------------- errors */
    error ZeroAddress();
    error EmptyString();
    error StringTooLong();
    error SPVNotFound();
    error DeployFail();
    error BadOrder();

    /* ---------------------------------------------------- initializer */
    function initialize(
        address _registry,
        address _asset,
        address _assetMgr,
        address _orderMgr,
        address _admin,
        address _ownmaliAuthority
    ) external initializer {
        // Initialize parent contracts
        __AccessControl_init();
        __UUPSUpgradeable_init();
        __Pausable_init();
        __ReentrancyGuard_init();

        // Validate inputs
        if (
            _registry == address(0) || _asset == address(0) || _assetMgr == address(0) || _orderMgr == address(0)
                || _admin == address(0)
        ) revert ZeroAddress();

        // Store implementation addresses
        registry = INexaRegistry(_registry);
        assetImpl = _asset;
        assetMgrImpl = _assetMgr;
        orderMgrImpl = _orderMgr;
        nexaAuthority = INexaAuthority(_ownmaliAuthority);

        // First grant DEFAULT_ADMIN_ROLE to _admin
        _grantRole(DEFAULT_ADMIN_ROLE, _admin);
        emit Initialized(msg.sender);
    }

    modifier onlyDefaultAdminOrAssetCreationAgents() {
        require(
            hasRole(DEFAULT_ADMIN_ROLE, msg.sender) || registry.isAssetCreationAgent(msg.sender), "Unauthorized caller"
        );
        _;
    }

    function deployAsset(DeployAssetParams calldata p)
        external
        whenNotPaused
        nonReentrant
        onlyDefaultAdminOrAssetCreationAgents
        returns (address asset, address assetManager, address orderManager)
    {
        /* ───────── validations ───────── */
        _validateString(p.spvId);
        _validateString(p.assetId);
        _validateString(p.name);
        _validateString(p.symbol);

        if (p.spv == address(0)) revert SPVNotFound();
        if (p.assetOwner == address(0)) revert ZeroAddress();

        bytes32 spvIdHash = keccak256(bytes(p.spvId));
        bytes32 assetIdHash = keccak256(bytes(p.assetId));

        if (assetIdHash == bytes32(0)) revert BadOrder();
        if (spvIdToAsset[spvIdHash] != address(0)) revert BadOrder(); // prevent duplicates

        //deploy modular compliance

        ModularCompliance _modularCompliance = new ModularCompliance();
        _modularCompliance.init();

        //get identity registry from nexaAuthority
        address identityRegistry = nexaAuthority.getIdentityRegistry();

        /* ───────── 1. Deploy ERC3643 Asset ───────── */
        asset = _deploy(
            assetImpl,
            abi.encodeCall(
                INexaAsset.initialize,
                (
                    p.name,
                    p.symbol,
                    p.decimals,
                    p.totalSupply,
                    identityRegistry,
                    address(_modularCompliance),
                    p.assetOwner,
                    p.metaCID,
                    address(this),
                    p.lockUpDuration
                )
            )
        );

        //call createTokenOnchainIdentity in ownmaliAuthority
        address tokenOnchainAddress =
            INexaAuthority(nexaAuthority).createTokenOnchainIdentityInIdFactory(asset, p.assetOwner, p.assetId);
        INexaAsset(asset).setOnchainID(tokenOnchainAddress);

        /* ───────── 2. Deploy Asset Manager ───────── */
        assetManager = _deploy(
            assetMgrImpl,
            abi.encodeCall(
                INexaAssetManager.initialize,
                (msg.sender, p.spv, p.spvId, p.assetId, p.assetOwner, asset, address(this))
            )
        );

        //initial mint
        INexaAsset(asset).initialMint(assetManager, p.totalSupply);

        /* ───────── 3. Deploy Order Manager ───────── */
        orderManager = _deploy(
            orderMgrImpl,
            abi.encodeCall(
                INexaOrderManager.initialize, (asset, assetManager, p.assetOwner, msg.sender, address(this))
            )
        );

        //add assettoken as an agent to identity registry
        nexaAuthority.addAgentToIdentityRegistry(asset); //asset is the token address

        //store modular compliance in a mapping with respect to asset address whenver we want to add module we can make use of it
        assetToModularCompliance[asset] = address(_modularCompliance);

        assetToSPVIdHash[asset] = spvIdHash;
        spvIdToAsset[spvIdHash] = asset;

        _assetManagers[asset] = assetManager;
        _orderManagers[asset] = orderManager;

        registry.registerAsset(assetIdHash, spvIdHash, p.name, p.symbol, p.decimals, p.totalSupply, p.metaCID, asset);

        registry.syncSpvWithAsset(spvIdHash, assetIdHash);

        assetToSpv[asset] = p.spv;

        emit AssetSuiteDeployed(spvIdHash, assetIdHash, asset, assetManager, orderManager);
    }

    function setImpl(string calldata what, address impl) external whenNotPaused onlyRole(DEFAULT_ADMIN_ROLE) {
        if (impl == address(0)) revert ZeroAddress();
        bytes32 w = keccak256(bytes(what));
        if (w == keccak256("asset")) assetImpl = impl;
        else if (w == keccak256("assetManager")) assetMgrImpl = impl;
        else if (w == keccak256("orderManager")) orderMgrImpl = impl;
        else revert("Unknown type");
        emit ImplUpdated(what, impl);
    }

    function addRelayer(address _relayer) external onlyRole(DEFAULT_ADMIN_ROLE) {
        relayerWhitelist[_relayer] = true;
    }

    function removeRelayer(address _relayer) external onlyRole(DEFAULT_ADMIN_ROLE) {
        relayerWhitelist[_relayer] = false;
    }

    /*//////////////////////////////////////////////////////////////
                            Modular Compliance
    //////////////////////////////////////////////////////////////*/

    function bindToken(address _asset) external onlyRole(DEFAULT_ADMIN_ROLE) {
        IModularCompliance(getAssetModularCompliance(_asset)).bindToken(_asset);
    }

    function unbindToken(address _asset) external onlyRole(DEFAULT_ADMIN_ROLE) {
        IModularCompliance(getAssetModularCompliance(_asset)).unbindToken(_asset);
    }

    function addModuleToToken(address _asset, address _module) external onlyRole(DEFAULT_ADMIN_ROLE) {
        IModularCompliance(getAssetModularCompliance(_asset)).addModule(_module);
    }

    function removeModuleFromToken(address _asset, address _module) external onlyRole(DEFAULT_ADMIN_ROLE) {
        IModularCompliance(getAssetModularCompliance(_asset)).removeModule(_module);
    }

    function _validateString(string calldata str) private pure {
        uint256 len = bytes(str).length;
        if (len == 0) revert EmptyString();
        if (len > MAX_STRING_LEN) revert StringTooLong();
    }

    function _deploy(address impl, bytes memory init) private returns (address instance) {
        instance = address(new ERC1967Proxy(impl, init));
        if (instance.code.length == 0) revert DeployFail();
    }

    function pause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _pause();
    }

    function unpause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _unpause();
    }

    function _authorizeUpgrade(address newImplementation) internal override onlyRole(DEFAULT_ADMIN_ROLE) {
        require(newImplementation != address(0), "Cannot be Zero");
        emit Upgraded(newImplementation);
    }

    function assetManagerOf(address asset) external view returns (address) {
        return _assetManagers[asset];
    }

    function orderManagerOf(address asset) external view returns (address) {
        return _orderManagers[asset];
    }

    function getAsset(bytes32 spvIdHash) external view returns (address) {
        return spvIdToAsset[spvIdHash];
    }

    function getSPVIDHash(address asset) external view returns (bytes32) {
        return assetToSPVIdHash[asset];
    }

    function getAssetModularCompliance(address asset) public view returns (address) {
        return assetToModularCompliance[asset];
    }

    function getAssetSPV(address asset) public view returns (address) {
        return assetToSpv[asset];
    }

    function isRelayer(address _relayer) public view returns (bool) {
        return relayerWhitelist[_relayer];
    }

    uint256[47] private __gap;
}
