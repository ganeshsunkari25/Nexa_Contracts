// SPDX-License-Identifier: MIT
pragma solidity 0.8.17;

import "@erc3643/compliance/modular/modules/IModule.sol";

contract MockModule is IModule {
    /*//////////////////////////////////////////////////////////////
                                STORAGE
    //////////////////////////////////////////////////////////////*/

    // compliance binding state
    mapping(address => bool) private _isBound;

    // configurable behaviour
    bool public mockCanBind = true;
    bool public mockCheckResult = true;

    // revert toggles
    bool public revertOnBind;
    bool public revertOnUnbind;
    bool public revertOnTransferAction;
    bool public revertOnMintAction;
    bool public revertOnBurnAction;

    // call tracking
    uint256 public bindCalled;
    uint256 public unbindCalled;
    uint256 public transferActionCalled;
    uint256 public mintActionCalled;
    uint256 public burnActionCalled;
    uint256 public checkCalled;

    // last call data
    address public lastFrom;
    address public lastTo;
    uint256 public lastValue;
    address public lastCompliance;

    /*//////////////////////////////////////////////////////////////
                                ADMIN SETTERS
    //////////////////////////////////////////////////////////////*/

    function setCanBind(bool value) external {
        mockCanBind = value;
    }

    function setCheckResult(bool value) external {
        mockCheckResult = value;
    }

    function setReverts(
        bool _bind,
        bool _unbind,
        bool _transfer,
        bool _mint,
        bool _burn
    ) external {
        revertOnBind = _bind;
        revertOnUnbind = _unbind;
        revertOnTransferAction = _transfer;
        revertOnMintAction = _mint;
        revertOnBurnAction = _burn;
    }

    /*//////////////////////////////////////////////////////////////
                        IModule IMPLEMENTATION
    //////////////////////////////////////////////////////////////*/

    function bindCompliance(address _compliance) external override {
        if (revertOnBind) revert("MockModule: bind revert");

        bindCalled++;
        _isBound[_compliance] = true;

        emit ComplianceBound(_compliance);
    }

    function unbindCompliance(address _compliance) external override {
        if (revertOnUnbind) revert("MockModule: unbind revert");

        unbindCalled++;
        _isBound[_compliance] = false;

        emit ComplianceUnbound(_compliance);
    }

    function moduleTransferAction(
        address _from,
        address _to,
        uint256 _value
    ) external override {
        if (revertOnTransferAction) revert("MockModule: transfer action revert");

        transferActionCalled++;
        lastFrom = _from;
        lastTo = _to;
        lastValue = _value;
    }

    function moduleMintAction(
        address _to,
        uint256 _value
    ) external override {
        if (revertOnMintAction) revert("MockModule: mint action revert");

        mintActionCalled++;
        lastTo = _to;
        lastValue = _value;
    }

    function moduleBurnAction(
        address _from,
        uint256 _value
    ) external override {
        if (revertOnBurnAction) revert("MockModule: burn action revert");

        burnActionCalled++;
        lastFrom = _from;
        lastValue = _value;
    }

    function moduleCheck(
        address _from,
        address _to,
        uint256 _value,
        address _compliance
    ) external view override returns (bool) {
        _from; _to; _value; _compliance;
        return mockCheckResult;
    }

    function isComplianceBound(
        address _compliance
    ) external view override returns (bool) {
        return _isBound[_compliance];
    }

    function canComplianceBind(
        address /* _compliance */
    ) external view override returns (bool) {
        return mockCanBind;
    }

    function isPlugAndPlay() external pure override returns (bool) {
        return true;
    }

    function name() external pure override returns (string memory _name) {
        return "Mock Module";
    }
}
