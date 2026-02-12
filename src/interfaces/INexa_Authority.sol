// SPDX-License-Identifier: MIT
pragma solidity =0.8.17;

/*//////////////////////////////////////////////////////////////
                        EXTERNAL TYPES
//////////////////////////////////////////////////////////////*/

import "@onchain-id/solidity/contracts/interface/IClaimIssuer.sol";
import "@onchain-id/solidity/contracts/interface/IIdentity.sol";
import "@erc3643/registry/interface/ITrustedIssuersRegistry.sol";
import "@erc3643/registry/interface/IClaimTopicsRegistry.sol";
import "@erc3643/registry/interface/IIdentityRegistryStorage.sol";

/*//////////////////////////////////////////////////////////////
                    NEXA AUTHORITY INTERFACE
//////////////////////////////////////////////////////////////*/

interface INexaAuthority {
    /*//////////////////////////////////////////////////////////////
                            INITIALIZATION
    //////////////////////////////////////////////////////////////*/

    function initialize(address initialManagementKey) external;

    /*//////////////////////////////////////////////////////////////
                        IDENTITY OPERATIONS
    //////////////////////////////////////////////////////////////*/

    function issueClaimToIdentity(
        address user,
        uint256 topic,
        uint256 scheme,
        bytes calldata signature,
        bytes calldata data,
        string calldata uri
    ) external;

    function revokeClaimFromIdentity(address user, uint256 topic) external;

    function addKeyToIdentity(address user, bytes32 key, uint256 purpose, uint256 keyType) external;

    function removeKeyFromIdentity(address user, bytes32 key, uint256 purpose) external;

    /*//////////////////////////////////////////////////////////////
                IMPLEMENTATION AUTHORITY (UPGRADES)
    //////////////////////////////////////////////////////////////*/

    function updateImplementationOfIdentity(address newImplementation) external;

    /*//////////////////////////////////////////////////////////////
                            ID FACTORY
    //////////////////////////////////////////////////////////////*/

    function addTokenFactoryToIdFactory(address factory) external;

    function removeTokenFactoryFromIdFactory(address factory) external;

    function createUserIdentityInIdFactory(address user, string calldata salt) external returns (address);

    function createUserIdentityWithIssuerAsManagerInIdFactory(
        address user,
        string calldata salt,
        bytes32[] calldata managementKeys
    ) external returns (address);

    function createTokenOnchainIdentityInIdFactory(address token, address tokenOwner, string calldata salt)
        external
        returns (address);

    function transferFactoryOwnershipOfIdFactory(address newOwner) external;

    /*//////////////////////////////////////////////////////////////
                            CLAIM ISSUER
    //////////////////////////////////////////////////////////////*/

    function addKeyToClaimIssuer(bytes32 key, uint256 purpose, uint256 keyType) external;

    function revokeClaimBySignatureFromClaimIssuer(bytes calldata signature) external;

    function revokeClaimFromClaimIssuer(bytes32 claimId, address identity) external returns (bool);

    /*//////////////////////////////////////////////////////////////
                        CLAIM TOPICS REGISTRY
    //////////////////////////////////////////////////////////////*/

    function addClaimTopicToClaimTopicsRegistry(uint256 topic) external;

    function removeClaimTopicFromClaimTopicsRegistry(uint256 topic) external;

    /*//////////////////////////////////////////////////////////////
                    TRUSTED ISSUERS REGISTRY
    //////////////////////////////////////////////////////////////*/

    function addTrustedIssuerAsOwnmaliAuthority(uint256[] calldata topics) external;

    function addTrustedIssuerToTrustedIssuersRegistry(IClaimIssuer trustedIssuer, uint256[] calldata claimTopics)
        external;

    function removeTrustedIssuerFromTrustedIssuersRegistry(IClaimIssuer trustedIssuer) external;

    function updateIssuerClaimTopicsInTrustedIssuersRegistry(IClaimIssuer trustedIssuer, uint256[] calldata claimTopics)
        external;

    /*//////////////////////////////////////////////////////////////
                IDENTITY REGISTRY STORAGE
    //////////////////////////////////////////////////////////////*/

    function bindIdentityRegistryToIdentityRegistryStorage(address identityRegistry) external;

    function unbindIdentityRegistryFromIdentityRegistryStorage(address identityRegistry) external;

    /*//////////////////////////////////////////////////////////////
                        IDENTITY REGISTRY
    //////////////////////////////////////////////////////////////*/

    function batchRegisterIdentityToIdentityRegistry(
        address[] calldata users,
        IIdentity[] calldata identities,
        uint16[] calldata countries
    ) external;

    function registerIdentityToIdentityRegistry(address user, uint16 country) external;

    function updateIdentityInIdentityRegistry(address user, IIdentity identity) external;

    function updateIdentityCountryInIdentityRegistry(address user, uint16 country) external;

    function deleteIdentityFromIdentityRegistry(address user) external;

    function setIdentityRegistryStorage(address identityRegistryStorage) external;

    function setClaimTopicsRegistry(address claimTopicsRegistry) external;

    function setTrustedIssuersRegistry(address trustedIssuersRegistry) external;

    function addAgentToIdentityRegistry(address agent) external;

    function removeAgentFromIdentityRegistry(address agent) external;

    /*//////////////////////////////////////////////////////////////
                            VIEW FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    // Identity
    function getKeyFromIdentity(address user, bytes32 key)
        external
        view
        returns (uint256[] memory purposes, uint256 keyType, bytes32 keyValue);

    function getKeyPurposesFromIdentity(address user, bytes32 key) external view returns (uint256[] memory);

    function getKeysByPurposeFromIdentity(address user, uint256 purpose) external view returns (bytes32[] memory);

    function getClaimIdsByTopicFromIdentity(address user, uint256 topic) external view returns (bytes32[] memory);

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
        );

    function identityKeyHasPurpose(address user, bytes32 key, uint256 purpose) external view returns (bool);

    function isClaimValidOfIdentity(address user, uint256 topic, bytes calldata signature, bytes calldata data)
        external
        view
        returns (bool);

    function getRecoveredAddressFromIdentity(bytes memory sig, bytes32 dataHash) external view returns (address);

    // Implementation Authority
    function getImplementationOfIdentity() external view returns (address);

    // IdFactory
    function getIdentityInIdFactory(address wallet) external view returns (address);

    function getWalletsOfIdentity(address identity) external view returns (address[] memory);

    function getToken(address identity) external view returns (address);

    function isTokenFactory(address factory) external view returns (bool);

    function implementationAuthority() external view returns (address);

    function getIdFactory() external view returns (address);

    // ClaimIssuer
    function isClaimValid(address user, uint256 topic, bytes calldata signature, bytes calldata data)
        external
        view
        returns (bool);

    function isClaimRevoked(bytes calldata signature) external view returns (bool);

    // ClaimTopicsRegistry
    function getClaimTopics() external view returns (uint256[] memory);

    // TrustedIssuersRegistry
    function getTrustedIssuers() external view returns (IClaimIssuer[] memory);

    function getTrustedIssuersForClaimTopic(uint256 claimTopic) external view returns (IClaimIssuer[] memory);

    function isTrustedIssuer(address issuer) external view returns (bool);

    function getTrustedIssuerClaimTopics(IClaimIssuer issuer) external view returns (uint256[] memory);

    function hasClaimTopic(address issuer, uint256 claimTopic) external view returns (bool);

    // IdentityRegistryStorage
    function linkedIdentityRegistries() external view returns (address[] memory);

    // IdentityRegistry
    function getInvestorCountry(address user) external view returns (uint16);

    function getIssuerRegistry() external view returns (ITrustedIssuersRegistry);

    function getTopicsRegistry() external view returns (IClaimTopicsRegistry);

    function getIdentityStorage() external view returns (IIdentityRegistryStorage);

    function contains(address user) external view returns (bool);

    function getRegisteredIdentity(address user) external view returns (IIdentity);

    function isVerified(address user) external view returns (bool);

    function getIdentityRegistry() external view returns (address);

    function getClaimIssuerInAuthority() external view returns (address);
}
