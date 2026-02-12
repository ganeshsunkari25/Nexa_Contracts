// SPDX-License-Identifier: MIT
pragma solidity =0.8.17;

interface INexaOrderManager {
    // =============================================================
    // =======================   ENUMS   ============================
    // =============================================================
    enum PurchaseOrderStatus {
        Pending,
        Completed,
        Cancelled
    }

    // =============================================================
    // =======================  STRUCTS  ============================
    // =============================================================
    struct PurchaseOrder {
        address investor;
        uint256 amount;
        PurchaseOrderStatus status;
        uint48 createdAt;
    }


    // =============================================================
    // ====================  READ FUNCTIONS  ========================
    // =============================================================

    function getPurchaseOrder(uint256 orderId) external view returns (PurchaseOrder memory);

    // =============================================================
    // ====================  WRITE FUNCTIONS  =======================
    // =============================================================

    function initialize(
        address assetToken_,
        address assetManager_,
        address assetOwner_,
        address admin_,
        address factory_
    ) external;

    function createOrder(address investor_, uint256 amount_) external returns (uint256 orderId_);

    function cancelOrder(uint256 orderId_) external;

    function completeOrder(uint256 orderId_) external;

    function pause() external;

    function unpause() external;
}
