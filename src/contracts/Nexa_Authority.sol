// SPDX-License-Identifier: MIT
pragma solidity =0.8.17;

/*//////////////////////////////////////////////////////////////
                            IMPORTS
//////////////////////////////////////////////////////////////*/

import "@onchain-id/solidity/contracts/Identity.sol";
import "@onchain-id/solidity/contracts/factory/IdFactory.sol";
import "@onchain-id/solidity/contracts/ClaimIssuer.sol";
import "@onchain-id/solidity/contracts/proxy/ImplementationAuthority.sol";
import "@erc3643/registry/implementation/IdentityRegistry.sol";
import "@erc3643/registry/implementation/ClaimTopicsRegistry.sol";
import "@erc3643/registry/implementation/TrustedIssuersRegistry.sol";
import "@erc3643/registry/implementation/IdentityRegistryStorage.sol";
import "@erc3643/compliance/modular/ModularCompliance.sol";
import "@erc3643/roles/AgentRoleUpgradeable.sol";

import {Initializable} from "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import {UUPSUpgradeable} from "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import {PausableUpgradeable} from "@openzeppelin/contracts-upgradeable/security/PausableUpgradeable.sol";
import {ReentrancyGuardUpgradeable} from "@openzeppelin/contracts-upgradeable/security/ReentrancyGuardUpgradeable.sol";

/*//////////////////////////////////////////////////////////////
                        CONTRACT OVERVIEW
//////////////////////////////////////////////////////////////*/

/**
 * @title Ownmali_Authority
 *
 * @notice
 * Root authority contract coordinating:
 *  - ONCHAINID identity lifecycle
 *  - ERC-3643 identity registries
 *  - Claim issuance & revocation
 *  - Trusted issuer governance
 *
 * @dev
 * This contract acts as the **single source of truth** for compliance
 * and identity operations across the Ownmali ecosystem.
 */

contract Ownmali_Authority is
    Initializable,
    UUPSUpgradeable,
    PausableUpgradeable,
    ReentrancyGuardUpgradeable,
    AgentRoleUpgradeable
{
    /*//////////////////////////////////////////////////////////////
                            STATE
    //////////////////////////////////////////////////////////////*/

    // ======================= ONCHAINID =======================

    /// @notice Base ONCHAINID implementation
    Identity public identity;

    /// @notice Controls upgradeability of ONCHAINID contracts
    ImplementationAuthority public implAuthority;

    /// @notice Factory for deploying identities and token identities
    IdFactory public idFactory;

    /// @notice Default claim issuer operated by Ownmali
    ClaimIssuer public claimIssuer;

    // ======================= ERC-3643 ========================

    /// @notice Core ERC-3643 identity registry
    IdentityRegistry public identityRegistry;

    /// @notice Storage layer for identity registry
    IdentityRegistryStorage public identityRegistryStorage;

    /// @notice Registry of allowed claim topics
    ClaimTopicsRegistry public claimTopicsRegistry;

    /// @notice Registry of trusted claim issuers
    TrustedIssuersRegistry public trustedIssuersRegistry;

    /*//////////////////////////////////////////////////////////////
                            CONSTRUCTOR
    //////////////////////////////////////////////////////////////*/

    /**
     * @param initialManagementKey Initial ONCHAINID management key
     */

    function initialize(address initialManagementKey) external initializer {
        __UUPSUpgradeable_init();
        __Pausable_init();
        __ReentrancyGuard_init();
        __Ownable_init();
        _setUpCoreContracts(initialManagementKey);
    }

    /*//////////////////////////////////////////////////////////////
                        CORE DEPLOYMENT
    //////////////////////////////////////////////////////////////*/

    /**
     * @dev Deploys and initializes all core contracts:
     * - ONCHAINID stack
     * - ERC-3643 registries
     * - Claim issuer
     */

    function _setUpCoreContracts(address initialManagementKey) internal {
        identity = new Identity(address(initialManagementKey), true);
        implAuthority = new ImplementationAuthority(address(identity));
        idFactory = new IdFactory(address(implAuthority));
        claimIssuer = new ClaimIssuer(address(this));

        trustedIssuersRegistry = new TrustedIssuersRegistry();
        trustedIssuersRegistry.init();

        claimTopicsRegistry = new ClaimTopicsRegistry();
        claimTopicsRegistry.init();

        identityRegistryStorage = new IdentityRegistryStorage();
        identityRegistryStorage.init();

        identityRegistry = new IdentityRegistry();
        identityRegistry.init(
            address(trustedIssuersRegistry), address(claimTopicsRegistry), address(identityRegistryStorage)
        );

        // identityRegistryStorage.addAgent(address(identityRegistry));
        identityRegistry.addAgent(address(this));
        identityRegistryStorage.bindIdentityRegistry(address(identityRegistry));
    }

    /*//////////////////////////////////////////////////////////////
                        ACCESS CONTROL
    //////////////////////////////////////////////////////////////*/

    /**
     * @dev Allows execution by owner or approved agent
     */

    modifier onlyOwnerAndAgent() {
        require(msg.sender == owner() || isAgent(msg.sender), "Not authorized to call");
        _;
    }

    /*//////////////////////////////////////////////////////////////
                        IDENTITY FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Issues a claim to a user's ONCHAINID
     */
    function issueClaimToIdentity(
        address user,
        uint256 topic,
        uint256 _scheme,
        bytes calldata signature,
        bytes calldata data,
        string calldata uri
    ) external onlyOwnerAndAgent {
        Identity identity = Identity(idFactory.getIdentity(user));
        identity.addClaim(topic, _scheme, address(claimIssuer), signature, data, uri);
    }

    /**
     * @notice Revokes a claim by topic
     */
    function revokeClaimFromIdentity(address user, uint256 topic) external onlyOwnerAndAgent {
        Identity identity = Identity(idFactory.getIdentity(user));
        require(address(identity) != address(0), "No identity");

        bytes32 claimId = keccak256(abi.encode(address(claimIssuer), topic));

        identity.removeClaim(claimId);
    }

    /**
     * @notice Adds a cryptographic key to an identity
     */
    function addKeyToIdentity(address user, bytes32 key, uint256 purpose, uint256 _type) external onlyOwnerAndAgent {
        Identity identity = Identity(idFactory.getIdentity(user));
        identity.addKey(key, purpose, _type);
    }

    /**
     * @notice Removes a key from an identity
     */

    function removeKeyFromIdentity(address user, bytes32 key, uint256 purpose) external onlyOwnerAndAgent {
        Identity identity = Identity(idFactory.getIdentity(user));
        identity.removeKey(key, purpose);
    }

    /*//////////////////////////////////////////////////////////////
                    IMPLEMENTATION AUTHORITY
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Updates ONCHAINID implementation
     * @dev High-risk operation (upgrade)
     */

    function updateImplementationOfIdentity(address _newImplementation) external onlyOwnerAndAgent {
        implAuthority.updateImplementation(_newImplementation);
    }

    /*//////////////////////////////////////////////////////////////
                        ID FACTORY
    //////////////////////////////////////////////////////////////*/

    function addTokenFactoryToIdFactory(address _factory) external onlyOwnerAndAgent {
        idFactory.addTokenFactory(_factory);
    }

    function removeTokenFactoryFromIdFactory(address _factory) external onlyOwnerAndAgent {
        idFactory.removeTokenFactory(_factory);
    }

    function createUserIdentityInIdFactory(address user, string calldata salt)
        external
        onlyOwnerAndAgent
        returns (address)
    {
        return idFactory.createIdentity(user, salt);
    }

    function createUserIdentityWithIssuerAsManagerInIdFactory(
        address user,
        string calldata salt,
        bytes32[] calldata managementKeys
    ) external onlyOwnerAndAgent returns (address) {
        return idFactory.createIdentityWithManagementKeys(user, salt, managementKeys);
    }

    //@note asset factory needs to be added as an agent
    function createTokenOnchainIdentityInIdFactory(address _token, address _tokenOwner, string memory _salt)
        external
        onlyOwnerAndAgent
        returns (address)
    {
        return idFactory.createTokenIdentity(_token, _tokenOwner, _salt);
    }

    function transferFactoryOwnershipOfIdFactory(address newOwner) external onlyOwner {
        idFactory.transferOwnership(newOwner);
    }

    /*//////////////////////////////////////////////////////////////
                        CLAIM ISSUER
    //////////////////////////////////////////////////////////////*/

    function addKeyToClaimIssuer(bytes32 key, uint256 purpose, uint256 keyType) external onlyOwner {
        claimIssuer.addKey(key, purpose, keyType);
    }

    function revokeClaimBySignatureFromClaimIssuer(bytes calldata signature) external onlyOwner {
        claimIssuer.revokeClaimBySignature(signature);
    }

    function revokeClaimFromClaimIssuer(bytes32 _claimId, address _identity) external onlyOwner returns (bool) {
        return claimIssuer.revokeClaim(_claimId, _identity);
    }

    /*//////////////////////////////////////////////////////////////
                    CLAIM TOPICS REGISTRY
    //////////////////////////////////////////////////////////////*/

    function addClaimTopicToClaimTopicsRegistry(uint256 topic) external onlyOwnerAndAgent {
        claimTopicsRegistry.addClaimTopic(topic);
    }

    function removeClaimTopicFromClaimTopicsRegistry(uint256 topic) external onlyOwnerAndAgent {
        claimTopicsRegistry.removeClaimTopic(topic);
    }

    /*//////////////////////////////////////////////////////////////
                TRUSTED ISSUERS REGISTRY
    //////////////////////////////////////////////////////////////*/

    function addTrustedIssuerAsOwnmaliAuthority(uint256[] calldata topics) external onlyOwnerAndAgent {
        trustedIssuersRegistry.addTrustedIssuer(claimIssuer, topics);
    }

    function addTrustedIssuerToTrustedIssuersRegistry(IClaimIssuer _trustedIssuer, uint256[] calldata _claimTopics)
        external
        onlyOwnerAndAgent
    {
        trustedIssuersRegistry.addTrustedIssuer(_trustedIssuer, _claimTopics);
    }

    function removeTrustedIssuerFromTrustedIssuersRegistry(IClaimIssuer _trustedIssuer) external onlyOwnerAndAgent {
        trustedIssuersRegistry.removeTrustedIssuer(_trustedIssuer);
    }

    function updateIssuerClaimTopicsInTrustedIssuersRegistry(
        IClaimIssuer _trustedIssuer,
        uint256[] calldata _claimTopics
    ) external onlyOwnerAndAgent {
        trustedIssuersRegistry.updateIssuerClaimTopics(_trustedIssuer, _claimTopics);
    }

    /*//////////////////////////////////////////////////////////////
                IDENTITY REGISTRY STORAGE
    //////////////////////////////////////////////////////////////*/

    function bindIdentityRegistryToIdentityRegistryStorage(address _identityRegistry) external onlyOwnerAndAgent {
        identityRegistryStorage.bindIdentityRegistry(_identityRegistry);
    }

    function unbindIdentityRegistryFromIdentityRegistryStorage(address _identityRegistry) external onlyOwnerAndAgent {
        identityRegistryStorage.unbindIdentityRegistry(_identityRegistry);
    }

    /*//////////////////////////////////////////////////////////////
                    IDENTITY REGISTRY
    //////////////////////////////////////////////////////////////*/

    function batchRegisterIdentityToIdentityRegistry(
        address[] calldata _userAddresses,
        IIdentity[] calldata _identities,
        uint16[] calldata _countries
    ) external onlyOwnerAndAgent {
        identityRegistry.batchRegisterIdentity(_userAddresses, _identities, _countries);
    }

    function updateIdentityInIdentityRegistry(address _userAddress, IIdentity _identity) external onlyOwnerAndAgent {
        identityRegistry.updateIdentity(_userAddress, _identity);
    }

    function updateIdentityCountryInIdentityRegistry(address _userAddress, uint16 _country) external onlyOwnerAndAgent {
        identityRegistry.updateCountry(_userAddress, _country);
    }

    function deleteIdentityFromIdentityRegistry(address _userAddress) external onlyOwnerAndAgent {
        identityRegistry.deleteIdentity(_userAddress);
    }

    function setIdentityRegistryStorage(address _identityRegistryStorage) external onlyOwner {
        identityRegistry.setIdentityRegistryStorage(_identityRegistryStorage);
    }

    function setClaimTopicsRegistry(address _claimTopicsRegistry) external onlyOwner {
        identityRegistry.setClaimTopicsRegistry(_claimTopicsRegistry);
    }

    function setTrustedIssuersRegistry(address _trustedIssuersRegistry) external onlyOwner {
        identityRegistry.setTrustedIssuersRegistry(_trustedIssuersRegistry);
    }

    function registerIdentityToIdentityRegistry(address user, uint16 country) external onlyOwnerAndAgent {
        identityRegistry.registerIdentity(user, Identity(idFactory.getIdentity(user)), country);
    }

    function addAgentToIdentityRegistry(address _agent) external onlyOwnerAndAgent {
        identityRegistry.addAgent(_agent);
    }

    function removeAgentFromIdentityRegistry(address _agent) external onlyOwnerAndAgent {
        identityRegistry.removeAgent(_agent);
    }

    /*//////////////////////////////////////////////////////////////
                            VIEW FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    //Identity view functions

    function getKeyFromIdentity(address user, bytes32 key)
        external
        view
        returns (uint256[] memory purposes, uint256 keyType, bytes32 keyValue)
    {
        Identity identity = Identity(idFactory.getIdentity(user));
        return identity.getKey(key);
    }

    function getKeyPurposesFromIdentity(address user, bytes32 key) external view returns (uint256[] memory purposes) {
        Identity identity = Identity(idFactory.getIdentity(user));
        return identity.getKeyPurposes(key);
    }

    function getKeysByPurposeFromIdentity(address user, uint256 purpose) external view returns (bytes32[] memory keys) {
        Identity identity = Identity(idFactory.getIdentity(user));
        return identity.getKeysByPurpose(purpose);
    }

    function getClaimIdsByTopicFromIdentity(address user, uint256 topic)
        external
        view
        returns (bytes32[] memory claimIds)
    {
        Identity identity = Identity(idFactory.getIdentity(user));
        return identity.getClaimIdsByTopic(topic);
    }

    function getClaimFromIdentity(address user, bytes32 claimId)
        external
        view
        returns (
            uint256 topic,
            uint256 scheme,
            address issuer,
            bytes memory signature,
            bytes memory data,
            string memory uri
        )
    {
        Identity identity = Identity(idFactory.getIdentity(user));
        return identity.getClaim(claimId);
    }

    function identityKeyHasPurpose(address user, bytes32 key, uint256 purpose) external view returns (bool) {
        Identity identity = Identity(idFactory.getIdentity(user));
        return identity.keyHasPurpose(key, purpose);
    }

    function isClaimValidOfIdentity(address user, uint256 topic, bytes calldata signature, bytes calldata data)
        external
        view
        returns (bool)
    {
        Identity identity = Identity(idFactory.getIdentity(user));
        return identity.isClaimValid(identity, topic, signature, data);
    }

    function getRecoveredAddressFromIdentity(bytes memory sig, bytes32 dataHash) external view returns (address) {
        return identity.getRecoveredAddress(sig, dataHash);
    }

    // ImplementationAuthority
    function getImplementationOfIdentity() external view returns (address) {
        return implAuthority.getImplementation();
    }

    //  IdFactory view functions
    function getIdentityInIdFactory(address _address) external view returns (address) {
        return idFactory.getIdentity(_address);
    }

    function getWalletsOfIdentity(address _identity) external view returns (address[] memory) {
        return idFactory.getWallets(_identity);
    }

    function getToken(address _identity) external view returns (address) {
        return idFactory.getToken(_identity);
    }

    function isTokenFactory(address _factory) external view returns (bool) {
        return idFactory.isTokenFactory(_factory);
    }

    function implementationAuthority() external view returns (address) {
        return idFactory.implementationAuthority();
    }

    // ClaimIssuer view functions

    function isClaimValid(address user, uint256 topic, bytes calldata signature, bytes calldata data)
        external
        view
        returns (bool)
    {
        Identity identity = Identity(idFactory.getIdentity(user));
        return claimIssuer.isClaimValid(identity, topic, signature, data);
    }

    function isClaimRevoked(bytes memory _sig) external view returns (bool) {
        return claimIssuer.isClaimRevoked(_sig);
    }

    // ClaimTopicsRegistry view functions

    function getClaimTopics() external view returns (uint256[] memory) {
        return claimTopicsRegistry.getClaimTopics();
    }

    //  TrustedIssuersRegistry view functions

    function getTrustedIssuers() external view returns (IClaimIssuer[] memory) {
        return trustedIssuersRegistry.getTrustedIssuers();
    }

    function getTrustedIssuersForClaimTopic(uint256 claimTopic) external view returns (IClaimIssuer[] memory) {
        return trustedIssuersRegistry.getTrustedIssuersForClaimTopic(claimTopic);
    }

    function isTrustedIssuer(address _issuer) external view returns (bool) {
        return trustedIssuersRegistry.isTrustedIssuer(_issuer);
    }

    function getTrustedIssuerClaimTopics(IClaimIssuer _issuer) external view returns (uint256[] memory) {
        return trustedIssuersRegistry.getTrustedIssuerClaimTopics(_issuer);
    }

    function hasClaimTopic(address _issuer, uint256 _claimTopic) external view returns (bool) {
        return trustedIssuersRegistry.hasClaimTopic(_issuer, _claimTopic);
    }

    // IdentityRegistryStorage view functions

    function linkedIdentityRegistries() external view returns (address[] memory) {
        return identityRegistryStorage.linkedIdentityRegistries();
    }

    //  IdentityRegistry view functions

    function getInvestorCountry(address user) external view returns (uint16) {
        return identityRegistry.investorCountry(user);
    }

    function getIssuerRegistry() external view returns (ITrustedIssuersRegistry) {
        return identityRegistry.issuersRegistry();
    }

    function getTopicsRegistry() external view returns (IClaimTopicsRegistry) {
        return identityRegistry.topicsRegistry();
    }

    function getIdentityStorage() external view returns (IIdentityRegistryStorage) {
        return identityRegistry.identityStorage();
    }

    function contains(address _user) external view returns (bool) {
        return identityRegistry.contains(_user);
    }

    function getRegisteredIdentity(address _user) external view returns (IIdentity) {
        return identityRegistry.identity(_user);
    }

    function isVerified(address user) external view returns (bool) {
        return identityRegistry.isVerified(user);
    }

    function getIdentityRegistry() external view returns (address) {
        return address(identityRegistry);
    }

    function getClaimIssuerInAuthority() external view returns (address) {
        return address(claimIssuer);
    }

    function _authorizeUpgrade(address newImpl) internal override onlyOwner {
        require(newImpl != address(0), "Cannot be Zero");
        emit Upgraded(newImpl);
    }

    function getIdFactory() external view returns (address) {
        return address(idFactory);
    }

    uint256[49] private __gap; //gap for future variables
}

