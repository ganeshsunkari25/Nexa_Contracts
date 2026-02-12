// SPDX-License-Identifier: MIT
pragma solidity =0.8.17;

interface INexaAssetManager {



    function initialize(
        address admin_,
        address spvContract_,
        string calldata spvId_,
        string calldata assetId_,
        address assetOwner_,
        address assetToken_,
        address factory_
    ) external;

    /// @notice Transfers tokens using `transferFrom` after verifying allowance
    /// @param to_ Destination address
    /// @param amount_ Number of tokens to transfer
    function transferTokens(address to_, uint256 amount_) external;

    /// @notice Pauses all manager functionality (admin only)
    function pause() external;

    /// @notice Unpauses manager functionality (admin only)
    function unpause() external;

    /// @notice Returns the SPV contract address this manager belongs to
    function spvContract() external view returns (address);

    /// @notice Returns the unique SPV ID
    function spvId() external view returns (bytes32);

    /// @notice Returns the unique Asset ID
    function assetId() external view returns (bytes32);

    /// @notice Returns the address of the asset owner
    function assetOwner() external view returns (address);

    /// @notice Returns the address of the asset token
    function assetToken() external view returns (address);
}
