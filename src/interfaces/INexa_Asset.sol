// SPDX-License-Identifier: MIT
pragma solidity =0.8.17;

interface INexaToken {
    /*//////////////////////////////////////////////////////////////
                               ERC20-LIKE
    //////////////////////////////////////////////////////////////*/

    function name() external view returns (string memory);
    function symbol() external view returns (string memory);
    function decimals() external view returns (uint8);
    function version() external pure returns (string memory);

    function totalSupply() external view returns (uint256);
    function balanceOf(address _userAddress) external view returns (uint256);
    function allowance(address _owner, address _spender) external view returns (uint256);

    function transfer(address _to, uint256 _amount) external returns (bool);
    function transferFrom(address _from, address _to, uint256 _amount) external returns (bool);

    function approve(address _spender, uint256 _amount) external returns (bool);
    function increaseAllowance(address _spender, uint256 _addedValue) external returns (bool);
    function decreaseAllowance(address _spender, uint256 _subtractedValue) external returns (bool);

    /*//////////////////////////////////////////////////////////////
                      IDENTITY / COMPLIANCE (ERC-3643)
    //////////////////////////////////////////////////////////////*/

    function identityRegistry() external view returns (address);
    function compliance() external view returns (address);

    function onchainID() external view returns (address);
    function setOnchainID(address _onchainID) external;

    function setName(string calldata _name) external;
    function setSymbol(string calldata _symbol) external;

    /*//////////////////////////////////////////////////////////////
                              FREEZE LOGIC
    //////////////////////////////////////////////////////////////*/

    function isFrozen(address _userAddress) external view returns (bool);
    function getFrozenTokens(address _userAddress) external view returns (uint256);

    function setAddressFrozen(address _userAddress, bool _freeze) external;
    function freezePartialTokens(address _userAddress, uint256 _amount) external;
    function unfreezePartialTokens(address _userAddress, uint256 _amount) external;

    /*//////////////////////////////////////////////////////////////
                             BATCH OPERATIONS
    //////////////////////////////////////////////////////////////*/

    function batchTransfer(address[] calldata _toList, uint256[] calldata _amounts) external;
    function batchForcedTransfer(address[] calldata _fromList, address[] calldata _toList, uint256[] calldata _amounts)
        external;
    function batchMint(address[] calldata _toList, uint256[] calldata _amounts) external;
    function batchBurn(address[] calldata _userAddresses, uint256[] calldata _amounts) external;
    function batchSetAddressFrozen(address[] calldata _userAddresses, bool[] calldata _freeze) external;
    function batchFreezePartialTokens(address[] calldata _userAddresses, uint256[] calldata _amounts) external;
    function batchUnfreezePartialTokens(address[] calldata _userAddresses, uint256[] calldata _amounts) external;

    /*//////////////////////////////////////////////////////////////
                     FORCED TRANSFER / MINT / BURN
    //////////////////////////////////////////////////////////////*/

    function mint(address _to, uint256 _amount) external;
    function burn(address _userAddress, uint256 _amount) external;
    function forcedTransfer(address _from, address _to, uint256 _amount) external returns (bool);

    /*//////////////////////////////////////////////////////////////
                   ERC-3643 RECOVERY MECHANISM
    //////////////////////////////////////////////////////////////*/

    function recoveryAddress(address _lostWallet, address _newWallet, address _investorOnchainID)
        external
        returns (bool);

    /*//////////////////////////////////////////////////////////////
                                 PAUSING
    //////////////////////////////////////////////////////////////*/

    function paused() external view returns (bool);
    function pause() external;
    function unpause() external;

    /*//////////////////////////////////////////////////////////////
                     UPDATE IDENTITY / COMPLIANCE CONTRACTS
    //////////////////////////////////////////////////////////////*/

    function setIdentityRegistry(address _identityRegistry) external;
    function setCompliance(address _compliance) external;

    function getIdentityRegistry() external view returns (address);
    function getCompliance() external view returns (address);
   
}

interface INexaAsset is INexaToken {
    /*//////////////////////////////////////////////////////////////
                                STRUCTS
    //////////////////////////////////////////////////////////////*/

    struct TransferData {
        uint256 amount;
        uint256 transferTimestamp;
        uint256 amountRemainingToSpend;
        bool fullyUsedTokens;
        address investor;
        uint256 transferId;
    }

    /*//////////////////////////////////////////////////////////////
                                EVENTS
    //////////////////////////////////////////////////////////////*/

    event Initialized(bytes32 indexed assetId, address indexed assetOwner);
    event TransferRecorded(
        address indexed investor, uint256 indexed transferId, uint256 amount, uint256 purchaseTimestamp
    );
    event TransferTokensConsumed(address indexed user, uint256 indexed transferId, uint256 consumed, uint256 remaining);

    /*//////////////////////////////////////////////////////////////
                                INITIALIZER
    //////////////////////////////////////////////////////////////*/

    function initialize(
        string memory _name,
        string memory _symbol,
        uint8 _decimals,
        uint256 _totalSupply,
        address _identityRegistry,
        address _compliance,
        address _assetOwner,
        bytes32 _metaCID,
        address _assetFactoryAddress,
        uint256 _lockUpDuration
    ) external;

    /*//////////////////////////////////////////////////////////////
                         EXTERNAL ADMIN FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    function initialMint(address _to, uint256 _amount) external;

    function updateLockUpDuration(uint256 _lockUpDuration) external;

    function setName(string calldata _name) external;

    function setSymbol(string calldata _symbol) external;

    function setOnchainID(address _onchainID) external;

    function pause() external;

    function unpause() external;

    function updateMetaCID(bytes32 _metaCID) external;

    /*//////////////////////////////////////////////////////////////
                                GETTERS
    //////////////////////////////////////////////////////////////*/

    function getMetaCID() external view returns (bytes32);

    function getLockUpDuration() external view returns (uint256);

    function getMaxSupply() external view returns (uint256);

    function getAssetOwner() external view returns (address);

    function getUserTransferIds(address user_) external view returns (uint256[] memory);

    function getUserTransferData(address user_, uint256 transferId_)
        external
        view
        returns (
            uint256 amount,
            uint256 purchaseTimestamp,
            uint256 amountRemainingToSpend,
            bool fullyUsedTokens,
            address investor,
            uint256 id
        );

    function getOrderManager() external view returns (address);
    function getAssetManager() external view returns (address);

     function getSPV() external view returns (address);

    /*//////////////////////////////////////////////////////////////
                         ERC20 OVERRIDES (PUBLIC)
    //////////////////////////////////////////////////////////////*/

    function transfer(address _to, uint256 _amount) external returns (bool);

    function transferFrom(address _from, address _to, uint256 _amount) external returns (bool);

    /*//////////////////////////////////////////////////////////////
                         ADMIN: EMERGENCY UNLOCK
    //////////////////////////////////////////////////////////////*/

    function forceUnlock(
        uint256 amount,
        uint256 timestamp,
        uint256 remainingAmount,
        bool fullyUsedTokens,
        address investor,
        uint256 transferId
    ) external;
}
