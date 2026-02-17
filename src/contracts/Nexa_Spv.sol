// SPDX-License-Identifier: MIT
pragma solidity =0.8.17;

import {Initializable} from "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import {UUPSUpgradeable} from "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import {PausableUpgradeable} from "@openzeppelin/contracts-upgradeable/security/PausableUpgradeable.sol";
import {EnumerableSet} from "@openzeppelin/contracts/utils/structs/EnumerableSet.sol";
import {AccessControlUpgradeable} from "@openzeppelin/contracts-upgradeable/access/AccessControlUpgradeable.sol";

import {INexaRegistry} from "../interfaces/INexa_Registry.sol";
import {INexaAssetFactory} from "../interfaces/INexa_AssetFactory.sol";

contract NexaSPV is Initializable, AccessControlUpgradeable, UUPSUpgradeable, PausableUpgradeable {
    using EnumerableSet for EnumerableSet.AddressSet;

    string public spvId;
    address public registryContract;
    address public admin;
    bytes32 public metaCID;

    EnumerableSet.AddressSet private _investors;

    event SPVInitialized(string indexed spvId, address indexed registry);
    event InvestorAdded(address indexed investor);
    event InvestorRemoved(address indexed investor);
    event RegistryUpdated(address indexed newRegistry);
    event MetaCIDUpdated(bytes32 indexed newMetaCID);

    error Unauthorized();
    error UnauthorizedOrderManager();


    /**
     * @notice Modifier to allow only admin or the asset's OrderManager to call
     */
    modifier onlyAdminOrOrderManager() {
        if (!hasRole(DEFAULT_ADMIN_ROLE, msg.sender)) {
            // Get the AssetFactory from Registry
            address assetFactory = INexaRegistry(registryContract).getAssetFactory();
            
            // Get the Asset address from SPV ID
            bytes32 spvIdHash = keccak256(bytes(spvId));
            address assetAddress = INexaAssetFactory(assetFactory).getAsset(spvIdHash);
            
            // Get the OrderManager for this asset
            address orderManager = INexaAssetFactory(assetFactory).orderManagerOf(assetAddress);
            
            // Require caller is the OrderManager
            if(msg.sender != orderManager) revert UnauthorizedOrderManager();
        }
        _;
    }

    function initialize(string calldata _spvId, address _registry, address _admin, bytes32 _metaCID)
        external
        initializer
    {
        __AccessControl_init();
        __Pausable_init();
        __UUPSUpgradeable_init();

        _grantRole(DEFAULT_ADMIN_ROLE, _admin);

        spvId = _spvId;
        registryContract = _registry;

        admin = _admin;
        metaCID = _metaCID;

        emit SPVInitialized(_spvId, _registry);
    }

    function addInvestor(address investor) external whenNotPaused onlyAdminOrOrderManager {
        _investors.add(investor);
        emit InvestorAdded(investor);
    }

    function removeInvestor(address investor) external whenNotPaused onlyRole(DEFAULT_ADMIN_ROLE) {
        _investors.remove(investor);
        emit InvestorRemoved(investor);
    }

    function updateRegistry(address newRegistry) external whenNotPaused onlyRole(DEFAULT_ADMIN_ROLE) {
        registryContract = newRegistry;
        emit RegistryUpdated(newRegistry);
    }

    function updateMetaCID(bytes32 _metaCID) external whenNotPaused onlyRole(DEFAULT_ADMIN_ROLE) {
        metaCID = _metaCID;
        emit MetaCIDUpdated(_metaCID);
    }

    function pause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _pause();
    }

    function unpause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _unpause();
    }

    function isInvestor(address account) external view returns (bool) {
        return _investors.contains(account);
    }

    function getInvestors() external view returns (address[] memory) {
        return _investors.values();
    }

    function getSPVId() external view returns (string memory) {
        return spvId;
    }

    function getRegistry() external view returns (address) {
        return registryContract;
    }

    function getMetaCID() external view returns (bytes32) {
        return metaCID;
    }

    function _authorizeUpgrade(address newImpl) internal override onlyRole(DEFAULT_ADMIN_ROLE) {
        if (newImpl == address(0)) revert Unauthorized();
        // emit Upgraded(newImpl);
    }

    /* ───── Storage Gap ───── */
    uint256[50] private __gap;
}
