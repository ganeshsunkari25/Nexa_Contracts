// SPDX-License-Identifier:MIT
pragma solidity =0.8.17;

import {Test} from "forge-std/Test.sol";
import {console} from "forge-std/console.sol";
import {NexaAssetFactory} from "../src/contracts/Nexa_AssetFactory.sol";
import {NexaRegistry} from "../src/contracts/Nexa_Registry.sol";
import {NexaAsset} from "../src/contracts/Nexa_Asset.sol";
import {NexaAssetManager} from "../src/contracts/Nexa_AssetManager.sol";
import {NexaOrderManager} from "../src/contracts/Nexa_OrderManager.sol";
import {NexaSPV} from "../src/contracts/Nexa_SPV.sol";
import {NexaSPVFactory} from "../src/contracts/Nexa_SPVFactory.sol";
import "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";
import {INexaOrderManager} from "../src/interfaces/INexa_OrderManager.sol";
import {INexaAsset} from "../src/interfaces/INexa_Asset.sol";
import {Nexa_Authority} from "../src/contracts/Nexa_Authority.sol";
import {MockModule} from "../Mocks/MockModular.sol";
import "@erc3643/registry/implementation/IdentityRegistry.sol";
import "@erc3643/compliance/modular/ModularCompliance.sol";

contract DeployContracts is Test {
    NexaAssetFactory public nexaAssetFactory;
    NexaRegistry public registry;
    NexaAsset public nexaAsset;
    NexaAssetManager public nexaAssetManager;
    NexaOrderManager public nexaOrderManager;
    NexaSPV public nexaSPV;
    NexaSPVFactory public nexaSPVFactory;
    Nexa_Authority public nexaAuthority;

    // address public admin = makeAddr("ADMIN");
    address admin;
    uint256 adminPrivateKey;
    address public assetOwner = makeAddr("ASSET_OWNER");
    address public userA = makeAddr("USER_A");
    address public userB = makeAddr("USER_B");
    address public userC = makeAddr("USER_C");
    address public userD = makeAddr("USER_D");
    address[] public user99;

    address public investor = makeAddr("INVESTOR");
    address public relayer = makeAddr("RELAYER");

    //user onchainIds
    address userAOnchainId;
    address userBOnchainId;
    address userCOnchainId;
    address userDOnchainId;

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
    uint256 public constant TOTAL_SUPPLY = 1000000 * 10 ** 18;
    bytes32 public constant ASSET_META_CID = keccak256("QmTest");
    string public constant TOKEN_VERSION = "4.1.3";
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
        nexaAssetFactory.addRelayer(address(relayer));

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

        //creating user, userB, userC, userD onchainId in nexaauthority
        userAOnchainId =
            nexaAuthority.createUserIdentityWithIssuerAsManagerInIdFactory(userA, "salt1", managementKey);
        userBOnchainId =
            nexaAuthority.createUserIdentityWithIssuerAsManagerInIdFactory(userB, "salt2", managementKey);
        userCOnchainId =
            nexaAuthority.createUserIdentityWithIssuerAsManagerInIdFactory(userC, "salt3", managementKey);
        userDOnchainId =
            nexaAuthority.createUserIdentityWithIssuerAsManagerInIdFactory(userD, "salt4", managementKey);

        //add TrustedIssuer in nexaAuthority
        //claimTopics
        uint256[] memory claimTopics = new uint256[](1);
        claimTopics[0] = CLAIMTOPICFORKYC;

        nexaAuthority.addTrustedIssuerToTrustedIssuersRegistry(claimIssuer, claimTopics);

        //addClaimTopic
        nexaAuthority.addClaimTopicToClaimTopicsRegistry(CLAIMTOPICFORKYC);

        //register identities
        address[] memory users = new address[](4);
        users[0] = userA;
        users[1] = userB;
        users[2] = userC;
        users[3] = userD;

        IIdentity[] memory identities = new IIdentity[](4);
        identities[0] = IIdentity(userAOnchainId);
        identities[1] = IIdentity(userBOnchainId);
        identities[2] = IIdentity(userCOnchainId);
        identities[3] = IIdentity(userDOnchainId);

        uint16[] memory countries = new uint16[](4);
        countries[0] = 404;
        countries[1] = 404;
        countries[2] = 404;
        countries[3] = 404;

        nexaAuthority.batchRegisterIdentityToIdentityRegistry(users, identities, countries);

        //creating claim data
        bytes memory data = abi.encode("kyc-pass");

        //for userA
        bytes32 dataHashForUserAOnchainId = keccak256(abi.encode(userAOnchainId, CLAIMTOPICFORKYC, data));
        bytes32 ethHashForUserA =
            keccak256(abi.encodePacked("\x19Ethereum Signed Message:\n32", dataHashForUserAOnchainId));

        (uint8 v1, bytes32 r1, bytes32 s1) = vm.sign(adminPrivateKey, ethHashForUserA);
        bytes memory signatureForUserA = abi.encodePacked(r1, s1, v1);

        nexaAuthority.issueClaimToIdentity(
            userA, CLAIMTOPICFORKYC, 1, signatureForUserA, data, "https://example.com/kyc"
        );

        //for userB
        bytes32 dataHashForUserBOnchainId = keccak256(abi.encode(userBOnchainId, CLAIMTOPICFORKYC, data));
        bytes32 ethHashForUserB =
            keccak256(abi.encodePacked("\x19Ethereum Signed Message:\n32", dataHashForUserBOnchainId));

        (uint8 v2, bytes32 r2, bytes32 s2) = vm.sign(adminPrivateKey, ethHashForUserB);
        bytes memory signatureForUserB = abi.encodePacked(r2, s2, v2);

        nexaAuthority.issueClaimToIdentity(
            userB, CLAIMTOPICFORKYC, 1, signatureForUserB, data, "https://example.com/kyc"
        );

        //for userC
        bytes32 dataHashForUserCOnchainId = keccak256(abi.encode(userCOnchainId, CLAIMTOPICFORKYC, data));
        bytes32 ethHashForUserC =
            keccak256(abi.encodePacked("\x19Ethereum Signed Message:\n32", dataHashForUserCOnchainId));

        (uint8 v3, bytes32 r3, bytes32 s3) = vm.sign(adminPrivateKey, ethHashForUserC);
        bytes memory signatureForUserC = abi.encodePacked(r3, s3, v3);

        nexaAuthority.issueClaimToIdentity(
            userC, CLAIMTOPICFORKYC, 1, signatureForUserC, data, "https://example.com/kyc"
        );

        //for userD
        bytes32 dataHashForUserDOnchainId = keccak256(abi.encode(userDOnchainId, CLAIMTOPICFORKYC, data));
        bytes32 ethHashForUserD =
            keccak256(abi.encodePacked("\x19Ethereum Signed Message:\n32", dataHashForUserDOnchainId));

        (uint8 v4, bytes32 r4, bytes32 s4) = vm.sign(adminPrivateKey, ethHashForUserD);
        bytes memory signatureForUserD = abi.encodePacked(r4, s4, v4);

        nexaAuthority.issueClaimToIdentity(
            userD, CLAIMTOPICFORKYC, 1, signatureForUserD, data, "https://example.com/kyc"
        );

        vm.stopPrank();
    }

    function _deploySPVAndAsset() internal returns (address, address, address) {
        vm.startPrank(admin);
        address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);

        NexaAssetFactory.DeployAssetParams memory params = NexaAssetFactory.DeployAssetParams({
            spvId: SPV_ID,
            assetId: ASSET_ID,
            name: ASSET_NAME,
            symbol: ASSET_SYMBOL,
            decimals: DECIMALS,
            totalSupply: TOTAL_SUPPLY,
            metaCID: ASSET_META_CID,
            spv: address(spv),
            assetOwner: assetOwner,
            lockUpDuration: lockUpDuration
        });

        (address assetAddr, address assetManagerAddr, address assetOrderManagerAddr) =
            nexaAssetFactory.deployAsset(params);

        vm.stopPrank();

        console.log("asset ", assetAddr);
        console.log("assetManager ", assetManagerAddr);
        console.log("assetOrderManager ", assetOrderManagerAddr);

        return (assetAddr, assetManagerAddr, assetOrderManagerAddr);
    }

    function testInitializedAssetCannotBeInitializedAgain() public {
        vm.startPrank(admin);
        address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);

        NexaAssetFactory.DeployAssetParams memory params = NexaAssetFactory.DeployAssetParams({
            spvId: SPV_ID,
            assetId: ASSET_ID,
            name: ASSET_NAME,
            symbol: ASSET_SYMBOL,
            decimals: DECIMALS,
            totalSupply: TOTAL_SUPPLY,
            metaCID: ASSET_META_CID,
            spv: address(spv),
            assetOwner: assetOwner,
            lockUpDuration: lockUpDuration
        });

        (address assetAddr,,) = nexaAssetFactory.deployAsset(params);

        address identityRegistry = address(NexaAsset(assetAddr).identityRegistry());
        address compliance = address(NexaAsset(assetAddr).compliance());

        vm.expectRevert();
        NexaAsset(assetAddr)
            .initialize(
                ASSET_NAME,
                ASSET_SYMBOL,
                DECIMALS,
                TOTAL_SUPPLY,
                identityRegistry,
                compliance,
                assetOwner,
                ASSET_META_CID,
                address(nexaAssetFactory),
                lockUpDuration
            );

        vm.stopPrank();
    }

    //Added By Me
    function testCannotInitializeProxyWithZeroAssetOwner() public {
        vm.startPrank(admin);
        
        // Deploy a fresh implementation
        NexaAsset freshImpl = new NexaAsset();
        
        // Prepare initialization data with ZERO asset owner
        bytes memory initData = abi.encodeCall(
            NexaAsset.initialize,
            (
                ASSET_NAME,
                ASSET_SYMBOL,
                DECIMALS,
                TOTAL_SUPPLY,
                nexaAuthority.getIdentityRegistry(),
                address(new ModularCompliance()),
                address(0), //  Zero asset owner
                ASSET_META_CID,
                address(nexaAssetFactory),
                lockUpDuration
            )
        );
        
        // Deploy proxy - should revert during initialization
        vm.expectRevert();
        new ERC1967Proxy(address(freshImpl), initData);
        
        vm.stopPrank();
    }

    function testCannotInitializeProxyWithZeroIdentityRegistry() public {
        vm.startPrank(admin);
        
        // Deploy a fresh implementation
        NexaAsset freshImpl = new NexaAsset();
        
        // Prepare initialization data with ZERO identity registry
        bytes memory initData = abi.encodeCall(
            NexaAsset.initialize,
            (
                ASSET_NAME,
                ASSET_SYMBOL,
                DECIMALS,
                TOTAL_SUPPLY,
                address(0), //  Zero identity registry
                address(new ModularCompliance()),
                assetOwner,
                ASSET_META_CID,
                address(nexaAssetFactory),
                lockUpDuration
            )
        );
        
        // Deploy proxy - should revert during initialization
        vm.expectRevert();
        new ERC1967Proxy(address(freshImpl), initData);
        
        vm.stopPrank();
    }

    function testCannotInitializeProxyWithZeroCompliance() public {
        vm.startPrank(admin);
        
        // Deploy a fresh implementation
        NexaAsset freshImpl = new NexaAsset();
        
        // Prepare initialization data with ZERO compliance
        bytes memory initData = abi.encodeCall(
            NexaAsset.initialize,
            (
                ASSET_NAME,
                ASSET_SYMBOL,
                DECIMALS,
                TOTAL_SUPPLY,
                nexaAuthority.getIdentityRegistry(),
                address(0), //  Zero compliance
                assetOwner,
                ASSET_META_CID,
                address(nexaAssetFactory),
                lockUpDuration
            )
        );
        
        // Deploy proxy - should revert during initialization
        vm.expectRevert();
        new ERC1967Proxy(address(freshImpl), initData);
        
        vm.stopPrank();
    }

    function testCannotInitializeProxyWithZeroTotalSupply() public {
        vm.startPrank(admin);
        
        // Deploy a fresh implementation
        NexaAsset freshImpl = new NexaAsset();
        
        // Prepare initialization data with ZERO total supply
        bytes memory initData = abi.encodeCall(
            NexaAsset.initialize,
            (
                ASSET_NAME,
                ASSET_SYMBOL,
                DECIMALS,
                0, //  Zero total supply
                nexaAuthority.getIdentityRegistry(),
                address(new ModularCompliance()),
                assetOwner,
                ASSET_META_CID,
                address(nexaAssetFactory),
                lockUpDuration
            )
        );
        
        // Deploy proxy - should revert during initialization
        vm.expectRevert();
        new ERC1967Proxy(address(freshImpl), initData);
        
        vm.stopPrank();
    }


    function testInitialMintOnlyAssetFactory() public {
        vm.startPrank(admin);
        address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);

        NexaAssetFactory.DeployAssetParams memory params = NexaAssetFactory.DeployAssetParams({
            spvId: SPV_ID,
            assetId: ASSET_ID,
            name: ASSET_NAME,
            symbol: ASSET_SYMBOL,
            decimals: DECIMALS,
            totalSupply: TOTAL_SUPPLY,
            metaCID: ASSET_META_CID,
            spv: address(spv),
            assetOwner: assetOwner,
            lockUpDuration: lockUpDuration
        });

        (address assetAddr, address assetManagerAddr,) = nexaAssetFactory.deployAsset(params);

        vm.stopPrank();

        vm.startPrank(address(nexaAssetFactory));
        NexaAsset(assetAddr).initialMint(assetManagerAddr, 100e18);
        assertEq(NexaAsset(assetAddr).balanceOf(assetManagerAddr), 100e18 + TOTAL_SUPPLY);

        vm.stopPrank();
    }
     
    function testRevertInitialMintIfCalledByNonAssetFactory() public {
        vm.startPrank(admin);
        address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);

        NexaAssetFactory.DeployAssetParams memory params = NexaAssetFactory.DeployAssetParams({
            spvId: SPV_ID,
            assetId: ASSET_ID,
            name: ASSET_NAME,
            symbol: ASSET_SYMBOL,
            decimals: DECIMALS,
            totalSupply: TOTAL_SUPPLY,
            metaCID: ASSET_META_CID,
            spv: address(spv),
            assetOwner: assetOwner,
            lockUpDuration: lockUpDuration
        });

        (address assetAddr,,) = nexaAssetFactory.deployAsset(params);

        vm.stopPrank();

        vm.startPrank(userA);
        vm.expectRevert();
        NexaAsset(assetAddr).initialMint(userA, 100e18);
        vm.stopPrank();
    }

    function testCreateAndCompleteOrder() public {
        (address asset, address assetManagerAddr, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);
        console.log("orderMngr ", orderMngr);
        vm.startPrank(relayer);
        uint256 userCreatedOrderAmount = 1e20;
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA,userCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManagerAddr), TOTAL_SUPPLY - userCreatedOrderAmount);
    }

    function testUserCannotTransferTokensBeforeLockUpDuration() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);
        vm.startPrank(relayer);
        uint256 userCreatedOrderAmount = 1e20;
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA,userCreatedOrderAmount);

        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userCreatedOrderAmount);
        vm.startPrank(userA);
        vm.expectRevert();

        INexaAsset(asset).transfer(userB, userCreatedOrderAmount);
        vm.stopPrank();
    }

    function testUserCanTransferTokensAfterLockUpDuration() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);
        vm.startPrank(relayer);
        uint256 userCreatedOrderAmount = 1e20;
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA,userCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userCreatedOrderAmount);

        //userA transfers tokens to userB after lockup duration
        vm.warp(block.timestamp + lockUpDuration);
        vm.startPrank(userA);
        INexaAsset(asset).transfer(userB, userCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(userA), userCreatedOrderAmount - userCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(userB), userCreatedOrderAmount);
        vm.stopPrank();

        //then userB transfer tokens to userC after lockup duration
        vm.warp(block.timestamp + lockUpDuration);
        vm.startPrank(userB);
        INexaAsset(asset).transfer(userC, userCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(userB), userCreatedOrderAmount - userCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(userC), userCreatedOrderAmount);
        vm.stopPrank();

        // //then userC transfer tokens to userD after lockup duration
        vm.warp(block.timestamp + lockUpDuration);
        vm.startPrank(userC);
        INexaAsset(asset).transfer(userD, userCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(userC), userCreatedOrderAmount - userCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(userD), userCreatedOrderAmount);
        vm.stopPrank();
    }

    function testUserMakePartialTransfer() public {
        ///User Makes partial transfers to different user after lockup period
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);
        vm.startPrank(relayer);
        uint256 userCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA,userCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userCreatedOrderAmount);
        vm.startPrank(userA);
        //userA transfers half of tokens to userB after lockup duration
        vm.warp(block.timestamp + lockUpDuration);
        INexaAsset(asset).transfer(userB, userCreatedOrderAmount / 2);
        assertEq(INexaAsset(asset).balanceOf(userA), userCreatedOrderAmount - userCreatedOrderAmount / 2);
        assertEq(INexaAsset(asset).balanceOf(userB), userCreatedOrderAmount / 2);

        //userA transfers remaining tokens to userB after lockup duration
        INexaAsset(asset).transfer(userC, userCreatedOrderAmount / 2);
        assertEq(INexaAsset(asset).balanceOf(userA), userCreatedOrderAmount - userCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(userC), userCreatedOrderAmount / 2);
        vm.stopPrank();
    }

    function testUserCannotTransferTokensWithoutSufficientBalance() public {
        ///User Makes partial transfers to different user after lockup period
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);
        vm.startPrank(relayer);
        uint256 userCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA,userCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userCreatedOrderAmount);
        vm.startPrank(userA);
        //userA transfers half of tokens to userB after lockup duration
        vm.warp(block.timestamp + lockUpDuration);
        INexaAsset(asset).transfer(userB, userCreatedOrderAmount / 2);
        assertEq(INexaAsset(asset).balanceOf(userA), userCreatedOrderAmount - userCreatedOrderAmount / 2);
        assertEq(INexaAsset(asset).balanceOf(userB), userCreatedOrderAmount / 2);

        //userA transfers remaining tokens to userB after lockup duration
        INexaAsset(asset).transfer(userC, userCreatedOrderAmount / 2);
        assertEq(INexaAsset(asset).balanceOf(userA), userCreatedOrderAmount - userCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(userC), userCreatedOrderAmount / 2);

        //Revert when userA transfers less than 1 token
        vm.expectRevert();
        INexaAsset(asset).transfer(userD, 1);

        //Revert when userA transfers more than he has after transferred to other users
        vm.expectRevert();
        INexaAsset(asset).transfer(userD, userCreatedOrderAmount);

        vm.stopPrank();
    }
    //Added this
    function testUserCannottransferFromWithoutSufficentBalance() public {
        ///User Makes partial transfers to different user after lockup period
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);
        vm.startPrank(relayer);
        uint256 userCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA,userCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userCreatedOrderAmount);
        vm.startPrank(userA);
        //userA approves userB to spend tokens after lockup duration
        vm.warp(block.timestamp + lockUpDuration);
        INexaAsset(asset).approve(userB, userCreatedOrderAmount / 2);

        //userB transfer tokens from userA to userC
        vm.startPrank(userB);
        INexaAsset(asset).transferFrom(userA, userC, userCreatedOrderAmount / 2);
        assertEq(INexaAsset(asset).balanceOf(userA), userCreatedOrderAmount - userCreatedOrderAmount / 2);
        assertEq(INexaAsset(asset).balanceOf(userC), userCreatedOrderAmount / 2);

        //userB tries to transfer remaining tokens from userA to userC but should revert due to insufficient allowance
        vm.expectRevert();
        INexaAsset(asset).transferFrom(userA, userC, userCreatedOrderAmount / 2);

        vm.stopPrank();
    }

    ///test fullyUsedTokens should be true when user transfers all tokens
    function testUserFullyUsedTokensIsFalse() public {
        ///User Makes partial transfers to different user after lockup period
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);
        vm.startPrank(relayer);
        uint256 userCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, userCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userCreatedOrderAmount);
        vm.startPrank(userA);
        //userA transfers half of tokens to userB after lockup duration
        vm.warp(block.timestamp + lockUpDuration);
        INexaAsset(asset).transfer(userB, userCreatedOrderAmount / 2); //50 tokens to userB
        assertEq(INexaAsset(asset).balanceOf(userA), userCreatedOrderAmount - userCreatedOrderAmount / 2);
        assertEq(INexaAsset(asset).balanceOf(userB), userCreatedOrderAmount / 2);

        //userA transfers remaining tokens to userB after lockup duration
        INexaAsset(asset).transfer(userC, userCreatedOrderAmount / 2); //50 tokens to userC
        assertEq(INexaAsset(asset).balanceOf(userA), userCreatedOrderAmount - userCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(userC), userCreatedOrderAmount / 2);


        (
            uint256 amount,
            uint256 purchaseTimestamp,
            uint256 amountRemainingToSpend,
            bool fullyUsedTokens,
            address investorAddress,
            uint256 id
        ) = INexaAsset(asset).getUserTransferData(userA, 1);
        console.log("amount", amount);
        console.log("purchaseTimestamp", purchaseTimestamp);
        console.log("amountRemainingToSpend", amountRemainingToSpend);
        console.log("fullyUsedTokens", fullyUsedTokens);
        console.log("investor", investorAddress);
        console.log("id", id);

        assertEq(amount, userCreatedOrderAmount);
        assertEq(amountRemainingToSpend, 0);
        assertEq(fullyUsedTokens, true);
        assertEq(investorAddress, userA);
        assertEq(id, 1);

        vm.stopPrank();
    }
    //Added this
    function testgetUserTransferDatarevertswhenInvestorIsZero() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        address userA = address(0xA1);
        uint256 transferId = 1;


        vm.expectRevert();
        INexaAsset(asset).getUserTransferData(userA, transferId);
    }


    //test user cannot transfer the locked tokens
    function testUserCannotTransferTheLockedTokens() public {
        ///User Makes partial transfers to different user after lockup period
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);
        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

        //after 2 days the userA make another order
        vm.warp(block.timestamp + 2 days);
        vm.startPrank(relayer);
        uint256 userSecondCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId2) = INexaOrderManager(orderMngr).createOrder(userA, userSecondCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId2);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount + userSecondCreatedOrderAmount);
        assertEq(
            INexaAsset(asset).balanceOf(assetManager),
            TOTAL_SUPPLY - (userFirstCreatedOrderAmount + userSecondCreatedOrderAmount)
        );
        vm.startPrank(userA);
        //now after lockup period, user wants to send tokens (first order amount and second order amount) to userB
        vm.warp(block.timestamp + 9 days);
        vm.expectRevert();
        INexaAsset(asset).transfer(userB, userFirstCreatedOrderAmount + userSecondCreatedOrderAmount);

        vm.stopPrank();
    }

    function testUserCanOnlyTransferTheUnlockedTokens() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);
        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA,userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

        vm.startPrank(relayer);
        //after 2 days the userA make another order
        vm.warp(block.timestamp + 2 days);
        uint256 userSecondCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId2) = INexaOrderManager(orderMngr).createOrder(userA, userSecondCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId2);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount + userSecondCreatedOrderAmount);
        assertEq(
            INexaAsset(asset).balanceOf(assetManager),
            TOTAL_SUPPLY - (userFirstCreatedOrderAmount + userSecondCreatedOrderAmount)
        );
        vm.startPrank(userA);
        //now after lockup period, userA   send tokens to userB
        vm.warp(block.timestamp + 9 days);
        INexaAsset(asset).transfer(userB, userFirstCreatedOrderAmount);

        assertEq(INexaAsset(asset).balanceOf(userA), userSecondCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(userB), userFirstCreatedOrderAmount);

        vm.warp(block.timestamp + 2 days);
        INexaAsset(asset).transfer(userB, userSecondCreatedOrderAmount);

        assertEq(INexaAsset(asset).balanceOf(userA), 0);
        assertEq(INexaAsset(asset).balanceOf(userB), userFirstCreatedOrderAmount + userSecondCreatedOrderAmount);

        vm.stopPrank();
    }

    function testCannotTransferWithoutHavingBalance() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);
        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA,userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);
        vm.startPrank(relayer);
        //after 2 days the userA make another order
        vm.warp(block.timestamp + 2 days);
        uint256 userSecondCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId2) = INexaOrderManager(orderMngr).createOrder(userA, userSecondCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId2);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount + userSecondCreatedOrderAmount);
        assertEq(
            INexaAsset(asset).balanceOf(assetManager),
            TOTAL_SUPPLY - (userFirstCreatedOrderAmount + userSecondCreatedOrderAmount)
        );
        vm.startPrank(userA);
        //now after lockup period, userA   send tokens to userB
        vm.warp(block.timestamp + 9 days);
        INexaAsset(asset).transfer(userB, userFirstCreatedOrderAmount);

        assertEq(INexaAsset(asset).balanceOf(userA), userSecondCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(userB), userFirstCreatedOrderAmount);

        vm.warp(block.timestamp + 2 days);
        INexaAsset(asset).transfer(userB, userSecondCreatedOrderAmount);

        assertEq(INexaAsset(asset).balanceOf(userA), 0);
        assertEq(INexaAsset(asset).balanceOf(userB), userFirstCreatedOrderAmount + userSecondCreatedOrderAmount);

        //revert when userA try to transfer without having balance
        vm.expectRevert();
        INexaAsset(asset).transfer(userC, userSecondCreatedOrderAmount);

        vm.stopPrank();
    }

    //test userA got the tokens and approved to userB before lockin period and revert when userB transfers tokens from UserA
    function testCanApproveBeforeLockinPeriodAndRevertWhenUserBTransfersTokensFromUserA() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);
        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA,userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);
        vm.startPrank(userA);
        //now the userA approves tokens to userB
        INexaAsset(asset).approve(userB, userFirstCreatedOrderAmount);

        assertEq(INexaAsset(asset).allowance(userA, userB), userFirstCreatedOrderAmount);

        vm.stopPrank();

        //Revert when userB try to transfer tokens from userA
        vm.startPrank(userB);
        vm.expectRevert();
        INexaAsset(asset).transferFrom(userA, userB, userFirstCreatedOrderAmount);
        vm.stopPrank();

        //revert even after 10 days(before lockup period) userB try to transfer tokens from userA
        vm.warp(block.timestamp + 10 days);
        vm.startPrank(userB);
        vm.expectRevert();
        INexaAsset(asset).transferFrom(userA, userB, userFirstCreatedOrderAmount);
        vm.stopPrank();
    }

    function testCanApproveBeforeLockupPeriodAndUserBTransfersTokensFromUserAAfterLockupPeriod() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);
        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);
        vm.startPrank(userA);
        //now the userA approves tokens to userB
        INexaAsset(asset).approve(userB, userFirstCreatedOrderAmount);

        assertEq(INexaAsset(asset).allowance(userA, userB), userFirstCreatedOrderAmount);

        vm.stopPrank();

        vm.warp(block.timestamp + lockUpDuration);

        //Revert when userB try to transfer tokens from userA
        vm.startPrank(userB);

        INexaAsset(asset).transferFrom(userA, userB, userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(userA), 0);
        assertEq(INexaAsset(asset).balanceOf(userB), userFirstCreatedOrderAmount);
        vm.stopPrank();
    }

    //test all view functions
    function testGetFunctionsOfAsset() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

        //get Metadata
        assertEq(INexaAsset(asset).name(), ASSET_NAME);
        assertEq(INexaAsset(asset).symbol(), ASSET_SYMBOL);
        assertEq(INexaAsset(asset).decimals(), 18);
        assertEq(INexaAsset(asset).totalSupply(), TOTAL_SUPPLY);
        assertEq(INexaAsset(asset).getLockUpDuration(), lockUpDuration);
        assertEq(INexaAsset(asset).getAssetOwner(), assetOwner);
        assertEq(INexaAsset(asset).getOrderManager(), orderMngr);
        assertEq(INexaAsset(asset).getAssetManager(), assetManager);
        assertEq(INexaAsset(asset).getMetaCID(), ASSET_META_CID);

        assertEq(INexaAsset(asset).allowance(userA, userB), 0);
        assertEq(INexaAsset(asset).identityRegistry(), nexaAuthority.getIdentityRegistry());
        assertEq(INexaAsset(asset).compliance(), nexaAssetFactory.getAssetModularCompliance(asset));
        assertEq(INexaAsset(asset).paused(), false);
        assertEq(INexaAsset(asset).isFrozen(userA), false);
        assertEq(INexaAsset(asset).getFrozenTokens(userA), 0);
        assertEq(INexaAsset(asset).decimals(), 18);
        assertEq(INexaAsset(asset).name(), ASSET_NAME);
        assertEq(INexaAsset(asset).symbol(), ASSET_SYMBOL);
        assertEq(INexaAsset(asset).onchainID(), nexaAuthority.getIdentityInIdFactory(asset));
        assertEq(INexaAsset(asset).version(), TOKEN_VERSION);
        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).getSPV(), nexaAssetFactory.getAssetSPV(asset));

        uint256[] memory transferIds = INexaAsset(asset).getUserTransferIds(userA);
        console.log("TransferId of UserA", transferIds[0]);

        (
            uint256 amount,
            uint256 purchaseTimestamp,
            uint256 amountRemainingToSpend,
            bool fullyUsedTokens,
            address investorAddress,
            uint256 id
        ) = INexaAsset(asset).getUserTransferData(userA, transferIds[0]);
        console.log("amount", amount);
        console.log("purchaseTimestamp", purchaseTimestamp);
        console.log("amountRemainingToSpend", amountRemainingToSpend);
        console.log("fullyUsedTokens", fullyUsedTokens);
        console.log("investor", investorAddress);
        console.log("id", id);
    }

    //test without allowance from userA, userB cant transfer tokens from userA
    function testWithoutAllowanceFromUserAUserBCantTransferTokensFromUserA() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);
        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

        vm.stopPrank();

        vm.warp(block.timestamp + lockUpDuration);

        //Revert when userB try to transfer tokens from userA
        vm.startPrank(userB);
        vm.expectRevert();
        INexaAsset(asset).transferFrom(userA, userB, userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(userB), 0);
        vm.stopPrank();
    }

    //test user got the token on lockupDuration of 12 days and admin changed it to 9 days. Then user can transfer tokens after 9 days
    function testUpdateLockUpDurationFunctionality() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);
        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

        vm.startPrank(assetOwner);
        INexaAsset(asset).updateLockUpDuration(9 days);
        vm.stopPrank();

        vm.warp(block.timestamp + 9 days);

        vm.startPrank(userA);
        INexaAsset(asset).transfer(userB, userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(userA), 0);
        assertEq(INexaAsset(asset).balanceOf(userB), userFirstCreatedOrderAmount);
        vm.stopPrank();
    }

    function testEveryUserCanTransferTokensAfterLockUpDuration() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);
        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

        vm.startPrank(assetOwner);
        INexaAsset(asset).updateLockUpDuration(9 days);
        vm.stopPrank();

        vm.warp(block.timestamp + 9 days);

        vm.startPrank(userA);
        INexaAsset(asset).transfer(userB, userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(userA), 0);
        assertEq(INexaAsset(asset).balanceOf(userB), userFirstCreatedOrderAmount);
        vm.stopPrank();

        vm.warp(block.timestamp + 9 days);

        vm.startPrank(userB);
        INexaAsset(asset).transfer(userA, userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(userB), 0);
        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        vm.stopPrank();
    }

    //test cannot transfer before newly updated lockup duration
    function testCannotTransferBeforeNewlyUpdatedLockupDuration() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);
        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA,userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

        vm.stopPrank();

        vm.startPrank(assetOwner);
        INexaAsset(asset).updateLockUpDuration(7 days);
        vm.stopPrank();

        vm.warp(block.timestamp + 6 days);

        vm.startPrank(userA);
        vm.expectRevert();
        INexaAsset(asset).transfer(userB, userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(userB), 0);
        vm.stopPrank();
    }

    //test all admin functions
    function testAllAdminFunctions() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);

        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

        vm.startPrank(assetOwner);
        //updateLockUpDuration
        INexaAsset(asset).updateLockUpDuration(9 days);
        assertEq(INexaAsset(asset).getLockUpDuration(), 9 days);

        //setName
        vm.expectRevert();
        INexaAsset(asset).setName("");
        

        INexaAsset(asset).setName("New Name");
        assertEq(INexaAsset(asset).name(), "New Name");

        //setSymbol
        vm.expectRevert();
        INexaAsset(asset).setSymbol("");
        



        INexaAsset(asset).setSymbol("New Symbol");
        assertEq(INexaAsset(asset).symbol(), "New Symbol");

        //setOnchainID
        INexaAsset(asset).setOnchainID(address(1));
        assertEq(INexaAsset(asset).onchainID(), address(1));

        //pause
        INexaAsset(asset).pause();
        assertEq(INexaAsset(asset).paused(), true);

        //unpause
        INexaAsset(asset).unpause();
        assertEq(INexaAsset(asset).paused(), false);

        //updateMetadata
        INexaAsset(asset).updateMetaCID("New Metadata");
        assertEq(INexaAsset(asset).getMetaCID(), "New Metadata");

        //forceUnlock
        vm.expectRevert();
        INexaAsset(asset)
            .forceUnlock(userFirstCreatedOrderAmount, 11 days, userFirstCreatedOrderAmount, false, address(0), 1);

        INexaAsset(asset)
            .forceUnlock(userFirstCreatedOrderAmount, 11 days, userFirstCreatedOrderAmount, false, userA, 1);
        assertEq(INexaAsset(asset).getUserTransferIds(userA)[0], 1);

        //setIdentityRegistry
        address identityRegistryHere = address(new IdentityRegistry());
        INexaAsset(asset).setIdentityRegistry(identityRegistryHere);
        assertEq(INexaAsset(asset).identityRegistry(), identityRegistryHere);

        //setCompliance
        address complianceHere = address(new ModularCompliance());
        INexaAsset(asset).setCompliance(complianceHere);
        assertEq(INexaAsset(asset).compliance(), complianceHere);

        vm.stopPrank();
    }

    function testUnAuthorizedCannotCallAdminFunctions() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);

        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

        vm.startPrank(userC);
        //updateLockUpDuration
        vm.expectRevert();
        INexaAsset(asset).updateLockUpDuration(9 days);

        //setName
        vm.expectRevert();

        INexaAsset(asset).setName("New Name");

        //setSymbol
        vm.expectRevert();

        INexaAsset(asset).setSymbol("New Symbol");

        //setOnchainID
        vm.expectRevert();

        INexaAsset(asset).setOnchainID(address(1));

        //pause
        vm.expectRevert();

        INexaAsset(asset).pause();

        //unpause
        vm.expectRevert();

        INexaAsset(asset).unpause();

        //updateMetadata
        vm.expectRevert();

        INexaAsset(asset).updateMetaCID("New Metadata");

        //forceUnlock
        //Added this
        vm.expectRevert();

        INexaAsset(asset)
            .forceUnlock(userFirstCreatedOrderAmount, 11 days, userFirstCreatedOrderAmount, false, userA, 1);

        //setIdentityRegistry
        vm.expectRevert();

        INexaAsset(asset).setIdentityRegistry(address(1));

        //setCompliance
        vm.expectRevert();

        INexaAsset(asset).setCompliance(address(1));

        vm.stopPrank();
    }

    //test can't mint any tokens when token is deployed.
    function testCanMintTokensWhenTokenIsDeployed() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);

        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

        vm.startPrank(assetOwner);
        INexaAsset(asset).mint(userA, 1e20);
        vm.stopPrank();
    }


 
    //test burning functionality
    function testBurningFunctionality() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);

        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

        vm.startPrank(assetOwner);
        INexaAsset(asset).burn(userA, 1e20);
        assertEq(INexaAsset(asset).balanceOf(userA), 0);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);
        vm.stopPrank();
    }
    function testBurnReverts() public {
        (address asset,,) = _deploySPVAndAsset();

        uint256 burnAmount = 1e20;

        vm.startPrank(assetOwner);
        vm.expectRevert();
        INexaAsset(asset).burn(userA, burnAmount);
        vm.stopPrank();
    }

    //test frozen functionality
    //frozen wallets should not be able to transfer tokens
    function testFrozenFunctionality() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);

        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA,userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

        vm.startPrank(assetOwner);
        INexaAsset(asset).setAddressFrozen(userA, true);
        assertEq(INexaAsset(asset).isFrozen(userA), true);
        vm.stopPrank();

        vm.warp(block.timestamp + lockUpDuration);

        vm.startPrank(userA);
        vm.expectRevert();
        INexaAsset(asset).transfer(userB, 1e20);
        vm.stopPrank();
    }

    //test frozen wallet address cannot make an order
    function testFrozenWalletCannotMakeOrder() public {
        (address asset,, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);

        vm.startPrank(assetOwner);
        INexaAsset(asset).setAddressFrozen(userA, true);
        assertEq(INexaAsset(asset).isFrozen(userA), true);
        vm.stopPrank();

        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.expectRevert();

        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        vm.stopPrank();
    }

    //test freeze partial tokens
    function testFreezePartialTokens() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);

        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

        vm.startPrank(assetOwner);
        INexaAsset(asset).freezePartialTokens(userA, userFirstCreatedOrderAmount / 2);
        vm.stopPrank();

        vm.warp(block.timestamp + lockUpDuration);

        //cannot transfer frozen tokens
        vm.startPrank(userA);
        vm.expectRevert();
        INexaAsset(asset).transfer(userB, 1e20);
        vm.stopPrank();

        //can transfer unfrozen tokens
        vm.startPrank(userA);
        INexaAsset(asset).transfer(userB, userFirstCreatedOrderAmount / 2);
        vm.stopPrank();
    }
    function testFreezePartialTokensRevertsAmountExceedBalance() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);

        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

        vm.startPrank(assetOwner);
        vm.expectRevert();
        INexaAsset(asset).freezePartialTokens(userA, userFirstCreatedOrderAmount + 1);
        vm.stopPrank();
    }

    //test unfreeze partial tokens
    function testUnfreezePartialTokens() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);

        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

        vm.startPrank(assetOwner);
        INexaAsset(asset).freezePartialTokens(userA, userFirstCreatedOrderAmount / 2);
        vm.stopPrank();

        assertEq(INexaAsset(asset).getFrozenTokens(userA), userFirstCreatedOrderAmount / 2);

        vm.warp(block.timestamp + lockUpDuration);

        //cannot transfer frozen tokens
        vm.startPrank(userA);
        vm.expectRevert();
        INexaAsset(asset).transfer(userB, 1e20);
        vm.stopPrank();

        //can transfer unfrozen tokens
        vm.startPrank(userA);
        INexaAsset(asset).transfer(userB, userFirstCreatedOrderAmount / 2);
        vm.stopPrank();

        vm.startPrank(assetOwner);
        INexaAsset(asset).unfreezePartialTokens(userA, userFirstCreatedOrderAmount / 2);
        vm.stopPrank();

        //can transfer unfrozen tokens
        vm.startPrank(userA);
        INexaAsset(asset).transfer(userB, userFirstCreatedOrderAmount / 2);
        vm.stopPrank();

        assertEq(INexaAsset(asset).getFrozenTokens(userA), 0);
    }
    function testUnfreezePartialTokensRevertsAmountExceedFrozenTokens() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);

        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

        vm.startPrank(assetOwner);
        INexaAsset(asset).freezePartialTokens(userA, userFirstCreatedOrderAmount / 2);
        vm.stopPrank();

        assertEq(INexaAsset(asset).getFrozenTokens(userA), userFirstCreatedOrderAmount / 2);

        vm.startPrank(assetOwner);
        vm.expectRevert();
        INexaAsset(asset).unfreezePartialTokens(userA, userFirstCreatedOrderAmount / 2 + 1);
        vm.stopPrank();
    }

    //test burn with frozen functionality
    function testBurnWithFrozen() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);

        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA,userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

        vm.startPrank(assetOwner);
        INexaAsset(asset).freezePartialTokens(userA, userFirstCreatedOrderAmount / 2);
        vm.stopPrank();

        assertEq(INexaAsset(asset).getFrozenTokens(userA), userFirstCreatedOrderAmount / 2);

        vm.startPrank(assetOwner);
        INexaAsset(asset).burn(userA, userFirstCreatedOrderAmount / 2);
        vm.stopPrank();
    }

    //test can burn more than frozen tokens
    function testBurnMoreThanFrozenTokens() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);

        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

        vm.startPrank(assetOwner);
        INexaAsset(asset).freezePartialTokens(userA, userFirstCreatedOrderAmount / 2);
        vm.stopPrank();

        assertEq(INexaAsset(asset).getFrozenTokens(userA), userFirstCreatedOrderAmount / 2);

        vm.startPrank(assetOwner);
        INexaAsset(asset).burn(userA, userFirstCreatedOrderAmount);
        vm.stopPrank();

        assertEq(INexaAsset(asset).getFrozenTokens(userA), 0);
        assertEq(INexaAsset(asset).balanceOf(userA), 0);
    }

    //test burn with frozen functionality and unfrozen functionality
    function testBurnWithFrozenAndUnfreeze() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);

        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA,userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

        vm.startPrank(assetOwner);
        INexaAsset(asset).freezePartialTokens(userA, userFirstCreatedOrderAmount / 2);
        vm.stopPrank();

        assertEq(INexaAsset(asset).getFrozenTokens(userA), userFirstCreatedOrderAmount / 2);

        vm.startPrank(assetOwner);
        INexaAsset(asset).unfreezePartialTokens(userA, userFirstCreatedOrderAmount / 2);
        vm.stopPrank();

        assertEq(INexaAsset(asset).getFrozenTokens(userA), 0);

        vm.startPrank(assetOwner);
        INexaAsset(asset).burn(userA, userFirstCreatedOrderAmount);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), 0);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);
    }

    //test assetOwner doesnt have any transferIds
    function testAssetOwnerDoesntHaveTransferIds() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);

        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

        uint256[] memory trasnferIds = INexaAsset(asset).getUserTransferIds(assetOwner);

        assertEq(trasnferIds.length, 0);
    }

    //when paused tokens cannot be transferred
    function testTransferPaused() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);

        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

        vm.startPrank(assetOwner);
        INexaAsset(asset).pause();
        vm.stopPrank();

        vm.startPrank(userA);
        vm.expectRevert();
        INexaAsset(asset).transfer(userB, 1e20);
        vm.stopPrank();

        vm.startPrank(relayer);
        (uint256 orderId2) = INexaOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.expectRevert();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId2);
        vm.stopPrank();
    }

    //test can transfer after token unpaused
    function testTransferAfterTokenUnpaused() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);

        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

        vm.warp(block.timestamp + lockUpDuration);

        vm.startPrank(assetOwner);
        INexaAsset(asset).pause();
        vm.stopPrank();

        vm.startPrank(userA);
        vm.expectRevert();
        INexaAsset(asset).transfer(userB, 1e20);
        vm.stopPrank();

        vm.startPrank(relayer);
        (uint256 orderId2) = INexaOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
        vm.expectRevert();
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId2);
        vm.stopPrank();

        vm.startPrank(assetOwner);
        INexaAsset(asset).unpause();
        vm.stopPrank();

        vm.startPrank(userA);
        INexaAsset(asset).transfer(userB, 1e20);
        vm.stopPrank();

        vm.startPrank(relayer);
        (uint256 orderId3) = INexaOrderManager(orderMngr).createOrder(userA,userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId3);
        vm.stopPrank();
    }

    //test batch freeze and unfreeze functionality

    function testBatchFreezeAndUnfreeze() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);

        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA,userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

        vm.startPrank(relayer);
        uint256 userSecondCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId2) = INexaOrderManager(orderMngr).createOrder(userB,userSecondCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId2);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userB), userSecondCreatedOrderAmount);
        assertEq(
            INexaAsset(asset).balanceOf(assetManager),
            TOTAL_SUPPLY - userFirstCreatedOrderAmount - userSecondCreatedOrderAmount
        );

        vm.warp(block.timestamp + lockUpDuration);

        address[] memory userAddresses = new address[](2);
        userAddresses[0] = userA;
        userAddresses[1] = userB;

        uint256[] memory amounts = new uint256[](2);
        amounts[0] = userFirstCreatedOrderAmount;
        amounts[1] = userFirstCreatedOrderAmount;

        vm.startPrank(assetOwner);
        INexaAsset(asset).batchFreezePartialTokens(userAddresses, amounts);
        vm.stopPrank();

        assertEq(INexaAsset(asset).getFrozenTokens(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).getFrozenTokens(userB), userFirstCreatedOrderAmount);

        vm.startPrank(userA);
        vm.expectRevert();
        INexaAsset(asset).transfer(userB, 1e20);
        vm.stopPrank();

        vm.startPrank(userB);
        vm.expectRevert();
        INexaAsset(asset).transfer(userA, 1e20);
        vm.stopPrank();

        vm.startPrank(assetOwner);
        INexaAsset(asset).batchUnfreezePartialTokens(userAddresses, amounts);
        vm.stopPrank();

        assertEq(INexaAsset(asset).getFrozenTokens(userA), 0);
        assertEq(INexaAsset(asset).getFrozenTokens(userB), 0);

        vm.startPrank(userA);
        INexaAsset(asset).transfer(userB, 1e20);
        vm.stopPrank();

        vm.startPrank(userB);
        INexaAsset(asset).transfer(userA, 1e20);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(userB), userFirstCreatedOrderAmount);
    }

    function testbatchFreezeAndUnfreezeRevertInvalidLength() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);

        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA,userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

        vm.startPrank(relayer);
        uint256 userSecondCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId2) = INexaOrderManager(orderMngr).createOrder(userB,userSecondCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId2);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userB), userSecondCreatedOrderAmount);
        assertEq(
            INexaAsset(asset).balanceOf(assetManager),
            TOTAL_SUPPLY - userFirstCreatedOrderAmount - userSecondCreatedOrderAmount
        );

        vm.warp(block.timestamp + lockUpDuration);

        address[] memory userAddresses = new address[](2);
        userAddresses[0] = userA;
        userAddresses[1] = userB;

        uint256[] memory amounts = new uint256[](3);
        amounts[0] = userFirstCreatedOrderAmount;
        amounts[1] = userFirstCreatedOrderAmount;
        amounts[2] = userFirstCreatedOrderAmount;

        vm.startPrank(assetOwner);
        vm.expectRevert();
        INexaAsset(asset).batchFreezePartialTokens(userAddresses, amounts);
        vm.stopPrank();
    }

    //test batch set addresses frozen

    function testSetAddressesFrozen() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);

        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA,userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

        vm.warp(block.timestamp + lockUpDuration);

        address[] memory userAddresses = new address[](2);
        userAddresses[0] = userA;
        userAddresses[1] = userB;

        bool[] memory freeze = new bool[](2);
        freeze[0] = true;
        freeze[1] = true;

        vm.startPrank(assetOwner);
        INexaAsset(asset).batchSetAddressFrozen(userAddresses, freeze);
        vm.stopPrank();

        assertEq(INexaAsset(asset).isFrozen(userA), true);
        assertEq(INexaAsset(asset).isFrozen(userB), true);
    }

    //added this
    function testBatchSetAddressesFrozenRevertInvalidLength() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);

        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA,userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

        vm.warp(block.timestamp + lockUpDuration);

        address[] memory userAddresses = new address[](2);
        userAddresses[0] = userA;
        userAddresses[1] = userB;

        bool[] memory freeze = new bool[](3);
        freeze[0] = true;
        freeze[1] = true;
        freeze[2] = true;

        vm.startPrank(assetOwner);
        vm.expectRevert();
        INexaAsset(asset).batchSetAddressFrozen(userAddresses, freeze);
        vm.stopPrank();
    }

    //test batch mint
    function testBatchMint() public {
        (address asset,,) = _deploySPVAndAsset();
        console.log("asset ", asset);

        address[] memory addresses = new address[](2);
        addresses[0] = userA;
        addresses[1] = userB;

        uint256[] memory amounts = new uint256[](2);
        amounts[0] = 1e20;
        amounts[1] = 1e20;

        vm.startPrank(assetOwner);
        INexaAsset(asset).batchMint(addresses, amounts);
        vm.stopPrank();
    }

    //Added this
    function testBatchMintRevertsInvalidLength() public {
        (address asset,,) = _deploySPVAndAsset();
        console.log("asset ", asset);

        address[] memory addresses = new address[](2);
        addresses[0] = userA;
        addresses[1] = userB;

        uint256[] memory amounts = new uint256[](3);
        amounts[0] = 1e20;
        amounts[1] = 1e20;
        amounts[2] = 1e20;

        vm.startPrank(assetOwner);
        vm.expectRevert();
        INexaAsset(asset).batchMint(addresses, amounts);
        vm.stopPrank();
    }
    // test batch burn

    function testBatchBurn() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);

        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA,userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

        vm.startPrank(relayer);
        uint256 userSecondCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId2) = INexaOrderManager(orderMngr).createOrder(userB, userSecondCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId2);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userB), userSecondCreatedOrderAmount);
        assertEq(
            INexaAsset(asset).balanceOf(assetManager),
            TOTAL_SUPPLY - userFirstCreatedOrderAmount - userSecondCreatedOrderAmount
        );

        address[] memory addresses = new address[](2);
        addresses[0] = userA;
        addresses[1] = userB;

        uint256[] memory amounts = new uint256[](2);
        amounts[0] = 1e20;
        amounts[1] = 1e20;

        vm.startPrank(assetOwner);
        INexaAsset(asset).batchBurn(addresses, amounts);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), 0);
        assertEq(INexaAsset(asset).balanceOf(userB), 0);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - 2e20);
    }

    //Added this
    function testBatchBurnRevertInvalidLength() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);

        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA,userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

        address[] memory addresses = new address[](2);
        addresses[0] = userA;
        addresses[1] = userB;

        uint256[] memory amounts = new uint256[](3);
        amounts[0] = 1e20;
        amounts[1] = 1e20;
        amounts[2] = 1e20;

        vm.startPrank(assetOwner);
        vm.expectRevert();
        INexaAsset(asset).batchBurn(addresses, amounts);
        vm.stopPrank();
    }

    // test increase allowance
    function testIncreaseAllowance() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);

        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA,userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

        vm.warp(block.timestamp + lockUpDuration);

        vm.startPrank(userA);
        INexaAsset(asset).increaseAllowance(userB, 1e20);
        assertEq(INexaAsset(asset).allowance(userA, userB), 1e20);
        vm.stopPrank();

        vm.startPrank(userB);
        INexaAsset(asset).transferFrom(userA, userB, 1e20);
        assertEq(INexaAsset(asset).balanceOf(userB), 1e20);
        vm.stopPrank();
    }
    //decrease allowance

    function testDecreaseAllowance() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);

        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

        vm.warp(block.timestamp + lockUpDuration);

        vm.startPrank(userA);
        INexaAsset(asset).increaseAllowance(userB, 1e20);
        assertEq(INexaAsset(asset).allowance(userA, userB), 1e20);
        vm.stopPrank();

        vm.startPrank(userA);
        INexaAsset(asset).decreaseAllowance(userB, 1e20);
        assertEq(INexaAsset(asset).allowance(userA, userB), 0);
        vm.stopPrank();

        vm.startPrank(userB);
        vm.expectRevert();
        INexaAsset(asset).transferFrom(userA, userB, 1e20);
        vm.stopPrank();
    }
    //batch transfer

    function testBatchTransfer() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);

        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

        vm.warp(block.timestamp + lockUpDuration);

        address[] memory userAddresses = new address[](2);
        userAddresses[0] = userB;
        userAddresses[1] = userC;

        uint256[] memory amounts = new uint256[](2);
        amounts[0] = userFirstCreatedOrderAmount / 2;
        amounts[1] = userFirstCreatedOrderAmount / 2;

        vm.startPrank(userA);
        INexaAsset(asset).batchTransfer(userAddresses, amounts);
        assertEq(INexaAsset(asset).balanceOf(userB), userFirstCreatedOrderAmount / 2);
        assertEq(INexaAsset(asset).balanceOf(userC), userFirstCreatedOrderAmount / 2);
        vm.stopPrank();
    }
    //Added this
    function testBatchTransferReverts() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);

        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

        vm.warp(block.timestamp + lockUpDuration);

        address[] memory userAddresses = new address[](2);
        userAddresses[0] = userB;
        userAddresses[1] = userC;

        uint256[] memory amounts = new uint256[](2);
        amounts[0] = userFirstCreatedOrderAmount / 2;
        amounts[1] = userFirstCreatedOrderAmount; //more than balance

        vm.startPrank(userA);
        vm.expectRevert();
        INexaAsset(asset).batchTransfer(userAddresses, amounts);
        vm.stopPrank();
    }

    //forced transfer
    function testForcedTransfer() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);

        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

        vm.stopPrank();
        vm.warp(block.timestamp + lockUpDuration);

        vm.startPrank(assetOwner);
        INexaAsset(asset).freezePartialTokens(userA, userFirstCreatedOrderAmount / 2);
        INexaAsset(asset).forcedTransfer(userA, userB, userFirstCreatedOrderAmount - 10e18);
        assertEq(INexaAsset(asset).balanceOf(userB), 90e18);
        assertEq(INexaAsset(asset).getFrozenTokens(userA), 10e18);
        vm.stopPrank();
    }
    //batch forced transfer

    function testBatchForcedTransfer() public {

        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);

        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

        vm.startPrank(relayer);

        (uint256 orderId2) = INexaOrderManager(orderMngr).createOrder(userB, userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId2);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - 2 * userFirstCreatedOrderAmount);

        vm.warp(block.timestamp + lockUpDuration);

        address[] memory userFromAddresses = new address[](2);
        userFromAddresses[0] = userA;
        userFromAddresses[1] = userB;

        address[] memory userToAddresses = new address[](2);
        userToAddresses[0] = userC;
        userToAddresses[1] = userD;

        uint256[] memory amounts = new uint256[](2);
        amounts[0] = userFirstCreatedOrderAmount - 10e18; //90e18
        amounts[1] = userFirstCreatedOrderAmount - 10e18; //90e18

        address;
        vm.startPrank(assetOwner);
        INexaAsset(asset).freezePartialTokens(userA, userFirstCreatedOrderAmount / 2);
        INexaAsset(asset).freezePartialTokens(userB, userFirstCreatedOrderAmount / 2);
    
        //Revert Cases
        vm.expectRevert();
        INexaAsset(asset).batchForcedTransfer(user99, userToAddresses, amounts);

        vm.expectRevert();
        INexaAsset(asset).batchForcedTransfer(userFromAddresses, user99, amounts);

        //Passing case
        INexaAsset(asset).batchForcedTransfer(userFromAddresses, userToAddresses, amounts);
        assertEq(INexaAsset(asset).balanceOf(userC), 90e18);
        assertEq(INexaAsset(asset).balanceOf(userD), 90e18);
        assertEq(INexaAsset(asset).getFrozenTokens(userA), 10e18);
        assertEq(INexaAsset(asset).getFrozenTokens(userB), 10e18);
        vm.stopPrank();
    }
    //added this
    function testBatchTransferRevertsInvlaidLengths() public {
        (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
        console.log("asset ", asset);

        vm.startPrank(relayer);
        uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
        assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

        vm.warp(block.timestamp + lockUpDuration);

        address[] memory userAddresses = new address[](2);
        userAddresses[0] = userB;
        userAddresses[1] = userC;

        uint256[] memory amounts = new uint256[](3);
        amounts[0] = userFirstCreatedOrderAmount / 2;
        amounts[1] = userFirstCreatedOrderAmount / 2;
        amounts[2] = userFirstCreatedOrderAmount / 2;

        vm.startPrank(userA);
        vm.expectRevert();
        INexaAsset(asset).batchTransfer(userAddresses, amounts);
        vm.stopPrank();
    }

    function testUpgradeDeployedAsset() public {
        (address asset,,) = _deploySPVAndAsset();
        console.log("asset ", asset);
        vm.startPrank(assetOwner);
        address newImpl = address(new NexaAsset());
        NexaAsset(asset).upgradeTo(newImpl);
        vm.stopPrank();
    }

    //Added this
    function testRevertDepledAsset() public {
        (address asset,,) = _deploySPVAndAsset();
        console.log("asset ", asset);
        vm.startPrank(assetOwner);
        address newImpl = address(0);
        vm.expectRevert();
        NexaAsset(asset).upgradeTo(newImpl);
        vm.stopPrank();
    }

    function testRecoveryAddress() public {
        address user99 =address(0);
        (address asset, address assetManagerAddr, address orderMngr) = _deploySPVAndAsset();

        // Step 1: Give userA some tokens
        vm.startPrank(relayer);
        uint256 userCreatedOrderAmount = 1e20; // 100 tokens
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, userCreatedOrderAmount);
        vm.stopPrank();

        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        assertEq(INexaAsset(asset).balanceOf(userA), userCreatedOrderAmount);

        // Step 2: Create a NEW wallet for recovery (not already registered)
        address newWallet = makeAddr("NEW_WALLET");

        // Step 3: Add newWallet as management key (purpose=1) to userA's onchainID
        bytes32 newWalletKey = keccak256(abi.encode(newWallet));

        vm.startPrank(admin);
        nexaAuthority.addKeyToIdentity(userA, newWalletKey, 1, 1); // purpose=1 (management), type=1 (ECDSA)
        vm.stopPrank();

        vm.startPrank(assetOwner);
        vm.expectRevert();
        INexaAsset(asset).recoveryAddress(user99, newWallet, userAOnchainId);
        vm.stopPrank();


        // Step 4: Perform recovery
        vm.startPrank(assetOwner);
        bool success = INexaAsset(asset).recoveryAddress(userA, newWallet, userAOnchainId);
        vm.stopPrank();

        // Verify results
        assertTrue(success);
        assertEq(INexaAsset(asset).balanceOf(userA), 0);
        assertEq(INexaAsset(asset).balanceOf(newWallet), userCreatedOrderAmount);

        // Verify old wallet identity was deleted and new wallet is registered
        assertFalse(nexaAuthority.contains(userA));
        assertTrue(nexaAuthority.contains(newWallet));
    }

    function testIdentityRegistryViewFunction() public {
        (address asset,,) = _deploySPVAndAsset();

        // identityRegistry() should return same as getIdentityRegistry()
        assertTrue(address(INexaAsset(asset).identityRegistry())!= address(0));
    }

    function testComplianceViewFunction() public {
        (address asset,,) = _deploySPVAndAsset();

        // compliance() should return same as getCompliance()
        assertTrue(address(INexaAsset(asset).compliance())!= address(0));
    }


    //////////////////////////////////////////////////////////////////////////////////////////
    // ============================================================
    // NEXA_ASSET.SOL - Missing Branch Coverage Tests
    // ============================================================

    // Test _createTransferRecord: amount < 1e18 should revert
    function testCreateTransferRecordRevertsOnSmallAmount() public {
        (address asset,, address orderMngr) = _deploySPVAndAsset();
        
        // Create order with less than 1 token (should revert in _createTransferRecord)
        vm.startPrank(relayer);
        vm.expectRevert();
        INexaOrderManager(orderMngr).createOrder(userA, 0.5e18);
        vm.stopPrank();
    }

    // Test _validateAndConsume: amount < 1e18 branch
    function testValidateAndConsumeRevertsOnSmallTransfer() public {
        (address asset,, address orderMngr) = _deploySPVAndAsset();
        
        vm.startPrank(relayer);
        uint256 amount = 10e18;
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, amount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();
        
        vm.warp(block.timestamp + lockUpDuration);
        
        // Try to transfer less than 1e18 - hits InvalidAmount branch
        vm.startPrank(userA);
        vm.expectRevert();
        INexaAsset(asset).transfer(userB, 0.5e18);
        vm.stopPrank();
    }

    // Test _validateAndConsume: fully used tokens are skipped (fullyUsedTokens == true)
    function testValidateConsumeSkipsFullyUsedRecords() public {
        (address asset,, address orderMngr) = _deploySPVAndAsset();
        
        vm.startPrank(relayer);
        uint256 amount = 10e18;
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, amount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();
        
        // Make a second order
        vm.startPrank(relayer);
        (uint256 orderId2) = INexaOrderManager(orderMngr).createOrder(userA, amount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId2);
        vm.stopPrank();
        
        vm.warp(block.timestamp + lockUpDuration);
        
        // Fully consume first record
        vm.startPrank(userA);
        INexaAsset(asset).transfer(userB, amount);
        vm.stopPrank();
        
        // Now consume second record - first record is fullyUsedTokens=true, should be skipped
        vm.startPrank(userA);
        INexaAsset(asset).transfer(userB, amount);
        vm.stopPrank();
        
        assertEq(INexaAsset(asset).balanceOf(userA), 0);
    }

    // Test _validateAndConsume: locked transfer still in lockup period is skipped
    // then insufficient unlocked balance reverts
    function testValidateConsumeInsufficientUnlockedBalanceReverts() public {
        (address asset,, address orderMngr) = _deploySPVAndAsset();
        
        vm.startPrank(relayer);
        uint256 amount = 10e18;
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, amount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();
        
        vm.warp(block.timestamp + lockUpDuration);
        
        // Partially consume
        vm.startPrank(userA);
        INexaAsset(asset).transfer(userB, 5e18);
        vm.stopPrank();
        
        // Try to transfer more than remaining unlocked - hits InsufficientUnclockedBalance
        vm.startPrank(userA);
        vm.expectRevert();
        INexaAsset(asset).transfer(userB, 6e18);
        vm.stopPrank();
    }

    // Test forceUnlock with zero investor address reverts
    function testForceUnlockRevertsOnZeroInvestorAddress() public {
        (address asset,, address orderMngr) = _deploySPVAndAsset();
        
        vm.startPrank(relayer);
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, 10e18);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();
        
        vm.startPrank(assetOwner);
        // transferId=999 doesn't exist, investor in record is address(0)
        vm.expectRevert();
        INexaAsset(asset).forceUnlock(10e18, block.timestamp, 10e18, false, userA, 999);
        vm.stopPrank();
    }

    // Test _beforeTokenTransfer: sender not verified after identity check
    function testTransferRevertsWhenSenderNotVerified() public {
        (address asset,, address orderMngr) = _deploySPVAndAsset();
        
        vm.startPrank(relayer);
        uint256 amount = 10e18;
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, amount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();
        
        // Remove userA's identity from registry
        vm.startPrank(admin);
        nexaAuthority.deleteIdentityFromIdentityRegistry(userA);
        vm.stopPrank();
        
        vm.warp(block.timestamp + lockUpDuration);
        
        vm.startPrank(userA);
        vm.expectRevert();
        INexaAsset(asset).transfer(userB, amount);
        vm.stopPrank();
    }

    // Test _beforeTokenTransfer: recipient not verified reverts
    function testTransferRevertsWhenRecipientNotVerified() public {
        (address asset,, address orderMngr) = _deploySPVAndAsset();
        
        vm.startPrank(relayer);
        uint256 amount = 10e18;
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, amount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();
        
        vm.warp(block.timestamp + lockUpDuration);
        
        address unverifiedUser = makeAddr("UNVERIFIED");
        
        vm.startPrank(userA);
        vm.expectRevert();
        INexaAsset(asset).transfer(unverifiedUser, amount);
        vm.stopPrank();
    }

    // ============================================================
    // NEXA_TOKEN.SOL - Missing Branch Coverage Tests
    // ============================================================

    // Test recoveryAddress: new wallet key not present in onchainID - InvalidKey
    function testRecoveryAddressRevertsOnInvalidKey() public {
        (address asset,, address orderMngr) = _deploySPVAndAsset();
        
        vm.startPrank(relayer);
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, 1e20);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();
        
        address newWallet = makeAddr("NEW_WALLET_NO_KEY");
        // Don't add newWallet as a key - should revert with InvalidKey
        vm.startPrank(assetOwner);
        vm.expectRevert();
        INexaAsset(asset).recoveryAddress(userA, newWallet, userAOnchainId);
        vm.stopPrank();
    }

    // Test recoveryAddress: frozen tokens are transferred to new wallet
    function testRecoveryAddressWithFrozenTokens() public {
        (address asset,, address orderMngr) = _deploySPVAndAsset();
        
        vm.startPrank(relayer);
        uint256 amount = 1e20;
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, amount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();
        
        // Freeze some tokens
        vm.startPrank(assetOwner);
        INexaAsset(asset).freezePartialTokens(userA, amount / 2);
        vm.stopPrank();
        
        address newWallet = makeAddr("RECOVERY_WALLET_FROZEN");
        bytes32 newWalletKey = keccak256(abi.encode(newWallet));
        
        vm.startPrank(admin);
        nexaAuthority.addKeyToIdentity(userA, newWalletKey, 1, 1);
        vm.stopPrank();
        
        vm.startPrank(assetOwner);
        INexaAsset(asset).recoveryAddress(userA, newWallet, userAOnchainId);
        vm.stopPrank();
        
        assertEq(INexaAsset(asset).balanceOf(newWallet), amount);
        assertEq(INexaAsset(asset).getFrozenTokens(newWallet), amount / 2);
    }

    // Test recoveryAddress: frozen address status is transferred to new wallet
    function testRecoveryAddressWithFrozenAddress() public {
        (address asset,, address orderMngr) = _deploySPVAndAsset();
        
        vm.startPrank(relayer);
        uint256 amount = 1e20;
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, amount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();
        
        // Freeze the address entirely
        vm.startPrank(assetOwner);
        INexaAsset(asset).setAddressFrozen(userA, true);
        vm.stopPrank();
        
        address newWallet = makeAddr("RECOVERY_WALLET_FROZEN_ADDR");
        bytes32 newWalletKey = keccak256(abi.encode(newWallet));
        
        vm.startPrank(admin);
        nexaAuthority.addKeyToIdentity(userA, newWalletKey, 1, 1);
        vm.stopPrank();
        
        vm.startPrank(assetOwner);
        INexaAsset(asset).recoveryAddress(userA, newWallet, userAOnchainId);
        vm.stopPrank();
        
        assertEq(INexaAsset(asset).balanceOf(newWallet), amount);
        assertTrue(INexaAsset(asset).isFrozen(newWallet));
    }

    // Test transfer: from address frozen
    function testTransferRevertsWhenFromFrozen() public {
        (address asset,, address orderMngr) = _deploySPVAndAsset();
        
        vm.startPrank(relayer);
        uint256 amount = 1e20;
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, amount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();
        
        vm.startPrank(assetOwner);
        INexaAsset(asset).setAddressFrozen(userA, true);
        vm.stopPrank();
        
        vm.warp(block.timestamp + lockUpDuration);
        
        vm.startPrank(userA);
        vm.expectRevert("wallet is frozen");
        INexaAsset(asset).transfer(userB, amount);
        vm.stopPrank();
    }

    // Test transferFrom: to address frozen
    function testTransferFromRevertsWhenToFrozen() public {
        (address asset,, address orderMngr) = _deploySPVAndAsset();
        
        vm.startPrank(relayer);
        uint256 amount = 1e20;
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, amount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();
        
        vm.startPrank(assetOwner);
        INexaAsset(asset).setAddressFrozen(userB, true);
        vm.stopPrank();
        
        vm.warp(block.timestamp + lockUpDuration);
        
        vm.startPrank(userA);
        INexaAsset(asset).approve(userC, amount);
        vm.stopPrank();
        
        vm.startPrank(userC);
        vm.expectRevert("wallet is frozen");
        INexaAsset(asset).transferFrom(userA, userB, amount);
        vm.stopPrank();
    }

    // Test transferFrom: InsufficientBalance (amount > available unfrozen)
    function testTransferFromRevertsInsufficientBalance() public {
        (address asset,, address orderMngr) = _deploySPVAndAsset();
        
        vm.startPrank(relayer);
        uint256 amount = 1e20;
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, amount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();
        
        // Freeze half
        vm.startPrank(assetOwner);
        INexaAsset(asset).freezePartialTokens(userA, amount / 2);
        vm.stopPrank();
        
        vm.warp(block.timestamp + lockUpDuration);
        
        // Approve full amount but only half is unfrozen
        vm.startPrank(userA);
        INexaAsset(asset).approve(userC, amount);
        vm.stopPrank();
        
        vm.startPrank(userC);
        vm.expectRevert();
        INexaAsset(asset).transferFrom(userA, userB, amount);
        vm.stopPrank();
    }

    // Test _transfer: from == address(0) revert
    function testInternalTransferRevertsZeroFrom() public {
        // This is covered by mint flow, but we can test via a compliance module
        // that triggers _transfer with address(0) - typically not directly testable
        // Instead test _burn path with zero address guard via trying to burn address(0)
        (address asset,,) = _deploySPVAndAsset();
        
        vm.startPrank(assetOwner);
        vm.expectRevert();
        INexaAsset(asset).burn(address(0), 1e18);
        vm.stopPrank();
    }

    // Test decreaseAllowance below zero reverts
    function testDecreaseAllowanceBelowZeroReverts() public {
        (address asset,, address orderMngr) = _deploySPVAndAsset();
        
        vm.startPrank(relayer);
        uint256 amount = 1e20;
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, amount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();
        
        vm.startPrank(userA);
        INexaAsset(asset).approve(userB, amount / 2);
        // Try to decrease by more than current allowance
        vm.expectRevert();
        INexaAsset(asset).decreaseAllowance(userB, amount);
        vm.stopPrank();
    }

    // Test forcedTransfer: InsufficientBalance
    function testForcedTransferRevertsInsufficientBalance() public {
        (address asset,,) = _deploySPVAndAsset();
        
        vm.startPrank(assetOwner);
        vm.expectRevert();
        INexaAsset(asset).forcedTransfer(userA, userB, 1e20);
        vm.stopPrank();
    }

    // Test forcedTransfer: recipient not verified
    function testForcedTransferRevertsRecipientNotVerified() public {
        (address asset,, address orderMngr) = _deploySPVAndAsset();
        
        vm.startPrank(relayer);
        uint256 amount = 1e20;
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, amount);
        vm.stopPrank();
        vm.startPrank(relayer);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();
        
        address unverified = makeAddr("UNVERIFIED_FORCED");
        
        vm.startPrank(assetOwner);
        vm.expectRevert();
        INexaAsset(asset).forcedTransfer(userA, unverified, amount);
        vm.stopPrank();
    }

    // Test mint: recipient not verified
    function testMintRevertsRecipientNotVerified() public {
        (address asset,,) = _deploySPVAndAsset();
        
        address unverified = makeAddr("UNVERIFIED_MINT");
        
        vm.startPrank(assetOwner);
        vm.expectRevert();
        INexaAsset(asset).mint(unverified, 1e20);
        vm.stopPrank();
    }


    // Test setCompliance: previous compliance unbind called when changing compliance
    function testSetComplianceUnbindsPreviousCompliance() public {
        (address asset,,) = _deploySPVAndAsset();
        
        address oldCompliance = address(INexaAsset(asset).compliance());
        assertTrue(oldCompliance != address(0));
        
        address newCompliance = address(new ModularCompliance());
        
        vm.startPrank(assetOwner);
        INexaAsset(asset).setCompliance(newCompliance);
        vm.stopPrank();
        
        assertEq(address(INexaAsset(asset).compliance()), newCompliance);
    }

    // Test approve: whenNotPaused - revert when paused
    function testApproveRevertsWhenPaused() public {
        (address asset,,) = _deploySPVAndAsset();
        
        vm.startPrank(assetOwner);
        INexaAsset(asset).pause();
        vm.stopPrank();
        
        vm.startPrank(userA);
        vm.expectRevert("Pausable: paused");
        INexaAsset(asset).approve(userB, 1e20);
        vm.stopPrank();
    }

    // Test increaseAllowance: whenNotPaused - revert when paused
    function testIncreaseAllowanceRevertsWhenPaused() public {
        (address asset,,) = _deploySPVAndAsset();
        
        vm.startPrank(assetOwner);
        INexaAsset(asset).pause();
        vm.stopPrank();
        
        vm.startPrank(userA);
        vm.expectRevert("Pausable: paused");
        INexaAsset(asset).increaseAllowance(userB, 1e20);
        vm.stopPrank();
    }

    // Test decreaseAllowance: whenNotPaused - revert when paused
    function testDecreaseAllowanceRevertsWhenPaused() public {
        (address asset,,) = _deploySPVAndAsset();
        
        vm.startPrank(assetOwner);
        INexaAsset(asset).pause();
        vm.stopPrank();
        
        vm.startPrank(userA);
        vm.expectRevert("Pausable: paused");
        INexaAsset(asset).decreaseAllowance(userB, 1e20);
        vm.stopPrank();
    }

    // Test batchForcedTransfer: amounts array mismatch (from.length != amounts.length)
    function testBatchForcedTransferRevertsLengthMismatch() public {
        (address asset,,) = _deploySPVAndAsset();
        
        address[] memory froms = new address[](2);
        froms[0] = userA;
        froms[1] = userB;
        
        address[] memory tos = new address[](2);
        tos[0] = userC;
        tos[1] = userD;
        
        uint256[] memory amounts = new uint256[](1);
        amounts[0] = 1e20;
        
        vm.startPrank(assetOwner);
        vm.expectRevert();
        INexaAsset(asset).batchForcedTransfer(froms, tos, amounts);
        vm.stopPrank();
    }

    /////////////////////////////////////////////////////////////////////////////////////

    // Branch: recoveryAddress() - frozenTokens == 0 (false branch of `if (frozenTokens > 0)`)
    // Your existing testRecoveryAddressWithFrozenTokens only covers TRUE branch
    // Need to explicitly cover FALSE branch with assertion
    function testRecoveryAddressNoFrozenTokensBranch() public {
        (address asset,, address orderMngr) = _deploySPVAndAsset();

        vm.startPrank(relayer);
        uint256 amount = 1e20;
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, amount);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        // Confirm zero frozen tokens - this hits the FALSE branch of `if (frozenTokens > 0)`
        assertEq(INexaAsset(asset).getFrozenTokens(userA), 0);

        address newWallet = makeAddr("RECOVERY_NO_FROZEN");
        bytes32 key = keccak256(abi.encode(newWallet));
        vm.startPrank(admin);
        nexaAuthority.addKeyToIdentity(userA, key, 1, 1);
        vm.stopPrank();

        vm.startPrank(assetOwner);
        bool success = INexaAsset(asset).recoveryAddress(userA, newWallet, userAOnchainId);
        vm.stopPrank();

        assertTrue(success);
        // New wallet must NOT have any frozen tokens (false branch taken - freezePartialTokens not called)
        assertEq(INexaAsset(asset).getFrozenTokens(newWallet), 0);
        assertEq(INexaAsset(asset).balanceOf(newWallet), amount);
    }

    // Branch: recoveryAddress() - _frozen[_lostWallet] == false (false branch of `if (_frozen[_lostWallet])`)
    // Need to explicitly hit and verify false branch
    function testRecoveryAddressNotFrozenAddressBranch() public {
        (address asset,, address orderMngr) = _deploySPVAndAsset();

        vm.startPrank(relayer);
        uint256 amount = 1e20;
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, amount);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        // Explicitly confirm NOT frozen - hits false branch of `if (_frozen[_lostWallet])`
        assertFalse(INexaAsset(asset).isFrozen(userA));

        address newWallet = makeAddr("RECOVERY_ADDR_NOT_FROZEN");
        bytes32 key = keccak256(abi.encode(newWallet));
        vm.startPrank(admin);
        nexaAuthority.addKeyToIdentity(userA, key, 1, 1);
        vm.stopPrank();

        vm.startPrank(assetOwner);
        INexaAsset(asset).recoveryAddress(userA, newWallet, userAOnchainId);
        vm.stopPrank();

        // setAddressFrozen was NOT called on newWallet (false branch)
        assertFalse(INexaAsset(asset).isFrozen(newWallet));
    }

    // Branch: _approve() - _owner == address(0) revert (ZeroAddress)
    // Hit via transferFrom reducing allowance on zero address owner - use direct internal path
    // Best approach: call approve from zero address via vm.prank
    function testApproveRevertsZeroOwnerAddress() public {
        (address asset,,) = _deploySPVAndAsset();

        vm.prank(address(0));
        vm.expectRevert();
        INexaAsset(asset).approve(userB, 1e20);
    }

    // Branch: _approve() - _spender == address(0) revert (ZeroAddress)
    function testApproveRevertsZeroSpenderAddress() public {
        (address asset,,) = _deploySPVAndAsset();

        vm.startPrank(userA);
        vm.expectRevert();
        INexaAsset(asset).approve(address(0), 1e20);
        vm.stopPrank();
    }

    // Branch: _transfer() - _to == address(0) revert (ZeroAddress)  
    // Hit by calling transfer to zero address
    function testTransferRevertsZeroToAddress() public {
        (address asset,, address orderMngr) = _deploySPVAndAsset();

        vm.startPrank(relayer);
        uint256 amount = 1e20;
        (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, amount);
        INexaOrderManager(orderMngr).completeOrder(orderId);
        vm.stopPrank();

        vm.warp(block.timestamp + lockUpDuration);

        vm.startPrank(userA);
        vm.expectRevert();
        INexaAsset(asset).transfer(address(0), amount);
        vm.stopPrank();
    }

    // Branch: _mint() - _userAddress == address(0) revert (ZeroAddress)
    function testMintRevertsZeroAddress() public {
        (address asset,,) = _deploySPVAndAsset();

        vm.startPrank(assetOwner);
        vm.expectRevert();
        INexaAsset(asset).mint(address(0), 1e20);
        vm.stopPrank();
    }

    // Branch: _burn() - _userAddress == address(0) revert (ZeroAddress)
    function testBurnRevertsZeroUserAddress() public {
    (address asset,,) = _deploySPVAndAsset();

    vm.startPrank(assetOwner);
    vm.expectRevert();
    INexaAsset(asset).burn(address(0), 1e18);
    vm.stopPrank();
}

// Branch: _burn() - balance < _amount (TransferAmountExceedsBalance internal check)
// Different from InsufficientBalance - this is the raw _balances check inside _burn
function testBurnRevertsWhenAmountExceedsRawBalance() public {
    (address asset,, address orderMngr) = _deploySPVAndAsset();

    vm.startPrank(relayer);
    uint256 amount = 5e19; // 50 tokens
    (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, amount);
    INexaOrderManager(orderMngr).completeOrder(orderId);
    vm.stopPrank();

    assertEq(INexaAsset(asset).balanceOf(userA), amount);

    vm.startPrank(assetOwner);
    vm.expectRevert(); // InsufficientBalance then TransferAmountExceedsBalance
    INexaAsset(asset).burn(userA, amount + 1e18);
    vm.stopPrank();
}



// Branch: forcedTransfer() - _amount <= freeBalance path (no token unfreezing)
// Explicitly verify frozen tokens unchanged when transfer is within free balance
function testForcedTransferWithinFreeBalanceNoUnfreeze() public {
    (address asset,, address orderMngr) = _deploySPVAndAsset();

    vm.startPrank(relayer);
    uint256 amount = 1e20;
    (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, amount);
    INexaOrderManager(orderMngr).completeOrder(orderId);
    vm.stopPrank();

    vm.startPrank(assetOwner);
    // Freeze only 20% - free balance = 80%
    INexaAsset(asset).freezePartialTokens(userA, 2e19);
    // Transfer only 50% - well within free balance of 80%
    INexaAsset(asset).forcedTransfer(userA, userB, 5e19);
    vm.stopPrank();

    assertEq(INexaAsset(asset).balanceOf(userB), 5e19);
    // Frozen tokens must be UNCHANGED - the else branch was taken (no unfreeze)
    assertEq(INexaAsset(asset).getFrozenTokens(userA), 2e19);
}

// Branch: forcedTransfer() - _amount > freeBalance (tokensToUnfreeze path)
// Explicitly verify frozen tokens REDUCED when forced transfer exceeds free balance
function testForcedTransferExceedsFreeBalanceUnfreezesTokens() public {
    (address asset,, address orderMngr) = _deploySPVAndAsset();

    vm.startPrank(relayer);
    uint256 amount = 1e20;
    (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, amount);
    INexaOrderManager(orderMngr).completeOrder(orderId);
    vm.stopPrank();

    vm.startPrank(assetOwner);
    // Freeze 70% - free balance = 30%
    INexaAsset(asset).freezePartialTokens(userA, 7e19);
    assertEq(INexaAsset(asset).getFrozenTokens(userA), 7e19);

    // Force transfer 80% - exceeds free balance of 30%, must unfreeze 50%
    INexaAsset(asset).forcedTransfer(userA, userB, 8e19);
    vm.stopPrank();

    assertEq(INexaAsset(asset).balanceOf(userB), 8e19);
    // Frozen tokens = 7e19 - (8e19 - 3e19) = 7e19 - 5e19 = 2e19
    assertEq(INexaAsset(asset).getFrozenTokens(userA), 2e19);
}

// Branch: burn() - _amount <= freeBalance (no unfreeze path in burn)
function testBurnWithinFreeBalanceDoesNotUnfreeze() public {
    (address asset,, address orderMngr) = _deploySPVAndAsset();

    vm.startPrank(relayer);
    uint256 amount = 1e20;
    (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA, amount);
    INexaOrderManager(orderMngr).completeOrder(orderId);
    vm.stopPrank();

    vm.startPrank(assetOwner);
    INexaAsset(asset).freezePartialTokens(userA, 3e19); // freeze 30%
    // Burn only 20% - within free balance of 70%, no unfreeze needed
    INexaAsset(asset).burn(userA, 2e19);
    vm.stopPrank();

    // Frozen tokens must remain 30% (unfreeze branch NOT taken)
    assertEq(INexaAsset(asset).getFrozenTokens(userA), 3e19);
    assertEq(INexaAsset(asset).balanceOf(userA), 8e19);
}


}

