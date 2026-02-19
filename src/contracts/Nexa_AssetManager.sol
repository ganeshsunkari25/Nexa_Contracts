// SPDX-License-Identifier: MIT
pragma solidity =0.8.17;

import {Initializable} from "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import {ReentrancyGuardUpgradeable} from "@openzeppelin/contracts-upgradeable/security/ReentrancyGuardUpgradeable.sol";
import {UUPSUpgradeable} from "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import {AccessControlUpgradeable} from "@openzeppelin/contracts-upgradeable/access/AccessControlUpgradeable.sol";
import {PausableUpgradeable} from "@openzeppelin/contracts-upgradeable/security/PausableUpgradeable.sol";
import {NexaValidation} from "./Nexa_Validation.sol";
import {INexaAsset} from "../interfaces/INexa_Asset.sol";
import {INexaAssetFactory} from "../interfaces/INexa_AssetFactory.sol";

/// @title NexaAssetManager
/// @notice Manages token movements within an SPV, enforcing roles, pause controls, and upgradeability protections
contract NexaAssetManager is
    Initializable,
    UUPSUpgradeable,
    AccessControlUpgradeable,
    PausableUpgradeable,
    ReentrancyGuardUpgradeable
{
    INexaAssetFactory public factory;

    struct StorageV1 {
        address spvContract;
        string spvId;
        string assetId;
        address assetOwner;
        address assetToken;
    }

    uint256 private constant _STORAGE_SLOT = uint256(keccak256("nexa.manager.v1")) - 1;

    function _s() private pure returns (StorageV1 storage s) {
        bytes32 slot = bytes32(_STORAGE_SLOT);
        assembly ("memory-safe") {
            s.slot := slot
        }
    }

    /// @notice Emitted after initialization
    event AssetManagerInitialized(
        address indexed spvContract,
        string indexed spvId,
        string indexed assetId,
        address assetOwner,
        address assetToken
    );

    /// @notice Emitted when tokens are transferred through this manager
    event TokensTransferred(address indexed from, address indexed to, uint256 amount);

    error ZeroAddress();
    error ZeroAmount();

    /// @notice Sets initial config for asset management
    /// @param admin_ Address granted roles and upgrade rights
    /// @param spvContract_ SPV contract address
    /// @param spvId_ SPV unique identifier
    /// @param assetId_ Asset unique identifier
    /// @param assetOwner_ Owner address of the tokenized asset
    /// @param assetToken_ ERC‑20 token address representing the asset
    function initialize(
        address admin_,
        address spvContract_,
        string calldata spvId_,
        string calldata assetId_,
        address assetOwner_,
        address assetToken_,
        address factory_
    ) external initializer {
        NexaValidation.validateAddress(admin_, "admin");
        NexaValidation.validateAddress(spvContract_, "spvContract");
        NexaValidation.validateString(spvId_, 256, "spvId");
        NexaValidation.validateString(assetId_, 256, "assetId");
        NexaValidation.validateAddress(assetOwner_, "assetOwner");
        NexaValidation.validateAddress(assetToken_, "assetToken");
        NexaValidation.validateAddress(factory_, "factory");

        __AccessControl_init();
        __Pausable_init();
        __UUPSUpgradeable_init();
        __ReentrancyGuard_init();

        StorageV1 storage s = _s();
        s.spvContract = spvContract_;
        s.spvId = spvId_;
        s.assetId = assetId_;
        s.assetOwner = assetOwner_;
        s.assetToken = assetToken_;

        _grantRole(DEFAULT_ADMIN_ROLE, admin_);
        factory = INexaAssetFactory(factory_);

        emit AssetManagerInitialized(spvContract_, spvId_, assetId_, assetOwner_, assetToken_);
    }

    modifier onlyOrderManagerAndAssetOwner() {
        if(
            msg.sender != _s().assetOwner && msg.sender != factory.orderManagerOf(_s().assetToken)
        )
        revert("Only asset owner or order manager can call");
        _;
    }

    /// @notice Transfers tokens using the spender allowance for approved operations
    /// @param to_ Recipient address
    /// @param amount_ Amount to transfer
    function transferTokens(address to_, uint256 amount_)
        external
        whenNotPaused
        nonReentrant
        onlyOrderManagerAndAssetOwner
    {
        NexaValidation.validateAddress(to_, "to");
        NexaValidation.validateAmount(amount_, "amount");
        // if(amount_ <= 0) revert ZeroAmount();

        INexaAsset token = INexaAsset(_s().assetToken);

        token.transfer(to_, amount_);
        emit TokensTransferred(address(this), to_, amount_);
    }

    /// @notice Pauses manager functions; admin only
    function pause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _pause();
    }

    /// @notice Resumes manager functions; admin only
    function unpause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _unpause();
    }

    /// @notice Authorization hook for UUPS upgradeability; restricts upgrade to admin only and ensures implementation is a contract
    /// @param newImpl_ Address of proposed new implementation
    function _authorizeUpgrade(address newImpl_) internal override onlyRole(DEFAULT_ADMIN_ROLE) {
        if(newImpl_ == address(0)) revert ZeroAddress();
        // emit Upgraded(newImpl_);
    }

    /// @notice Address of SPV that owns this manager contract
    function spvContract() external view returns (address) {
        return _s().spvContract;
    }

    /// @notice Unique SPV identifier
    function spvId() external view returns (string memory) {
        return _s().spvId;
    }

    /// @notice Unique asset identifier
    function assetId() external view returns (string memory) {
        return _s().assetId;
    }

    /// @notice Owner address of the asset
    function assetOwner() external view returns (address) {
        return _s().assetOwner;
    }

    /// @notice Token contract address representing the asset
    function assetToken() external view returns (address) {
        return _s().assetToken;
    }

    /// @dev Reserved storage gap to maintain compatibility with EIP-7201
    uint256[47] private __gap;
}
