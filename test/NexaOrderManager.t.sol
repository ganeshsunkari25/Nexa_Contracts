// //SPDX-License-Identifier:MIT
// pragma solidity =0.8.17;

// import {Test} from "forge-std/Test.sol";
// import {console} from "forge-std/console.sol";
// import {OwnmaliAssetFactory} from "../../src/contracts/Ownmali_Asset_Factory.sol";
// import {OwnmaliRegistry} from "../../src/contracts/Ownmali_Registry.sol";
// import {OwnmaliAsset} from "../../src/contracts/Ownmali_Asset.sol";
// import {OwnmaliAssetManager} from "../../src/contracts/Ownmali_AssetManager.sol";
// import {OwnmaliOrderManager} from "../../src/contracts/Ownmali_OrderManager.sol";
// import {OwnmaliSPV} from "../../src/contracts/Ownmali_SPV.sol";
// import {OwnmaliSPVFactory} from "../../src/contracts/Ownmali_SPV_Factory.sol";
// import {ERC1967Proxy} from "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";
// import {Ownmali_Authority} from "../../src/contracts/Ownmali_Authority.sol";
// import {MockModule} from "../../Mocks/MockModular.sol";
// import {IClaimIssuer} from "@onchain-id/solidity/contracts/interface/IClaimIssuer.sol";
// import {IIdentity} from "@onchain-id/solidity/contracts/interface/IIdentity.sol";

// contract DeployContracts is Test {
//     OwnmaliAssetFactory public ownmaliAssetFactory;
//     OwnmaliRegistry public registry;
//     OwnmaliAsset public ownmaliAsset;
//     OwnmaliAssetManager public ownmaliAssetManager;
//     OwnmaliOrderManager public ownmaliOrderManager;
//     OwnmaliSPV public ownmaliSPV;
//     OwnmaliSPVFactory public ownmaliSPVFactory;
//     Ownmali_Authority public ownmaliAuthority;

//     MockModule public mockModule;

//     address admin;
//     uint256 adminPrivateKey;
//     address public assetOwner = makeAddr("ASSET_OWNER");
//     address public user = makeAddr("USER");
//     address public ledger = makeAddr("LEDGER");
//     address public unauthorized = makeAddr("UNAUTHORIZED");
//      address public relayer = makeAddr("RELAYER");

//     uint256 public lockUpDuration = 11 days;

//     string public constant SPV_ID = "SPV_001";
//     bytes32 public SPV_ID_HASH = keccak256(bytes(SPV_ID));
//     string public constant SPV_NAME = "Test SPV";
//     bytes32 public constant SPV_META_CID = keccak256("SPV_META_CID");

//     string public constant ASSET_ID = "asset_001";
//     string public constant ASSET_NAME = "Test Real Estate";
//     string public constant ASSET_SYMBOL = "TRE";
//     string public constant COUNTRY = "IN";
//     uint8 public constant DECIMALS = 18;
//     uint256 public constant MAX_SUPPLY = 1000000 * 10 ** 18;
//     bytes32 public constant ASSET_META_CID = keccak256("QmTest");
//     uint256 public constant CLAIMTOPICFORKYC = 1;

//     event AssetSuiteDeployed(
//         bytes32 indexed spvIdHash,
//         bytes32 indexed assetId,
//         address indexed asset,
//         address assetManager,
//         address orderManager
//     );

//     function setUp() public {
//         (address _admin, uint256 _adminPrivateKey) = makeAddrAndKey("ADMIN");
//         admin = _admin;
//         adminPrivateKey = _adminPrivateKey;
//         vm.startPrank(admin);

//         ownmaliAuthority = new Ownmali_Authority();
//         ownmaliAuthority.initialize(admin);
//         assertEq(ownmaliAuthority.owner(), admin);

//         //Deploy Implementation Contracts
//         ownmaliAsset = new OwnmaliAsset(); //implementation contract
//         ownmaliAssetManager = new OwnmaliAssetManager(); //implementation contract
//         ownmaliOrderManager = new OwnmaliOrderManager(); //implementation contract
//         ownmaliSPV = new OwnmaliSPV(); //implementation contract

//         //Deploy Registry
//         registry = new OwnmaliRegistry();

//         //Deploy Factories
//         ownmaliSPVFactory = new OwnmaliSPVFactory();
//         ownmaliAssetFactory = new OwnmaliAssetFactory();

//         //Initialize Factories
//         ownmaliSPVFactory.initialize(address(registry), address(ownmaliSPV), admin);
//         ownmaliAssetFactory.initialize(
//             address(registry),
//             address(ownmaliAsset),
//             address(ownmaliAssetManager),
//             address(ownmaliOrderManager),
//             admin,
//             address(ownmaliAuthority)
//         );

//         //Initialize Registry
//         registry.initialize(address(ownmaliSPVFactory), address(ownmaliAssetFactory));

//         ownmaliAuthority.addAgent(address(ownmaliAssetFactory));

//         //Add relayer
//         ownmaliAssetFactory.addRelayer(address(admin));
//         ownmaliAssetFactory.addRelayer(address(relayer));

//         //Get ClaimIssuer and management key
//         IClaimIssuer claimIssuer = IClaimIssuer(ownmaliAuthority.getClaimIssuerInAuthority());
//         ownmaliAuthority.addKeyToClaimIssuer(
//             keccak256(abi.encode(admin)),
//             3, // CLAIM key
//             1
//         );

//         bytes32[] memory managementKey = new bytes32[](2);
//         managementKey[0] = keccak256(abi.encode(address(claimIssuer)));
//         managementKey[1] = keccak256(abi.encode(address(ownmaliAuthority)));

//         //creating userOnchaind
//         address userOnchainId =
//             ownmaliAuthority.createUserIdentityWithIssuerAsManagerInIdFactory(user, "salt1", managementKey);

//         //add TrustedIssuer in ownmaliAuthority
//         //claimTopics
//         uint256[] memory claimTopics = new uint256[](1);
//         claimTopics[0] = CLAIMTOPICFORKYC;

//         ownmaliAuthority.addTrustedIssuerToTrustedIssuersRegistry(claimIssuer, claimTopics);

//         //addClaimTopic
//         ownmaliAuthority.addClaimTopicToClaimTopicsRegistry(CLAIMTOPICFORKYC);

//         ownmaliAuthority.registerIdentityToIdentityRegistry(user, 404);

//         //creating claim data
//         bytes memory data = abi.encode("kyc-pass");

//         //for userA
//         bytes32 dataHashForUserAOnchainId = keccak256(abi.encode(userOnchainId, CLAIMTOPICFORKYC, data));
//         bytes32 ethHashForUserA =
//             keccak256(abi.encodePacked("\x19Ethereum Signed Message:\n32", dataHashForUserAOnchainId));

//         (uint8 v1, bytes32 r1, bytes32 s1) = vm.sign(adminPrivateKey, ethHashForUserA);
//         bytes memory signatureForUser = abi.encodePacked(r1, s1, v1);

//         ownmaliAuthority.issueClaimToIdentity(
//             user, CLAIMTOPICFORKYC, 1, signatureForUser, data, "https://example.com/kyc"
//         );

//         vm.stopPrank();
//     }

//     function testDeployedOrderManagerCannotBeInitializedAgain() public {
//         vm.startPrank(admin);

//         address spv = ownmaliSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);

//         OwnmaliAssetFactory.DeployAssetParams memory params = OwnmaliAssetFactory.DeployAssetParams({
//             spvId: SPV_ID,
//             assetId: ASSET_ID,
//             name: ASSET_NAME,
//             symbol: ASSET_SYMBOL,
//             decimals: DECIMALS,
//             totalSupply: MAX_SUPPLY,
//             metaCID: ASSET_META_CID,
//             spv: address(spv),
//             assetOwner: assetOwner,
//             lockUpDuration: lockUpDuration
//         });

//         (address asset,,) = ownmaliAssetFactory.deployAsset(params);
//         address deployedOrderManager = ownmaliAssetFactory.orderManagerOf(address(asset));

//         vm.expectRevert();
//         OwnmaliOrderManager(deployedOrderManager)
//             .initialize(
//                 address(ownmaliAsset),
//                 address(ownmaliAssetManager),
//                 address(admin),
//                 address(admin),
//                 address(ownmaliAssetFactory)
//             );
//         vm.stopPrank();
//     }

//     function testCreateOrder() public {
//         vm.startPrank(admin);

//         address spv = ownmaliSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);

//         OwnmaliAssetFactory.DeployAssetParams memory params = OwnmaliAssetFactory.DeployAssetParams({
//             spvId: SPV_ID,
//             assetId: ASSET_ID,
//             name: ASSET_NAME,
//             symbol: ASSET_SYMBOL,
//             decimals: DECIMALS,
//             totalSupply: MAX_SUPPLY,
//             metaCID: ASSET_META_CID,
//             spv: address(spv),
//             assetOwner: assetOwner,
//             lockUpDuration: lockUpDuration
//         });

//         (address asset,,) = ownmaliAssetFactory.deployAsset(params);
//         address deployedOrderManager = ownmaliAssetFactory.orderManagerOf(address(asset));
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         uint256 orderId = OwnmaliOrderManager(deployedOrderManager).createOrder(user,1e18);

//         OwnmaliOrderManager.PurchaseOrder memory order =
//             OwnmaliOrderManager(deployedOrderManager).getPurchasedOrder(orderId);
//         assertEq(order.investor, user);
//         assertEq(order.amount, 1e18);
//         assertEq(uint256(order.status), 0); // Pending

//         vm.stopPrank();
//     }

//     function testCancelOrder() public {
//         vm.startPrank(admin);

//         address spv = ownmaliSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);

//         OwnmaliAssetFactory.DeployAssetParams memory params = OwnmaliAssetFactory.DeployAssetParams({
//             spvId: SPV_ID,
//             assetId: ASSET_ID,
//             name: ASSET_NAME,
//             symbol: ASSET_SYMBOL,
//             decimals: DECIMALS,
//             totalSupply: MAX_SUPPLY,
//             metaCID: ASSET_META_CID,
//             spv: address(spv),
//             assetOwner: assetOwner,
//             lockUpDuration: lockUpDuration
//         });

//         (address asset,,) = ownmaliAssetFactory.deployAsset(params);
//         address deployedOrderManager = ownmaliAssetFactory.orderManagerOf(address(asset));
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         uint256 orderId = OwnmaliOrderManager(deployedOrderManager).createOrder(user,1e18);
//         vm.stopPrank();

//         vm.startPrank(user);
//         OwnmaliOrderManager(deployedOrderManager).cancelOrder(orderId);
//         vm.stopPrank();

//         vm.startPrank(admin);
//         OwnmaliOrderManager.PurchaseOrder memory order =
//             OwnmaliOrderManager(deployedOrderManager).getPurchasedOrder(orderId);
//         assertEq(order.investor, user);
//         assertEq(order.amount, 1e18);
//         assertEq(uint256(order.status), 2); // Cancelled
//         vm.stopPrank();
//     }

//     function testOnlyTheInvestorCanCancelOrder() public {
//         vm.startPrank(admin);

//         address spv = ownmaliSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);

//         OwnmaliAssetFactory.DeployAssetParams memory params = OwnmaliAssetFactory.DeployAssetParams({
//             spvId: SPV_ID,
//             assetId: ASSET_ID,
//             name: ASSET_NAME,
//             symbol: ASSET_SYMBOL,
//             decimals: DECIMALS,
//             totalSupply: MAX_SUPPLY,
//             metaCID: ASSET_META_CID,
//             spv: address(spv),
//             assetOwner: assetOwner,
//             lockUpDuration: lockUpDuration
//         });

//         (address asset,,) = ownmaliAssetFactory.deployAsset(params);
//         address deployedOrderManager = ownmaliAssetFactory.orderManagerOf(address(asset));
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         uint256 orderId = OwnmaliOrderManager(deployedOrderManager).createOrder(user,1e18);
//         vm.stopPrank();

//         vm.startPrank(unauthorized);
//         vm.expectRevert();
//         OwnmaliOrderManager(deployedOrderManager).cancelOrder(orderId);
//         vm.stopPrank();
//     }

//     function testCompleteOrder() public {
//         vm.startPrank(admin);

//         address spv = ownmaliSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);

//         OwnmaliAssetFactory.DeployAssetParams memory params = OwnmaliAssetFactory.DeployAssetParams({
//             spvId: SPV_ID,
//             assetId: ASSET_ID,
//             name: ASSET_NAME,
//             symbol: ASSET_SYMBOL,
//             decimals: DECIMALS,
//             totalSupply: MAX_SUPPLY,
//             metaCID: ASSET_META_CID,
//             spv: address(spv),
//             assetOwner: assetOwner,
//             lockUpDuration: lockUpDuration
//         });

//         (address asset, address assetManager, address orderManager) = ownmaliAssetFactory.deployAsset(params);
//         address deployedOrderManager = ownmaliAssetFactory.orderManagerOf(address(asset));
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         uint256 orderId = OwnmaliOrderManager(deployedOrderManager).createOrder(user,1e18);
//         vm.stopPrank();

//         vm.startPrank(admin);
//         OwnmaliOrderManager(deployedOrderManager).completeOrder(orderId);
//         vm.stopPrank();

//         vm.startPrank(admin);
//         OwnmaliOrderManager.PurchaseOrder memory order =
//             OwnmaliOrderManager(deployedOrderManager).getPurchasedOrder(orderId);
//         assertEq(order.investor, user);
//         assertEq(order.amount, 1e18);
//         assertEq(uint256(order.status), 1); // Completed
//         vm.stopPrank();

//         //check if the user has the tokens
//         uint256 investorBalance = OwnmaliAsset(address(asset)).balanceOf(user);
//         assertEq(investorBalance, 1e18);

//         //check if the asset manager has the tokens
//         uint256 assetManagerBalance = OwnmaliAsset(address(asset)).balanceOf(assetManager);
//         assertEq(assetManagerBalance, MAX_SUPPLY - 1e18);
//     }

//     function testOnlyRelayerCanCompleteOrder() public {
//         vm.startPrank(admin);

//         address spv = ownmaliSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);

//         OwnmaliAssetFactory.DeployAssetParams memory params = OwnmaliAssetFactory.DeployAssetParams({
//             spvId: SPV_ID,
//             assetId: ASSET_ID,
//             name: ASSET_NAME,
//             symbol: ASSET_SYMBOL,
//             decimals: DECIMALS,
//             totalSupply: MAX_SUPPLY,
//             metaCID: ASSET_META_CID,
//             spv: address(spv),
//             assetOwner: assetOwner,
//             lockUpDuration: lockUpDuration
//         });

//         (address asset, address assetManager, address orderManager) = ownmaliAssetFactory.deployAsset(params);
//         address deployedOrderManager = ownmaliAssetFactory.orderManagerOf(address(asset));
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         uint256 orderId = OwnmaliOrderManager(deployedOrderManager).createOrder(user,1e18);
//         vm.stopPrank();

//         vm.startPrank(unauthorized);
//         vm.expectRevert();
//         OwnmaliOrderManager(deployedOrderManager).completeOrder(orderId);
//         vm.stopPrank();
//     }

//     function testOrdersCannotBePlacedWhenPaused() public {
//         vm.startPrank(admin);
//         address spv = ownmaliSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
//         OwnmaliAssetFactory.DeployAssetParams memory params = OwnmaliAssetFactory.DeployAssetParams({
//             spvId: SPV_ID,
//             assetId: ASSET_ID,
//             name: ASSET_NAME,
//             symbol: ASSET_SYMBOL,
//             decimals: DECIMALS,
//             totalSupply: MAX_SUPPLY,
//             metaCID: ASSET_META_CID,
//             spv: address(spv),
//             assetOwner: assetOwner,
//             lockUpDuration: lockUpDuration
//         });
//         (address asset, address assetManager, address orderManager) = ownmaliAssetFactory.deployAsset(params);
//         address deployedOrderManager = ownmaliAssetFactory.orderManagerOf(address(asset));
//         vm.stopPrank();
//         vm.startPrank(admin);
//         OwnmaliOrderManager(deployedOrderManager).pause();
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         vm.expectRevert();
//         OwnmaliOrderManager(deployedOrderManager).createOrder(user,1e18);
//         vm.stopPrank();
//     }

//     function testOrdersCannotBeCancelledWhenPaused() public {
//         vm.startPrank(admin);
//         address spv = ownmaliSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
//         OwnmaliAssetFactory.DeployAssetParams memory params = OwnmaliAssetFactory.DeployAssetParams({
//             spvId: SPV_ID,
//             assetId: ASSET_ID,
//             name: ASSET_NAME,
//             symbol: ASSET_SYMBOL,
//             decimals: DECIMALS,
//             totalSupply: MAX_SUPPLY,
//             metaCID: ASSET_META_CID,
//             spv: address(spv),
//             assetOwner: assetOwner,
//             lockUpDuration: lockUpDuration
//         });
//         (address asset, address assetManager, address orderManager) = ownmaliAssetFactory.deployAsset(params);
//         address deployedOrderManager = ownmaliAssetFactory.orderManagerOf(address(asset));
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         uint256 orderId = OwnmaliOrderManager(deployedOrderManager).createOrder(user,1e18);
//         vm.stopPrank();
//         vm.startPrank(admin);
//         OwnmaliOrderManager(deployedOrderManager).pause();
//         vm.stopPrank();
//         vm.startPrank(user);
//         vm.expectRevert();
//         OwnmaliOrderManager(deployedOrderManager).cancelOrder(orderId);
//         vm.stopPrank();
//     }

//     function testOrdersCannotBeCompletedWhenPaused() public {
//         vm.startPrank(admin);
//         address spv = ownmaliSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
//         OwnmaliAssetFactory.DeployAssetParams memory params = OwnmaliAssetFactory.DeployAssetParams({
//             spvId: SPV_ID,
//             assetId: ASSET_ID,
//             name: ASSET_NAME,
//             symbol: ASSET_SYMBOL,
//             decimals: DECIMALS,
//             totalSupply: MAX_SUPPLY,
//             metaCID: ASSET_META_CID,
//             spv: address(spv),
//             assetOwner: assetOwner,
//             lockUpDuration: lockUpDuration
//         });
//         (address asset, address assetManager, address orderManager) = ownmaliAssetFactory.deployAsset(params);
//         address deployedOrderManager = ownmaliAssetFactory.orderManagerOf(address(asset));
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         uint256 orderId = OwnmaliOrderManager(deployedOrderManager).createOrder(user,1e18);
//         vm.stopPrank();
//         vm.startPrank(admin);
//         OwnmaliOrderManager(deployedOrderManager).pause();
//         vm.stopPrank();
//         vm.startPrank(admin);
//         vm.expectRevert();
//         OwnmaliOrderManager(deployedOrderManager).completeOrder(orderId);
//         vm.stopPrank();
//     }

//     function testOrdersCannotBePausedByNonAdmin() public {
//         vm.startPrank(admin);
//         address spv = ownmaliSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
//         OwnmaliAssetFactory.DeployAssetParams memory params = OwnmaliAssetFactory.DeployAssetParams({
//             spvId: SPV_ID,
//             assetId: ASSET_ID,
//             name: ASSET_NAME,
//             symbol: ASSET_SYMBOL,
//             decimals: DECIMALS,
//             totalSupply: MAX_SUPPLY,
//             metaCID: ASSET_META_CID,
//             spv: address(spv),
//             assetOwner: assetOwner,
//             lockUpDuration: lockUpDuration
//         });
//         (address asset, address assetManager, address orderManager) = ownmaliAssetFactory.deployAsset(params);
//         address deployedOrderManager = ownmaliAssetFactory.orderManagerOf(address(asset));
//         vm.stopPrank();
//         vm.startPrank(user);
//         vm.expectRevert();
//         OwnmaliOrderManager(deployedOrderManager).pause();
//         vm.stopPrank();
//     }

//     function testOrdersCannotBeUnpausedByNonAdmin() public {
//         vm.startPrank(admin);
//         address spv = ownmaliSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
//         OwnmaliAssetFactory.DeployAssetParams memory params = OwnmaliAssetFactory.DeployAssetParams({
//             spvId: SPV_ID,
//             assetId: ASSET_ID,
//             name: ASSET_NAME,
//             symbol: ASSET_SYMBOL,
//             decimals: DECIMALS,
//             totalSupply: MAX_SUPPLY,
//             metaCID: ASSET_META_CID,
//             spv: address(spv),
//             assetOwner: assetOwner,
//             lockUpDuration: lockUpDuration
//         });
//         (address asset, address assetManager, address orderManager) = ownmaliAssetFactory.deployAsset(params);
//         address deployedOrderManager = ownmaliAssetFactory.orderManagerOf(address(asset));
//         vm.stopPrank();
//         vm.startPrank(admin);
//         OwnmaliOrderManager(deployedOrderManager).pause();
//         vm.stopPrank();
//         vm.startPrank(user);
//         vm.expectRevert();
//         OwnmaliOrderManager(deployedOrderManager).unpause();
//         vm.stopPrank();
//     }

//     function testPauseAndUnpause() public {
//         vm.startPrank(admin);
//         address spv = ownmaliSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
//         OwnmaliAssetFactory.DeployAssetParams memory params = OwnmaliAssetFactory.DeployAssetParams({
//             spvId: SPV_ID,
//             assetId: ASSET_ID,
//             name: ASSET_NAME,
//             symbol: ASSET_SYMBOL,
//             decimals: DECIMALS,
//             totalSupply: MAX_SUPPLY,
//             metaCID: ASSET_META_CID,
//             spv: address(spv),
//             assetOwner: assetOwner,
//             lockUpDuration: lockUpDuration
//         });
//         (address asset, address assetManager, address orderManager) = ownmaliAssetFactory.deployAsset(params);
//         address deployedOrderManager = ownmaliAssetFactory.orderManagerOf(address(asset));
//         vm.stopPrank();
//         vm.startPrank(admin);
//         OwnmaliOrderManager(deployedOrderManager).pause();
//         vm.stopPrank();
//         vm.startPrank(admin);
//         OwnmaliOrderManager(deployedOrderManager).unpause();
//         vm.stopPrank();
//     }

//     function testUpgradeDeployedOrderManager() public {
//         vm.startPrank(admin);
//         address spv = ownmaliSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
//         OwnmaliAssetFactory.DeployAssetParams memory params = OwnmaliAssetFactory.DeployAssetParams({
//             spvId: SPV_ID,
//             assetId: ASSET_ID,
//             name: ASSET_NAME,
//             symbol: ASSET_SYMBOL,
//             decimals: DECIMALS,
//             totalSupply: MAX_SUPPLY,
//             metaCID: ASSET_META_CID,
//             spv: address(spv),
//             assetOwner: assetOwner,
//             lockUpDuration: lockUpDuration
//         });
//         (address asset, address assetManager, address orderManager) = ownmaliAssetFactory.deployAsset(params);
//         address deployedOrderManager = ownmaliAssetFactory.orderManagerOf(address(asset));

//         OwnmaliOrderManager(deployedOrderManager).upgradeTo(address(new OwnmaliOrderManager()));
//         vm.stopPrank();
//     }

//     function testOnlyAdminCanCallUpgradeDeployedOrderManager() public {
//         vm.startPrank(admin);
//         address spv = ownmaliSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
//         OwnmaliAssetFactory.DeployAssetParams memory params = OwnmaliAssetFactory.DeployAssetParams({
//             spvId: SPV_ID,
//             assetId: ASSET_ID,
//             name: ASSET_NAME,
//             symbol: ASSET_SYMBOL,
//             decimals: DECIMALS,
//             totalSupply: MAX_SUPPLY,
//             metaCID: ASSET_META_CID,
//             spv: address(spv),
//             assetOwner: assetOwner,
//             lockUpDuration: lockUpDuration
//         });
//         (address asset, address assetManager, address orderManager) = ownmaliAssetFactory.deployAsset(params);
//         address deployedOrderManager = ownmaliAssetFactory.orderManagerOf(address(asset));

//         vm.stopPrank();

//         vm.startPrank(user);
//         address newImpl = address(new OwnmaliOrderManager());
//         vm.expectRevert();

//         OwnmaliOrderManager(deployedOrderManager).upgradeTo(newImpl);
//         vm.stopPrank();
//     }
// }
