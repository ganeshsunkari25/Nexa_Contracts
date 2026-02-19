//SPDX-License-Identifier:MIT
pragma solidity =0.8.17;

import {Test} from "forge-std/Test.sol";
import {console} from "forge-std/console.sol";
import {NexaAssetFactory} from "../../src/contracts/Nexa_AssetFactory.sol";
import {NexaRegistry} from "../../src/contracts/Nexa_Registry.sol";
import {NexaAsset} from "../../src/contracts/Nexa_Asset.sol";
import {NexaAssetManager} from "../../src/contracts/Nexa_AssetManager.sol";
import {NexaOrderManager} from "../../src/contracts/Nexa_OrderManager.sol";
import {NexaSPV} from "../../src/contracts/Nexa_SPV.sol";
import {NexaSPVFactory} from "../../src/contracts/Nexa_SPVFactory.sol";
import "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";
import {Nexa_Authority} from "../../src/contracts/Nexa_Authority.sol";
import {MockModule} from "../../Mocks/MockModular.sol";
import {IClaimIssuer} from "@onchain-id/solidity/contracts/interface/IClaimIssuer.sol";
import {IIdentity} from "@onchain-id/solidity/contracts/interface/IIdentity.sol";

contract DeployContracts is Test {
    NexaAssetFactory public nexaAssetFactory;
    NexaRegistry public registry;
    NexaAsset public nexaAsset;
    NexaAssetManager public nexaAssetManager;
    NexaOrderManager public nexaOrderManager;
    NexaSPV public nexaSPV;
    NexaSPVFactory public nexaSPVFactory;
    Nexa_Authority public nexaAuthority;

    MockModule public mockModule;

    address admin;
    uint256 adminPrivateKey;
    address public assetOwner = makeAddr("ASSET_OWNER");
    address public user = makeAddr("USER");
    address public ledger = makeAddr("LEDGER");
    address public investor = makeAddr("INVESTOR");
    address public unauthorized = makeAddr("UNAUTHORIZED");

    uint256 public lockUpDuration = 11 days;

    string public constant SPV_ID = "SPV_001";
    bytes32 public SPV_ID_HASH = keccak256(bytes(SPV_ID));
    string public constant SPV_NAME = "Test SPV";
    bytes32 public constant SPV_META_CID = keccak256("SPV_META_CID");

    string public constant ASSET_ID = "asset_001";
    string public constant ASSET_NAME = "Test Real Estate";
    string public constant ASSET_SYMBOL = "TRE";
    string public constant COUNTRY = "IN";
    uint8 public constant DECIMALS = 18;
    uint256 public constant MAX_SUPPLY = 1000000 * 10 ** 18;
    bytes32 public constant ASSET_META_CID = keccak256("QmTest");
    uint256 public constant CLAIMTOPICFORKYC = 1;

    event AssetSuiteDeployed(
        bytes32 indexed spvIdHash,
        bytes32 indexed assetId,
        address indexed asset,
        address assetManager,
        address orderManager
    );

    function setUp() public {
        (address _admin, uint256 _adminPrivateKey) = makeAddrAndKey("ADMIN");
        admin = _admin;
        adminPrivateKey = _adminPrivateKey;
        vm.startPrank(admin);

        nexaAuthority = new Nexa_Authority();
        nexaAuthority.initialize(admin);
        assertEq(nexaAuthority.owner(), admin);

        //Deploy Implementation Contracts
        nexaAsset = new NexaAsset(); //implementation contract
        nexaAssetManager = new NexaAssetManager(); //implementation contract
        nexaOrderManager = new NexaOrderManager(); //implementation contract
        nexaSPV = new NexaSPV(); //implementation contract

        //Deploy Registry
        registry = new NexaRegistry();

        //Deploy Factories
        nexaSPVFactory = new NexaSPVFactory();
        nexaAssetFactory = new NexaAssetFactory();

        //Initialize Factories
        nexaSPVFactory.initialize(address(registry), address(nexaSPV), admin);
        nexaAssetFactory.initialize(
            address(registry),
            address(nexaAsset),
            address(nexaAssetManager),
            address(nexaOrderManager),
            admin,
            address(nexaAuthority)
        );

        //Initialize Registry
        registry.initialize(address(nexaSPVFactory), address(nexaAssetFactory));

        nexaAuthority.addAgent(address(nexaAssetFactory));
        //Add relayer
        nexaAssetFactory.addRelayer(address(admin));

        //Get ClaimIssuer and management key
        IClaimIssuer claimIssuer = IClaimIssuer(nexaAuthority.getClaimIssuerInAuthority());
        nexaAuthority.addKeyToClaimIssuer(
            keccak256(abi.encode(admin)),
            3, // CLAIM key
            1
        );

        bytes32[] memory managementKey = new bytes32[](2);
        managementKey[0] = keccak256(abi.encode(address(claimIssuer)));
        managementKey[1] = keccak256(abi.encode(address(nexaAuthority)));

        //creating userOnchaind
        address userOnchainId =
            nexaAuthority.createUserIdentityWithIssuerAsManagerInIdFactory(user, "salt1", managementKey);

        //add TrustedIssuer in nexaAuthority
        //claimTopics
        uint256[] memory claimTopics = new uint256[](1);
        claimTopics[0] = CLAIMTOPICFORKYC;

        nexaAuthority.addTrustedIssuerToTrustedIssuersRegistry(claimIssuer, claimTopics);

        //addClaimTopic
        nexaAuthority.addClaimTopicToClaimTopicsRegistry(CLAIMTOPICFORKYC);

        nexaAuthority.registerIdentityToIdentityRegistry(user, 404);

        //creating claim data
        bytes memory data = abi.encode("kyc-pass");

        //for userA
        bytes32 dataHashForUserAOnchainId = keccak256(abi.encode(userOnchainId, CLAIMTOPICFORKYC, data));
        bytes32 ethHashForUserA =
            keccak256(abi.encodePacked("\x19Ethereum Signed Message:\n32", dataHashForUserAOnchainId));

        (uint8 v1, bytes32 r1, bytes32 s1) = vm.sign(adminPrivateKey, ethHashForUserA);
        bytes memory signatureForUser = abi.encodePacked(r1, s1, v1);

        nexaAuthority.issueClaimToIdentity(
            user, CLAIMTOPICFORKYC, 1, signatureForUser, data, "https://example.com/kyc"
        );

        vm.stopPrank();
    }

    function testDeployedAssetManagerCannotBeInitializedAgain() public {
        vm.startPrank(admin);

        address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);

        NexaAssetFactory.DeployAssetParams memory params = NexaAssetFactory.DeployAssetParams({
            spvId: SPV_ID,
            assetId: ASSET_ID,
            name: ASSET_NAME,
            symbol: ASSET_SYMBOL,
            decimals: DECIMALS,
            totalSupply: MAX_SUPPLY,
            metaCID: ASSET_META_CID,
            spv: address(spv),
            assetOwner: assetOwner,
            lockUpDuration: lockUpDuration
        });

        (address asset,,) = nexaAssetFactory.deployAsset(params);
        address deployedAssetManager = nexaAssetFactory.assetManagerOf(address(asset));

        vm.expectRevert();
        NexaAssetManager(deployedAssetManager)
            .initialize(
                address(admin),
                address(spv),
                SPV_ID,
                ASSET_ID,
                assetOwner,
                address(nexaAsset),
                address(nexaAssetFactory)
            );
        vm.stopPrank();
    }

    function testPauseAndUnpause() public {
        vm.startPrank(admin);

        address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);

        NexaAssetFactory.DeployAssetParams memory params = NexaAssetFactory.DeployAssetParams({
            spvId: SPV_ID,
            assetId: ASSET_ID,
            name: ASSET_NAME,
            symbol: ASSET_SYMBOL,
            decimals: DECIMALS,
            totalSupply: MAX_SUPPLY,
            metaCID: ASSET_META_CID,
            spv: address(spv),
            assetOwner: assetOwner,
            lockUpDuration: lockUpDuration
        });

        (address asset,,) = nexaAssetFactory.deployAsset(params);
        address deployedAssetManager = nexaAssetFactory.assetManagerOf(address(asset));

        NexaAssetManager(deployedAssetManager).pause();
        NexaAssetManager(deployedAssetManager).unpause();

        vm.stopPrank();
    }

    function testOnlyAuthorizedCanPause() public {
        vm.startPrank(admin);

        address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);

        NexaAssetFactory.DeployAssetParams memory params = NexaAssetFactory.DeployAssetParams({
            spvId: SPV_ID,
            assetId: ASSET_ID,
            name: ASSET_NAME,
            symbol: ASSET_SYMBOL,
            decimals: DECIMALS,
            totalSupply: MAX_SUPPLY,
            metaCID: ASSET_META_CID,
            spv: address(spv),
            assetOwner: assetOwner,
            lockUpDuration: lockUpDuration
        });

        (address asset,,) = nexaAssetFactory.deployAsset(params);
        address deployedAssetManager = nexaAssetFactory.assetManagerOf(address(asset));

        vm.stopPrank();

        vm.startPrank(unauthorized);
        vm.expectRevert();
        NexaAssetManager(deployedAssetManager).pause();
        vm.stopPrank();
    }

    function testAllViewFunctions() public {
        vm.startPrank(admin);

        address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);

        NexaAssetFactory.DeployAssetParams memory params = NexaAssetFactory.DeployAssetParams({
            spvId: SPV_ID,
            assetId: ASSET_ID,
            name: ASSET_NAME,
            symbol: ASSET_SYMBOL,
            decimals: DECIMALS,
            totalSupply: MAX_SUPPLY,
            metaCID: ASSET_META_CID,
            spv: address(spv),
            assetOwner: assetOwner,
            lockUpDuration: lockUpDuration
        });

        (address asset,,) = nexaAssetFactory.deployAsset(params);
        address deployedAssetManager = nexaAssetFactory.assetManagerOf(address(asset));

        // Test view functions
        assertEq(NexaAssetManager(deployedAssetManager).spvContract(), address(spv));
        assertEq(NexaAssetManager(deployedAssetManager).spvId(), SPV_ID);
        assertEq(NexaAssetManager(deployedAssetManager).assetId(), ASSET_ID);
        assertEq(NexaAssetManager(deployedAssetManager).assetOwner(), assetOwner);
        assertEq(NexaAssetManager(deployedAssetManager).assetToken(), asset);

        vm.stopPrank();
    }

    function testTransferTokens() public {
        vm.startPrank(admin);

        address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);

        NexaAssetFactory.DeployAssetParams memory params = NexaAssetFactory.DeployAssetParams({
            spvId: SPV_ID,
            assetId: ASSET_ID,
            name: ASSET_NAME,
            symbol: ASSET_SYMBOL,
            decimals: DECIMALS,
            totalSupply: MAX_SUPPLY,
            metaCID: ASSET_META_CID,
            spv: address(spv),
            assetOwner: admin,
            lockUpDuration: lockUpDuration
        });

        (address asset,,) = nexaAssetFactory.deployAsset(params);
        address deployedAssetManager = nexaAssetFactory.assetManagerOf(address(asset));

        uint256 balanceOfAssetManagerAfterDeployment = NexaAsset(asset).balanceOf(deployedAssetManager);
        assertEq(balanceOfAssetManagerAfterDeployment, MAX_SUPPLY);

        // Test transfer tokens
        NexaAssetManager(deployedAssetManager).transferTokens(user, 100e18);

        assertEq(NexaAsset(asset).balanceOf(user), 100e18);
        assertEq(NexaAsset(asset).balanceOf(deployedAssetManager), MAX_SUPPLY - 100e18);

        vm.stopPrank();
    }
    //added this
    function testTransferTokensRevertsAmountLessThanZero() public {
        vm.startPrank(admin);

        address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);

        NexaAssetFactory.DeployAssetParams memory params = NexaAssetFactory.DeployAssetParams({
            spvId: SPV_ID,
            assetId: ASSET_ID,
            name: ASSET_NAME,
            symbol: ASSET_SYMBOL,
            decimals: DECIMALS,
            totalSupply: MAX_SUPPLY,
            metaCID: ASSET_META_CID,
            spv: address(spv),
            assetOwner: admin,
            lockUpDuration: lockUpDuration
        });

        (address asset,,) = nexaAssetFactory.deployAsset(params);
        address deployedAssetManager = nexaAssetFactory.assetManagerOf(address(asset));

        vm.expectRevert();
        NexaAssetManager(deployedAssetManager).transferTokens(user, 0);

        vm.stopPrank();
    }
        //added this
    function testUpgradeAssetManagerWithZeroAddressReverts() public {
        vm.startPrank(admin);

        address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);

        NexaAssetFactory.DeployAssetParams memory params = NexaAssetFactory.DeployAssetParams({
            spvId: SPV_ID,
            assetId: ASSET_ID,
            name: ASSET_NAME,
            symbol: ASSET_SYMBOL,
            decimals: DECIMALS,
            totalSupply: MAX_SUPPLY,
            metaCID: ASSET_META_CID,
            spv: address(spv),
            assetOwner: admin,
            lockUpDuration: lockUpDuration
        });

        (address asset,,) = nexaAssetFactory.deployAsset(params);
        address deployedAssetManager = nexaAssetFactory.assetManagerOf(address(asset));

        // Attempt to upgrade to zero address
        vm.expectRevert();
        NexaAssetManager(deployedAssetManager).upgradeTo(address(0));

        vm.stopPrank();
    }
    //added this
    function testTransferTokensRevertsZeroAddress() public {
        vm.startPrank(admin);

        address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);

        NexaAssetFactory.DeployAssetParams memory params = NexaAssetFactory.DeployAssetParams({
            spvId: SPV_ID,
            assetId: ASSET_ID,
            name: ASSET_NAME,
            symbol: ASSET_SYMBOL,
            decimals: DECIMALS,
            totalSupply: MAX_SUPPLY,
            metaCID: ASSET_META_CID,
            spv: address(spv),
            assetOwner: admin,
            lockUpDuration: lockUpDuration
        });

        (address asset,,) = nexaAssetFactory.deployAsset(params);
        address deployedAssetManager = nexaAssetFactory.assetManagerOf(address(asset));

        // Branch: validateAddress(to_, "to") → zero address revert
        vm.expectRevert();
        NexaAssetManager(deployedAssetManager).transferTokens(address(0), 100e18);

        vm.stopPrank();
    }
    function testTransferTokensByOrderManagerSucceeds() public {
        vm.startPrank(admin);

        address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);

        NexaAssetFactory.DeployAssetParams memory params = NexaAssetFactory.DeployAssetParams({
            spvId: SPV_ID,
            assetId: ASSET_ID,
            name: ASSET_NAME,
            symbol: ASSET_SYMBOL,
            decimals: DECIMALS,
            totalSupply: MAX_SUPPLY,
            metaCID: ASSET_META_CID,
            spv: address(spv),
            assetOwner: assetOwner,  // assetOwner is NOT admin/caller
            lockUpDuration: lockUpDuration
        });

        (address asset, address deployedAssetManager, address orderManager) = nexaAssetFactory.deployAsset(params);

        vm.stopPrank();

        // Branch: msg.sender == orderManager → passes the modifier
        vm.startPrank(orderManager);
        NexaAssetManager(deployedAssetManager).transferTokens(user, 100e18);
        vm.stopPrank();

        assertEq(NexaAsset(asset).balanceOf(user), 100e18);
    }
    
    function testTransferTokensRevertsWhenCalledByUnauthorized() public {
        vm.startPrank(admin);

        address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);

        NexaAssetFactory.DeployAssetParams memory params = NexaAssetFactory.DeployAssetParams({
            spvId: SPV_ID,
            assetId: ASSET_ID,
            name: ASSET_NAME,
            symbol: ASSET_SYMBOL,
            decimals: DECIMALS,
            totalSupply: MAX_SUPPLY,
            metaCID: ASSET_META_CID,
            spv: address(spv),
            assetOwner: assetOwner,   // <-- assetOwner is NOT admin here
            lockUpDuration: lockUpDuration
        });

        (address asset,,) = nexaAssetFactory.deployAsset(params);
        address deployedAssetManager = nexaAssetFactory.assetManagerOf(address(asset));

        vm.stopPrank();

        // Branch: msg.sender != assetOwner && msg.sender != orderManager → revert
        vm.startPrank(unauthorized);
        vm.expectRevert();
        NexaAssetManager(deployedAssetManager).transferTokens(user, 100e18);
        vm.stopPrank();
    }

    function testDeployedAssetManagerUpgrade() public {
        vm.startPrank(admin);

        address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);

        NexaAssetFactory.DeployAssetParams memory params = NexaAssetFactory.DeployAssetParams({
            spvId: SPV_ID,
            assetId: ASSET_ID,
            name: ASSET_NAME,
            symbol: ASSET_SYMBOL,
            decimals: DECIMALS,
            totalSupply: MAX_SUPPLY,
            metaCID: ASSET_META_CID,
            spv: address(spv),
            assetOwner: admin,
            lockUpDuration: lockUpDuration
        });

        (address asset,,) = nexaAssetFactory.deployAsset(params);
        address deployedAssetManager = nexaAssetFactory.assetManagerOf(address(asset));

        // Test view functions
        assertEq(NexaAssetManager(deployedAssetManager).spvContract(), address(spv));
        assertEq(NexaAssetManager(deployedAssetManager).spvId(), SPV_ID);
        assertEq(NexaAssetManager(deployedAssetManager).assetId(), ASSET_ID);
        assertEq(NexaAssetManager(deployedAssetManager).assetOwner(), admin);
        assertEq(NexaAssetManager(deployedAssetManager).assetToken(), asset);

        vm.stopPrank();

        // Upgrade the AssetManager implementation
        address newImpl = address(new NexaAssetManager());
        vm.startPrank(unauthorized);
        vm.expectRevert();
        NexaAssetManager(deployedAssetManager).upgradeTo(newImpl);
        vm.stopPrank();

        vm.prank(admin);
        NexaAssetManager(deployedAssetManager).upgradeTo(newImpl);

        
    }

    function testUpdatedAssetManagerViewFunctions() public {
        vm.startPrank(admin);

        address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);

        NexaAssetFactory.DeployAssetParams memory params = NexaAssetFactory.DeployAssetParams({
            spvId: SPV_ID,
            assetId: ASSET_ID,
            name: ASSET_NAME,
            symbol: ASSET_SYMBOL,
            decimals: DECIMALS,
            totalSupply: MAX_SUPPLY,
            metaCID: ASSET_META_CID,
            spv: address(spv),
            assetOwner: admin,
            lockUpDuration: lockUpDuration
        });

        (address asset,,) = nexaAssetFactory.deployAsset(params);
        address deployedAssetManager = nexaAssetFactory.assetManagerOf(address(asset));

        // Test view functions
        assertEq(NexaAssetManager(deployedAssetManager).spvContract(), address(spv));
        assertEq(NexaAssetManager(deployedAssetManager).spvId(), SPV_ID);
        assertEq(NexaAssetManager(deployedAssetManager).assetId(), ASSET_ID);
        assertEq(NexaAssetManager(deployedAssetManager).assetOwner(), admin);
        assertEq(NexaAssetManager(deployedAssetManager).assetToken(), asset);

        // Upgrade the AssetManager implementation
        address newImpl = address(new NexaAssetManager());
        NexaAssetManager(deployedAssetManager).upgradeTo(newImpl);

        NexaAssetManager(newImpl)
            .initialize(admin, address(spv), SPV_ID, ASSET_ID, admin, asset, address(nexaAssetFactory));

        assertEq(NexaAssetManager(newImpl).spvContract(), address(spv));
        assertEq(NexaAssetManager(newImpl).spvId(), SPV_ID);
        assertEq(NexaAssetManager(newImpl).assetId(), ASSET_ID);
        assertEq(NexaAssetManager(newImpl).assetOwner(), admin);
        assertEq(NexaAssetManager(newImpl).assetToken(), asset);

        vm.stopPrank();
    }


    function testOnlyAuthorizedCanUnpause() public {
        vm.startPrank(admin);

        address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);

        NexaAssetFactory.DeployAssetParams memory params = NexaAssetFactory.DeployAssetParams({
            spvId: SPV_ID,
            assetId: ASSET_ID,
            name: ASSET_NAME,
            symbol: ASSET_SYMBOL,
            decimals: DECIMALS,
            totalSupply: MAX_SUPPLY,
            metaCID: ASSET_META_CID,
            spv: address(spv),
            assetOwner: admin,
            lockUpDuration: lockUpDuration
        });

        (address asset,,) = nexaAssetFactory.deployAsset(params);
        address deployedAssetManager = nexaAssetFactory.assetManagerOf(address(asset));

        // Pause first so unpause is callable
        NexaAssetManager(deployedAssetManager).pause();
        vm.stopPrank();

        // Branch: onlyRole(DEFAULT_ADMIN_ROLE) → unauthorized revert on unpause
        vm.startPrank(unauthorized);
        vm.expectRevert();
        NexaAssetManager(deployedAssetManager).unpause();
        vm.stopPrank();
    }



}
