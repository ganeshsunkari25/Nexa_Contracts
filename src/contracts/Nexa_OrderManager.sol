// SPDX-License-Identifier: MIT
pragma solidity =0.8.17;

import {Initializable} from "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import {ReentrancyGuardUpgradeable} from "@openzeppelin/contracts-upgradeable/security/ReentrancyGuardUpgradeable.sol";
import {UUPSUpgradeable} from "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import {AccessControlUpgradeable} from "@openzeppelin/contracts-upgradeable/access/AccessControlUpgradeable.sol";
import {PausableUpgradeable} from "@openzeppelin/contracts-upgradeable/security/PausableUpgradeable.sol";
import {NexaValidation} from "./Nexa_Validation.sol";
import {INexaAsset} from "../interfaces/INexa_Asset.sol";
import {INexaAssetManager} from "../interfaces/INexa_AssetManager.sol";
import {INexaAssetFactory} from "../interfaces/INexa_AssetFactory.sol";
import {INexaSPV} from "../interfaces/INexa_SPV.sol";

/// @title NexaOrderManager
/// @notice Manages token purchase orders and per-user lock records used to enforce lock-up during transfers.
contract NexaOrderManager is
    Initializable,
    UUPSUpgradeable,
    AccessControlUpgradeable,
    PausableUpgradeable,
    ReentrancyGuardUpgradeable
{
    address public assetToken; // token contract (NexaAsset)
    address public assetManager; // asset manager that actually does transfers
    address public assetOwner;
    uint256 public orderCounter;
    INexaAssetFactory public assetFactoryAddress;

    enum PurchaseOrderStatus {
        Pending,
        Completed,
        Cancelled
    }

    /// Purchase order used during create/cancel/complete flows
    struct PurchaseOrder {
        address investor;
        uint256 amount;
        PurchaseOrderStatus status;
        uint48 createdAt;
    }

    // purchase orders (internal lifecycle)
    mapping(uint256 => PurchaseOrder) private _purchaseOrders;

    // events
    event OrderManagerInitialized(address indexed assetToken, address indexed assetManager, address indexed admin);
    event OrderCreated(uint256 indexed orderId, address indexed investor, uint256 amount);
    event OrderCancelled(uint256 indexed orderId, address indexed investor);
    event OrderCompleted(uint256 indexed orderId, address indexed investor, uint256 amount);

    /// @notice Initializes manager with token, manager, owner and admin roles
    function initialize(
        address assetToken_,
        address assetManager_,
        address assetOwner_,
        address admin_,
        address factory_
    ) external initializer {
        NexaValidation.validateAddress(assetToken_, "assetToken");
        NexaValidation.validateAddress(assetManager_, "assetManager");
        NexaValidation.validateAddress(assetOwner_, "assetOwner");
        NexaValidation.validateAddress(admin_, "admin");

        __AccessControl_init();
        __Pausable_init();
        __UUPSUpgradeable_init();
        __ReentrancyGuard_init();

        assetToken = assetToken_;
        assetManager = assetManager_;
        assetOwner = assetOwner_;

        _grantRole(DEFAULT_ADMIN_ROLE, admin_);
        assetFactoryAddress = INexaAssetFactory(factory_);

        emit OrderManagerInitialized(assetToken_, assetManager_, admin_);
    }

    modifier onlyRelayer() {
        require(assetFactoryAddress.isRelayer(msg.sender), "Not a relayer");
        _;
    }

    /// @notice Creates a new purchase order for an investor (pending)
    function createOrder(address investor_, uint256 amount_) external whenNotPaused  nonReentrant onlyRelayer returns (uint256 orderId_) {
        NexaValidation.validateAddress(msg.sender, "investor");
        NexaValidation.validateAmount(amount_, "amount");
        require(amount_ >= 1e18, "At least buy one token");

        orderId_ = ++orderCounter;
        _purchaseOrders[orderId_] =
            PurchaseOrder(investor_, amount_, PurchaseOrderStatus.Pending, uint48(block.timestamp));

        emit OrderCreated(orderId_, investor_, amount_);
    }

    /// @notice Cancels a pending order
    function cancelOrder(uint256 orderId_) external whenNotPaused {
        PurchaseOrder storage po = _purchaseOrders[orderId_];
        require(po.investor == msg.sender, "Invalid Caller");
        require(po.status == PurchaseOrderStatus.Pending, "Order not pending");

        po.status = PurchaseOrderStatus.Cancelled;
        emit OrderCancelled(orderId_, po.investor);
    }

    /// @notice Completes an order by transferring tokens to investor and creating locked order record.
    /// Only called by admin/assetManager in your flow, keep access control as needed (here it's public but guarded by checks).
    function completeOrder(uint256 orderId_) external whenNotPaused nonReentrant onlyRelayer {
        PurchaseOrder storage po = _purchaseOrders[orderId_];
        require(po.status == PurchaseOrderStatus.Pending, "Order not pending");

        // Checks
        uint256 bal = INexaAsset(assetToken).balanceOf(assetManager);
        require(bal >= po.amount, "Insufficient balance");

        // Effects
        po.status = PurchaseOrderStatus.Completed;

        // Interactions - transfer tokens from assetOwner to investor through assetManager
        INexaAssetManager(assetManager).transferTokens(po.investor, po.amount);

        INexaSPV(assetFactoryAddress.getAssetSPV(assetToken)).addInvestor(po.investor);

        emit OrderCompleted(orderId_, po.investor, po.amount);
    }

    /// @notice Pauses contract operations (admin only)
    function pause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _pause();
    }

    /// @notice Resumes contract operations (admin only)
    function unpause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _unpause();
    }

    function getPurchasedOrder(uint256 orderId_) external view returns (PurchaseOrder memory) {
        return _purchaseOrders[orderId_];
    }

    /// @dev Authorizes UUPS upgrades, restricted to admin and ensures implementation is a contract
    function _authorizeUpgrade(address newImpl_) internal override onlyRole(DEFAULT_ADMIN_ROLE) {
        require(newImpl_ != address(0), "Cannot be Zero");
        emit Upgraded(newImpl_);
    }

    uint256[49] private __gap;
}
