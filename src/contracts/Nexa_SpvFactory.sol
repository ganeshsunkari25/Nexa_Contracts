// SPDX-License-Identifier: MIT
pragma solidity =0.8.17;

import {Initializable} from "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import {UUPSUpgradeable} from "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import {AccessControlUpgradeable} from "@openzeppelin/contracts-upgradeable/access/AccessControlUpgradeable.sol";
import {PausableUpgradeable} from "@openzeppelin/contracts-upgradeable/security/PausableUpgradeable.sol";
import {ReentrancyGuardUpgradeable} from "@openzeppelin/contracts-upgradeable/security/ReentrancyGuardUpgradeable.sol";
import {ERC1967Proxy} from "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";
import {INexaRegistry} from "../interfaces/INexa_Registry.sol";
import {INexaSPV} from "../interfaces/INexa_Spv.sol";

contract NexaSPVFactory is
    Initializable,
    AccessControlUpgradeable,
    UUPSUpgradeable,
    PausableUpgradeable,
    ReentrancyGuardUpgradeable
{
    uint256 private constant MAX_STRING = 256;

    INexaRegistry public registry;
    address public spvImpl;
    address public admin;

    mapping(bytes32 => address) public spvOf;

    event SPVSuiteDeployed(bytes32 indexed idHash, address indexed spv, string spvId);
    event ImplUpdated(string indexed what, address indexed impl);
    event RegistryUpdated(address indexed newRegistry);

    error EmptyString();
    error AlreadyExists();
    error DeployFail();
    error ZeroAddress();

    function initialize(address _registry, address _spv, address _admin) external initializer {
        __AccessControl_init();
        __UUPSUpgradeable_init();
        __Pausable_init();
        __ReentrancyGuard_init();

        registry = INexaRegistry(_registry);
        spvImpl = _spv;

        admin = _admin;
        _grantRole(DEFAULT_ADMIN_ROLE, _admin);
    }

    modifier onlyDefaultAdminOrSPVAgents() {
        if(
            !hasRole(DEFAULT_ADMIN_ROLE, msg.sender) && !registry.isSPVCreationAgent(msg.sender)
        ) revert("Unauthorized caller");
        _;
    }

    function deploySPV(string calldata spvId, string calldata name, bytes32 metaCID)
        public
        whenNotPaused
        nonReentrant
        onlyDefaultAdminOrSPVAgents
        returns (address spv)
    {
        bytes32 spvIdHash = keccak256(bytes(spvId));

        if (spvOf[spvIdHash] != address(0)) revert AlreadyExists();
        if (bytes(spvId).length == 0 || bytes(spvId).length > MAX_STRING) revert EmptyString();
        if (bytes(name).length == 0 || bytes(name).length > MAX_STRING) revert EmptyString();

        spv = _deploy(spvImpl, abi.encodeCall(INexaSPV.initialize, (spvId, address(registry), admin, metaCID)));

        registry.registerSPV(spvIdHash, name, metaCID, spv);

        spvOf[spvIdHash] = spv;

        emit SPVSuiteDeployed(spvIdHash, spv, spvId);

        return (spv);
    }

    function setImpl(string calldata what, address impl) external onlyRole(DEFAULT_ADMIN_ROLE) {
        bytes32 w = keccak256(bytes(what));
        if (w == keccak256("spv")) spvImpl = impl;
        else revert("Bad type");
        emit ImplUpdated(what, impl);
    }

    function updateRegistry(address _registry) external onlyRole(DEFAULT_ADMIN_ROLE) {
        registry = INexaRegistry(_registry);
        emit RegistryUpdated(_registry);
    }

    function pause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _pause();
    }

    function unpause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _unpause();
    }

    function _authorizeUpgrade(address newImpl) internal override onlyRole(DEFAULT_ADMIN_ROLE) {
        if(newImpl == address(0)) revert ZeroAddress();
        emit Upgraded(newImpl);
    }

    function _deploy(address impl, bytes memory init) internal returns (address instance) {
        instance = address(new ERC1967Proxy(impl, init));
        if (instance.code.length == 0) revert DeployFail();
    }

    function getRegistry() external view returns (address) {
        return address(registry);
    }

    function getSpvImpl() external view returns (address) {
        return spvImpl;
    }

    function getSPVAddress(bytes32 spvIdHash) external view returns (address) {
        return spvOf[spvIdHash];
    }

    uint256[49] private __gap; //gap for future variables
}
