// SPDX-License-Identifier: MIT
pragma solidity =0.8.17;

import "@erc3643/token/IToken.sol";
import "@onchain-id/solidity/contracts/interface/IIdentity.sol";
import "@erc3643/token/TokenStorage.sol";
import {AccessControlUpgradeable} from "@openzeppelin/contracts-upgradeable/access/AccessControlUpgradeable.sol";

abstract contract NexaToken is IToken, TokenStorage, AccessControlUpgradeable {
    /*//////////////////////////////////////////////////////////////
                                MODIFIERS
    //////////////////////////////////////////////////////////////*/

    /// @dev Modifier to make a function callable only when the contract is not paused.
    modifier whenNotPaused() {
        require(!_tokenPaused, "Pausable: paused");
        _;
    }

    /// @dev Modifier to make a function callable only when the contract is paused.
    modifier whenPaused() {
        require(_tokenPaused, "Pausable: not paused");
        _;
    }
    /*//////////////////////////////////////////////////////////////
                                ERRORS
    //////////////////////////////////////////////////////////////*/
    error LengthMismatch();
    error InsufficientBalance();
    error TransferAmountExceedsBalance();
    error ZeroAddress();
    error InvalidKey();
    error InvalidRecipient();
    error InvalidIdentity();
    error CompilanceNotFollowed();
    error InvalidDecimals();
    error AmountExceedsBalance();
    error AmountExceedsFrozenTokens();

    /*//////////////////////////////////////////////////////////////
                                INITIALIZER
    //////////////////////////////////////////////////////////////*/

    /// @dev Base initializer for the token.
    function init(
        address _identityRegistry,
        address _compliance,
        string memory _name,
        string memory _symbol,
        uint8 _decimals,
        uint256 _totalSupply,
        address _assetOwner
    ) public onlyInitializing {
        if(_identityRegistry == address(0) || _compliance == address(0)) revert ZeroAddress();
        require(
            keccak256(abi.encode(_name)) != keccak256(abi.encode(""))
                && keccak256(abi.encode(_symbol)) != keccak256(abi.encode("")),
            "invalid argument - empty string"
        );
        if(_decimals > 18) revert InvalidDecimals();

        __AccessControl_init();

        _tokenName = _name;
        _tokenSymbol = _symbol;
        _tokenDecimals = _decimals;
        _tokenPaused = false;

        _totalSupply = _totalSupply;
        _grantRole(DEFAULT_ADMIN_ROLE, _assetOwner);

        _setIdentityRegistry(_identityRegistry);
        _setCompliance(_compliance);

        emit UpdatedTokenInformation(_tokenName, _tokenSymbol, _tokenDecimals, _TOKEN_VERSION, _tokenOnchainID);
    }

    /*//////////////////////////////////////////////////////////////
                         ERC20-LIKE PUBLIC API
    //////////////////////////////////////////////////////////////*/

    /// @dev See {IERC20-approve}.
    function approve(address _spender, uint256 _amount) external virtual override whenNotPaused returns (bool) {
        _approve(msg.sender, _spender, _amount);
        return true;
    }

    /// @dev See {ERC20-increaseAllowance}.
    function increaseAllowance(address _spender, uint256 _addedValue) external virtual whenNotPaused returns (bool) {
        _approve(msg.sender, _spender, _allowances[msg.sender][_spender] + _addedValue);
        return true;
    }

    /// @dev See {ERC20-decreaseAllowance}.
    function decreaseAllowance(address _spender, uint256 _subtractedValue)
        external
        virtual
        whenNotPaused
        returns (bool)
    {
        _approve(msg.sender, _spender, _allowances[msg.sender][_spender] - _subtractedValue);
        return true;
    }

    /// @dev See {IToken-batchTransfer}.
    function batchTransfer(address[] calldata _toList, uint256[] calldata _amounts) external override {
        if(_toList.length != _amounts.length) revert LengthMismatch();
        for (uint256 i = 0; i < _toList.length; i++) {
            transfer(_toList[i], _amounts[i]);
        }
    }

    /**
     *  @notice ERC-20 overridden function that includes logic to check for trade validity.
     *  Require that the msg.sender and to addresses are not frozen.
     *  Require that the value should not exceed available (unfrozen) balance.
     *  Require that the to address is a verified address and compliant.
     */
    function transfer(address _to, uint256 _amount) public virtual override whenNotPaused returns (bool) {
        address _from = msg.sender;

        require(!_frozen[_to] && !_frozen[_from], "wallet is frozen");
        if(_amount > balanceOf(_from) - _frozenTokens[_from]) revert InsufficientBalance();

        _transfer(_from, _to, _amount);
        _tokenCompliance.transferred(_from, _to, _amount);

        return true;
    }

    /**
     *  @notice ERC-20 overridden function that includes logic to check for trade validity.
     *  Require that the from and to addresses are not frozen.
     *  Require that the value should not exceed available (unfrozen) balance.
     *  Require allowance and compliance checks.
     */
    function transferFrom(address _from, address _to, uint256 _amount)
        public
        virtual
        override
        whenNotPaused
        returns (bool)
    {
        require(!_frozen[_to] && !_frozen[_from], "wallet is frozen");
        if(_amount > balanceOf(_from) - _frozenTokens[_from]) revert InsufficientBalance();

        uint256 currentAllowance = _allowances[_from][msg.sender];
        require(currentAllowance >= _amount, "Allowance exceeded");
        _approve(_from, msg.sender, currentAllowance - _amount);

        _transfer(_from, _to, _amount);
        _tokenCompliance.transferred(_from, _to, _amount);

        return true;
    }

    /*//////////////////////////////////////////////////////////////
                         BATCH & ADMIN OPERATIONS
    //////////////////////////////////////////////////////////////*/

    function batchForcedTransfer(address[] calldata _fromList, address[] calldata _toList, uint256[] calldata _amounts)
        external
        override
    {
        if(_fromList.length != _toList.length || _toList.length != _amounts.length) revert LengthMismatch();
        for (uint256 i = 0; i < _fromList.length; i++) {
            forcedTransfer(_fromList[i], _toList[i], _amounts[i]);
        }
    }

    function batchMint(address[] calldata _toList, uint256[] calldata _amounts) external override {
        if(_toList.length != _amounts.length) revert LengthMismatch();
        for (uint256 i = 0; i < _toList.length; i++) {
            mint(_toList[i], _amounts[i]);
        }
    }

    function batchBurn(address[] calldata _userAddresses, uint256[] calldata _amounts) external override {
        if(_userAddresses.length != _amounts.length) revert LengthMismatch(); 
        for (uint256 i = 0; i < _userAddresses.length; i++) {
            burn(_userAddresses[i], _amounts[i]);
        }
    }

    function batchSetAddressFrozen(address[] calldata _userAddresses, bool[] calldata _freeze) external override {
        if(_userAddresses.length != _freeze.length) revert LengthMismatch();
        for (uint256 i = 0; i < _userAddresses.length; i++) {
            setAddressFrozen(_userAddresses[i], _freeze[i]);
        }
    }

    function batchFreezePartialTokens(address[] calldata _userAddresses, uint256[] calldata _amounts)
        external
        override
    {
        if(_userAddresses.length != _amounts.length) revert LengthMismatch();
        for (uint256 i = 0; i < _userAddresses.length; i++) {
            freezePartialTokens(_userAddresses[i], _amounts[i]);
        }
    }

    function batchUnfreezePartialTokens(address[] calldata _userAddresses, uint256[] calldata _amounts)
        external
        override
    {
        if(_userAddresses.length != _amounts.length) revert LengthMismatch();
        for (uint256 i = 0; i < _userAddresses.length; i++) {
            unfreezePartialTokens(_userAddresses[i], _amounts[i]);
        }
    }

    /**
     *  @dev See {IToken-recoveryAddress}.
     */
    function recoveryAddress(address _lostWallet, address _newWallet, address _investorOnchainID)
        external
        override
        onlyRole(DEFAULT_ADMIN_ROLE)
        returns (bool)
    {
        if(balanceOf(_lostWallet) == 0) revert InsufficientBalance();

        IIdentity _onchainID = IIdentity(_investorOnchainID);
        bytes32 _key = keccak256(abi.encode(_newWallet));
        if(!_onchainID.keyHasPurpose(_key, 1)) revert InvalidKey();

        uint256 investorTokens = balanceOf(_lostWallet);
        uint256 frozenTokens = _frozenTokens[_lostWallet];

        _tokenIdentityRegistry.registerIdentity(
            _newWallet, _onchainID, _tokenIdentityRegistry.investorCountry(_lostWallet)
        );

        forcedTransfer(_lostWallet, _newWallet, investorTokens);

        if (frozenTokens > 0) {
            freezePartialTokens(_newWallet, frozenTokens);
        }
        if (_frozen[_lostWallet]) {
            setAddressFrozen(_newWallet, true);
        }

        _tokenIdentityRegistry.deleteIdentity(_lostWallet);
        emit RecoverySuccess(_lostWallet, _newWallet, _investorOnchainID);

        return true;
    }

    /*//////////////////////////////////////////////////////////////
                            VIEW FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    function totalSupply() external view override returns (uint256) {
        return _totalSupply;
    }

    function allowance(address _owner, address _spender) external view virtual override returns (uint256) {
        return _allowances[_owner][_spender];
    }

    function identityRegistry() external view returns (IIdentityRegistry) {
        return _tokenIdentityRegistry;
    }

    function paused() public view virtual override returns (bool) {
        return _tokenPaused;
    }

    function isFrozen(address _userAddress) public view override returns (bool) {
        return _frozen[_userAddress];
    }

    function getFrozenTokens(address _userAddress) public view override returns (uint256) {
        return _frozenTokens[_userAddress];
    }

    function decimals() external view override returns (uint8) {
        return _tokenDecimals;
    }

    function name() external view override returns (string memory) {
        return _tokenName;
    }

    function onchainID() external view override returns (address) {
        return _tokenOnchainID;
    }

    function symbol() external view override returns (string memory) {
        return _tokenSymbol;
    }

    function version() external pure override returns (string memory) {
        return _TOKEN_VERSION;
    }

    // function getIdentityRegistry() external view returns (IIdentityRegistry) {
    //     return _tokenIdentityRegistry;
    // }

    // function getCompliance() external view returns (IModularCompliance) {
    //     return _tokenCompliance;
    // }

    /// @notice Returns the Compliance contract linked to the token
    function compliance() external view override returns (IModularCompliance) {
        return _tokenCompliance;
    }

    /**
     *  @dev See {IERC20-balanceOf}.
     */
    function balanceOf(address _userAddress) public view virtual override returns (uint256) {
        return _balances[_userAddress];
    }

    /*//////////////////////////////////////////////////////////////
                      FORCED TRANSFER / MINT / BURN
    //////////////////////////////////////////////////////////////*/

    function forcedTransfer(address _from, address _to, uint256 _amount)
        public
        virtual
        onlyRole(DEFAULT_ADMIN_ROLE)
        returns (bool)
    {
        if(balanceOf(_from) < _amount) revert InsufficientBalance();

        uint256 freeBalance = balanceOf(_from) - _frozenTokens[_from];
        if (_amount > freeBalance) {
            uint256 tokensToUnfreeze = _amount - freeBalance;
            _frozenTokens[_from] = _frozenTokens[_from] - tokensToUnfreeze;
            emit TokensUnfrozen(_from, tokensToUnfreeze);
        }

        if(!_tokenIdentityRegistry.isVerified(_to)) revert InvalidRecipient();

        _transfer(_from, _to, _amount);
        _tokenCompliance.transferred(_from, _to, _amount);

        return true;
    }

    //Need To Write Test Cases
    function mint(address _to, uint256 _amount) public override onlyRole(DEFAULT_ADMIN_ROLE) {
        if(!_tokenIdentityRegistry.isVerified(_to)) revert InvalidIdentity();
        if(!_tokenCompliance.canTransfer(address(0), _to, _amount)) revert CompilanceNotFollowed();

        _mint(_to, _amount);
        _tokenCompliance.created(_to, _amount);
    }

    function burn(address _userAddress, uint256 _amount) public override onlyRole(DEFAULT_ADMIN_ROLE) {
        if(balanceOf(_userAddress) < _amount) revert InsufficientBalance();

        uint256 freeBalance = balanceOf(_userAddress) - _frozenTokens[_userAddress];
        if (_amount > freeBalance) {
            uint256 tokensToUnfreeze = _amount - freeBalance;
            _frozenTokens[_userAddress] = _frozenTokens[_userAddress] - tokensToUnfreeze;
            emit TokensUnfrozen(_userAddress, tokensToUnfreeze);
        }

        _burn(_userAddress, _amount);
        _tokenCompliance.destroyed(_userAddress, _amount);
    }

    function setAddressFrozen(address _userAddress, bool _freeze) public override onlyRole(DEFAULT_ADMIN_ROLE) {
        _frozen[_userAddress] = _freeze;
        emit AddressFrozen(_userAddress, _freeze, msg.sender);
    }

    function freezePartialTokens(address _userAddress, uint256 _amount) public override onlyRole(DEFAULT_ADMIN_ROLE) {
        uint256 balance = balanceOf(_userAddress);
        if(balance < _frozenTokens[_userAddress] + _amount) revert AmountExceedsBalance();

        _frozenTokens[_userAddress] = _frozenTokens[_userAddress] + _amount;
        emit TokensFrozen(_userAddress, _amount);
    }

    function unfreezePartialTokens(address _userAddress, uint256 _amount) public override onlyRole(DEFAULT_ADMIN_ROLE) {
        if(_frozenTokens[_userAddress] < _amount) revert AmountExceedsFrozenTokens();

        _frozenTokens[_userAddress] = _frozenTokens[_userAddress] - _amount;
        emit TokensUnfrozen(_userAddress, _amount);
    }

    function setIdentityRegistry(address _identityRegistry) public override onlyRole(DEFAULT_ADMIN_ROLE) {
        _setIdentityRegistry(_identityRegistry);
    }

    function _setIdentityRegistry(address _identityRegistry) internal {
        _tokenIdentityRegistry = IIdentityRegistry(_identityRegistry);
        emit IdentityRegistryAdded(_identityRegistry);
    }

    function setCompliance(address _compliance) public override onlyRole(DEFAULT_ADMIN_ROLE) {
        _setCompliance(_compliance);
    }

    function _setCompliance(address _compliance) internal {
        if (address(_tokenCompliance) != address(0)) {
            _tokenCompliance.unbindToken(address(this));
        }
        _tokenCompliance = IModularCompliance(_compliance);
        _tokenCompliance.bindToken(address(this));
        emit ComplianceAdded(_compliance);
    }

    /*//////////////////////////////////////////////////////////////
                       INTERNAL ERC20-LIKE PRIMITIVES
    //////////////////////////////////////////////////////////////*/

    /// @dev Core transfer primitive. All external transfers ultimately go here.
    function _transfer(address _from, address _to, uint256 _amount) internal virtual {
        if(_from == address(0)) revert ZeroAddress();
        if(_to == address(0)) revert ZeroAddress();

        uint256 fromBalance = _balances[_from];
        if(fromBalance < _amount) revert TransferAmountExceedsBalance();

        _beforeTokenTransfer(_from, _to, _amount);

        _balances[_from] = fromBalance - _amount;
        _balances[_to] += _amount;

        emit Transfer(_from, _to, _amount);
    }

    function _mint(address _userAddress, uint256 _amount) internal virtual {
        if(_userAddress == address(0)) revert ZeroAddress();

        _beforeTokenTransfer(address(0), _userAddress, _amount);

        _totalSupply += _amount;
        _balances[_userAddress] += _amount;

        emit Transfer(address(0), _userAddress, _amount);
    }

    function _burn(address _userAddress, uint256 _amount) internal virtual {
        if(_userAddress == address(0)) revert ZeroAddress();
        uint256 balance = _balances[_userAddress];
        if(balance < _amount) revert TransferAmountExceedsBalance();

        _beforeTokenTransfer(_userAddress, address(0), _amount);

        _balances[_userAddress] = balance - _amount;
        _totalSupply -= _amount;

        emit Transfer(_userAddress, address(0), _amount);
    }

    function _approve(address _owner, address _spender, uint256 _amount) internal virtual {
        if(_owner == address(0)) revert ZeroAddress();
        if(_spender == address(0)) revert ZeroAddress();

        _allowances[_owner][_spender] = _amount;
        emit Approval(_owner, _spender, _amount);
    }

    /// @dev Hook called before every transfer/mint/burn. Overridden by NexaAsset.
    function _beforeTokenTransfer(address _from, address _to, uint256 _amount) internal virtual {}
}
