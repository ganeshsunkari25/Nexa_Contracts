// SPDX-License-Identifier: MIT
pragma solidity =0.8.17;

import {Initializable} from "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import {UUPSUpgradeable} from "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import {ReentrancyGuardUpgradeable} from "@openzeppelin/contracts-upgradeable/security/ReentrancyGuardUpgradeable.sol";

// import {IModularCompliance} from "../interfaces/IModularCompliance.sol";

import {NexaToken} from "./Nexa_Token.sol";
import {INexaAssetFactory} from "../interfaces/INexa_AssetFactory.sol";
import {INexaOrderManager} from "../interfaces/INexa_OrderManager.sol";

/// @title NexaAsset (ERC-3643 Standard) with per-transfer lock tracking
contract NexaAsset is Initializable, UUPSUpgradeable, ReentrancyGuardUpgradeable, NexaToken {
    bytes32 public assetId;
    bytes32 public metaCID;
    address public assetOwner;
    uint256 public lockUpDuration; // duration in days

    INexaAssetFactory public assetFactoryAddress;

    // IClaimIssuerRegistry public issuerRegistry;
    // IClaimRegistry public claimRegistry;

    /// Transfer tracking struct
    struct TransferData {
        uint256 amount; // original amount for this transfer record
        uint256 transferTimestamp; // when tokens were received
        uint256 amountRemainingToSpend; // remaining unlocked spendable amount
        bool fullyUsedTokens; // true when amountRemainingToSpend == 0
        address investor; // owner of this transfer record
        uint256 transferId; // monotonically increasing id
    }

    // user => list of transferIds (for iteration)
    mapping(address => uint256[]) public _userTransferIds;

    // user => transferId => TransferData
    mapping(address => mapping(uint256 => TransferData)) public _userTransferData;

    // global transfer counter
    uint256 public transferCounter;

    bool private _inForcedTransfer;

    /*//////////////////////////////////////////////////////////////
                                  EVENTS
    //////////////////////////////////////////////////////////////*/

    event Initialized(bytes32 indexed assetId, address indexed assetOwner);
    event TransferRecorded(
        address indexed investor, uint256 indexed transferId, uint256 amount, uint256 purchaseTimestamp
    );
    event TransferTokensConsumed(address indexed user, uint256 indexed transferId, uint256 consumed, uint256 remaining);

    /*//////////////////////////////////////////////////////////////
                                  EVENTS
    //////////////////////////////////////////////////////////////*/

    error ZeroAssetOwner();
    error ZeroIdentityRegistry();
    error ZeroCompliance();
    error TotalSupplyLessthanZero();
    error UnauthorizedCall();
    error EmptyString();
    error EmptySymbol();
    error InvalidAddress();
    error InvalidAmount();
    error NoRecordsFound();
    error NoUnlockedTransfersAvailble();
    error InsufficientUnclockedBalance();
    error ZeroTransferAmount();
    error RecipientNotVerified();
    error TransferNotCompliant();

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
    ) external initializer {
        if(_assetOwner == address(0)) revert ZeroAssetOwner();
        if(_identityRegistry == address(0)) revert ZeroIdentityRegistry();
        if(_compliance == address(0)) revert ZeroCompliance();

        __UUPSUpgradeable_init();
        __ReentrancyGuard_init();

        NexaToken.init(_identityRegistry, _compliance, _name, _symbol, _decimals, _totalSupply, _assetOwner);

        assetOwner = _assetOwner;
        metaCID = _metaCID;
        lockUpDuration = _lockUpDuration;
        assetFactoryAddress = INexaAssetFactory(_assetFactoryAddress);

        // Pre-mint the entire supply to the asset owner.
        if(_totalSupply <= 0) revert TotalSupplyLessthanZero();

        emit Initialized(assetId, assetOwner);
    }

    modifier onlyAssetFactoryAndAdmin() {
        _onlyAssetFactoryAndAdmin();
        _;
    }

    function _onlyAssetFactoryAndAdmin() internal  {
        if(msg.sender != address(assetFactoryAddress) && !hasRole(DEFAULT_ADMIN_ROLE, msg.sender)) revert UnauthorizedCall();
    }

    /*//////////////////////////////////////////////////////////////
                           EXTERNAL ADMIN FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    function initialMint(address _to, uint256 _amount) external {
        if(msg.sender != address(assetFactoryAddress)) revert UnauthorizedCall();
        _mint(_to, _amount);
    }

    /// @notice update lockup duration (seconds)
    function updateLockUpDuration(uint256 _lockUpDuration) external onlyRole(DEFAULT_ADMIN_ROLE) {
        lockUpDuration = _lockUpDuration;
    }

    /**
     *  @dev See {IToken-setName}.
     */
    function setName(string calldata _name) external override onlyRole(DEFAULT_ADMIN_ROLE) {
        if(keccak256(abi.encode(_name)) == keccak256(abi.encode(""))) revert EmptyString();
        _tokenName = _name;
        emit UpdatedTokenInformation(_tokenName, _tokenSymbol, _tokenDecimals, _TOKEN_VERSION, _tokenOnchainID);
    }

    /**
     *  @dev See {IToken-setSymbol}.
     */
    function setSymbol(string calldata _symbol) external override onlyRole(DEFAULT_ADMIN_ROLE) {
        if(keccak256(abi.encode(_symbol)) == keccak256(abi.encode(""))) revert EmptySymbol();
        _tokenSymbol = _symbol;
        emit UpdatedTokenInformation(_tokenName, _tokenSymbol, _tokenDecimals, _TOKEN_VERSION, _tokenOnchainID);
    }

    /**
     *  @dev See {IToken-setOnchainID}.
     *  if _onchainID is set at zero address it means no ONCHAINID is bound to this token
     */
    function setOnchainID(address _onchainID) external override onlyAssetFactoryAndAdmin {
        _tokenOnchainID = _onchainID;
        emit UpdatedTokenInformation(_tokenName, _tokenSymbol, _tokenDecimals, _TOKEN_VERSION, _tokenOnchainID);
    }

    /// @notice pause transfers/approvals/etc.
    function pause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _tokenPaused = true;
        emit Paused(msg.sender);
    }

    /// @notice unpause transfers/approvals/etc.
    function unpause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _tokenPaused = false;
        emit Unpaused(msg.sender);
    }

    /// @notice update meta CID
    function updateMetaCID(bytes32 _metaCID) external onlyRole(DEFAULT_ADMIN_ROLE) {
        metaCID = _metaCID;
    }

    /// @notice get meta cid
    function getMetaCID() external view returns (bytes32) {
        return metaCID;
    }

    /// @notice get asset manager from factory
    function getAssetManager() public view returns (address) {
        return assetFactoryAddress.assetManagerOf(address(this));
    }

    /// @notice get order manager from factory
    function getOrderManager() public view returns (address) {
        return assetFactoryAddress.orderManagerOf(address(this));
    }

    /// @notice get lockup duration
    function getLockUpDuration() external view returns (uint256) {
        return lockUpDuration;
    }

    /// @notice get asset owner
    function getAssetOwner() external view returns (address) {
        return assetOwner;
    }

    function getSPV() external view returns (address) {
        return assetFactoryAddress.getAssetSPV(address(this));
    }

    /*//////////////////////////////////////////////////////////////
                         OVERRIDDEN ERC20 FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice ERC20 transfer with reentrancy protection.
    /// All main checks (paused, frozen, identity, compliance) live in the parent.
    function transfer(address _to, uint256 _amount) public virtual override nonReentrant returns (bool) {
        return super.transfer(_to, _amount);
    }

    /// @notice ERC20 transferFrom with reentrancy protection.
    function transferFrom(address _from, address _to, uint256 _amount)
        public
        virtual
        override
        nonReentrant
        returns (bool)
    {
        return super.transferFrom(_from, _to, _amount);
    }

    function forcedTransfer(address _from, address _to, uint256 _amount)
        public
        override
        onlyRole(DEFAULT_ADMIN_ROLE)
        returns (bool)
    {
        _inForcedTransfer = true;
        bool result = super.forcedTransfer(_from, _to, _amount);
        _inForcedTransfer = false;
        return result;
    }

    /*//////////////////////////////////////////////////////////////
                     LOCKUP & TRANSFER RECORDING HOOK
    //////////////////////////////////////////////////////////////*/

    /// @dev Hook called before every transfer/mint/burn.
    /// Implements:
    ///  - identity & compliance checks on both sides
    ///  - per-transfer lockup tracking and consumption
    function _beforeTokenTransfer(address _from, address _to, uint256 _amount) internal virtual override {
        // Skip checks for pure mint (from == 0) or burn (to == 0).
        //skip check for assetManager contract
        if (_from == address(0) || _to == address(0)) {
            return;
        }

        if(_from == address(0)) revert InvalidAddress();
        if(_to == address(0)) revert InvalidAddress();
        if(_amount <= 0) revert ZeroTransferAmount();
        if(!_tokenIdentityRegistry.isVerified(_to)) revert RecipientNotVerified();
        if(!_tokenCompliance.canTransfer(_from, _to, _amount)) revert TransferNotCompliant();

        if (_from != getAssetManager() && !_inForcedTransfer) {
            _validateAndConsume(_from, _amount);
            require(_tokenIdentityRegistry.isVerified(_from), "Sender not verified");
        }
        _createTransferRecord(_to, _amount);
    }

    /*//////////////////////////////////////////////////////////////
                     TRANSFER RECORDS & LOCKUP LOGIC
    //////////////////////////////////////////////////////////////*/

    /// @dev Create a new TransferData record for tokens received by `investor_`.
    function _createTransferRecord(address investor_, uint256 amount_) internal {
        require(investor_ != address(0), "Invalid investor");
        require(amount_ >= 1e18, "At least one token");

        uint256 tid = ++transferCounter;
        TransferData storage td = _userTransferData[investor_][tid];

        require(td.transferId == 0, "Transfer record exists");

        td.amount = amount_;
        td.transferTimestamp = block.timestamp;
        td.amountRemainingToSpend = amount_;
        td.fullyUsedTokens = false;
        td.investor = investor_;
        td.transferId = tid;

        _userTransferIds[investor_].push(tid);

        emit TransferRecorded(investor_, tid, amount_, block.timestamp);
    }

    /// @notice Return user's transfer ids.
    function getUserTransferIds(address user_) external view returns (uint256[] memory) {
        return _userTransferIds[user_];
    }

    /// @notice Admin-only function to override a transfer record (emergency unlock).
    function forceUnlock(
        uint256 amount,
        uint256 timestamp,
        uint256 remainingAmount,
        bool fullyUsedTokens,
        address investor,
        uint256 transferId
    ) external onlyRole(DEFAULT_ADMIN_ROLE) {
        TransferData storage td = _userTransferData[investor][transferId];
        if(td.investor == address(0)) revert InvalidAddress();

        td.amount = amount;
        td.transferTimestamp = timestamp;
        td.amountRemainingToSpend = remainingAmount;
        td.fullyUsedTokens = fullyUsedTokens;
        td.investor = investor;
        td.transferId = transferId;

        emit TransferRecorded(investor, transferId, amount, timestamp);
    }

    /// @notice Return TransferData for user+transferId.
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
        )
    {
        TransferData storage td = _userTransferData[user_][transferId_];
        if(td.investor == address(0)) revert InvalidAddress();

        return
            (td.amount, td.transferTimestamp, td.amountRemainingToSpend, td.fullyUsedTokens, td.investor, td.transferId);
    }

    /// @dev Called for non-owner sends to ensure user has enough unlocked tokens and consumes them FIFO.
    function _validateAndConsume(address user, uint256 amount) internal {
        if(user == address(0)) revert InvalidAddress();
        if(amount < 1e18) revert InvalidAmount();

        uint256[] storage ids = _userTransferIds[user];
        if(ids.length <= 0) revert NoRecordsFound();

        uint256 remainingToConsume = amount;
        uint256 unlockedFound = 0;

        for (uint256 i = 0; i < ids.length && remainingToConsume > 0; ++i) {
            uint256 tid = ids[i];
            TransferData storage td = _userTransferData[user][tid];

            if (td.investor == address(0) || td.fullyUsedTokens) {
                continue;
            }

            // Check lock expiry.
            if (block.timestamp < td.transferTimestamp + lockUpDuration) {
                continue;
            }

            if (td.amountRemainingToSpend == 0) {
                td.fullyUsedTokens = true;
                continue;
            }

            unlockedFound += td.amountRemainingToSpend;

            uint256 consume =
                td.amountRemainingToSpend >= remainingToConsume ? remainingToConsume : td.amountRemainingToSpend;

            td.amountRemainingToSpend -= consume;
            remainingToConsume -= consume;

            emit TransferTokensConsumed(user, tid, consume, td.amountRemainingToSpend);

            if (td.amountRemainingToSpend == 0) {
                td.fullyUsedTokens = true;
            }
        }

        if(unlockedFound <= 0) revert NoUnlockedTransfersAvailble();
        if(remainingToConsume != 0) revert InsufficientUnclockedBalance();
    }

    /*//////////////////////////////////////////////////////////////
                         UUPS UPGRADABILITY GUARD
    //////////////////////////////////////////////////////////////*/

    function _authorizeUpgrade(address newImplementation) internal view override onlyRole(DEFAULT_ADMIN_ROLE) {
        if(newImplementation == address(0)) revert InvalidAddress();
    }

    uint256[48] private __gap;
}
