// //SPDX-License-Identifier:MIT
// pragma solidity =0.8.17;

// import {Test} from "forge-std/Test.sol";
// import {console} from "forge-std/console.sol";
// import {NexaAssetFactory} from "../../src/contracts/Nexa_AssetFactory.sol";
// import {NexaRegistry} from "../../src/contracts/Nexa_Registry.sol";
// import {NexaAsset} from "../../src/contracts/Nexa_Asset.sol";
// import {NexaAssetManager} from "../../src/contracts/Nexa_AssetManager.sol";
// import {NexaOrderManager} from "../../src/contracts/Nexa_OrderManager.sol";
// import {NexaSPV} from "../../src/contracts/Nexa_SPV.sol";
// import {NexaSPVFactory} from "../../src/contracts/Nexa_SPVFactory.sol";
// import {ERC1967Proxy} from "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";
// import {Nexa_Authority} from "../../src/contracts/Nexa_Authority.sol";
// import {MockModule} from "../../Mocks/MockModular.sol";
// import {IClaimIssuer} from "@onchain-id/solidity/contracts/interface/IClaimIssuer.sol";
// import {IIdentity} from "@onchain-id/solidity/contracts/interface/IIdentity.sol";

// contract DeployContracts is Test {
//     NexaAssetFactory public nexaAssetFactory;
//     NexaRegistry public registry;
//     NexaAsset public nexaAsset;
//     NexaAssetManager public nexaAssetManager;
//     NexaOrderManager public nexaOrderManager;
//     NexaSPV public nexaSPV;
//     NexaSPVFactory public nexaSPVFactory;
//     Nexa_Authority public nexaAuthority;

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

//         nexaAuthority = new Nexa_Authority();
//         nexaAuthority.initialize(admin);
//         assertEq(nexaAuthority.owner(), admin);

//         //Deploy Implementation Contracts
//         nexaAsset = new NexaAsset(); //implementation contract
//         nexaAssetManager = new NexaAssetManager(); //implementation contract
//         nexaOrderManager = new NexaOrderManager(); //implementation contract
//         nexaSPV = new NexaSPV(); //implementation contract

//         //Deploy Registry
//         registry = new NexaRegistry();

//         //Deploy Factories
//         nexaSPVFactory = new NexaSPVFactory();
//         nexaAssetFactory = new NexaAssetFactory();

//         //Initialize Factories
//         nexaSPVFactory.initialize(address(registry), address(nexaSPV), admin);
//         nexaAssetFactory.initialize(
//             address(registry),
//             address(nexaAsset),
//             address(nexaAssetManager),
//             address(nexaOrderManager),
//             admin,
//             address(nexaAuthority)
//         );

//         //Initialize Registry
//         registry.initialize(address(nexaSPVFactory), address(nexaAssetFactory));

//         nexaAuthority.addAgent(address(nexaAssetFactory));

//         //Add relayer
//         nexaAssetFactory.addRelayer(address(admin));
//         nexaAssetFactory.addRelayer(address(relayer));

//         //Get ClaimIssuer and management key
//         IClaimIssuer claimIssuer = IClaimIssuer(nexaAuthority.getClaimIssuerInAuthority());
//         nexaAuthority.addKeyToClaimIssuer(
//             keccak256(abi.encode(admin)),
//             3, // CLAIM key
//             1
//         );

//         bytes32[] memory managementKey = new bytes32[](2);
//         managementKey[0] = keccak256(abi.encode(address(claimIssuer)));
//         managementKey[1] = keccak256(abi.encode(address(nexaAuthority)));

//         //creating userOnchaind
//         address userOnchainId =
//             nexaAuthority.createUserIdentityWithIssuerAsManagerInIdFactory(user, "salt1", managementKey);

//         //add TrustedIssuer in nexaAuthority
//         //claimTopics
//         uint256[] memory claimTopics = new uint256[](1);
//         claimTopics[0] = CLAIMTOPICFORKYC;

//         nexaAuthority.addTrustedIssuerToTrustedIssuersRegistry(claimIssuer, claimTopics);

//         //addClaimTopic
//         nexaAuthority.addClaimTopicToClaimTopicsRegistry(CLAIMTOPICFORKYC);

//         nexaAuthority.registerIdentityToIdentityRegistry(user, 404);

//         //creating claim data
//         bytes memory data = abi.encode("kyc-pass");

//         //for userA
//         bytes32 dataHashForUserAOnchainId = keccak256(abi.encode(userOnchainId, CLAIMTOPICFORKYC, data));
//         bytes32 ethHashForUserA =
//             keccak256(abi.encodePacked("\x19Ethereum Signed Message:\n32", dataHashForUserAOnchainId));

//         (uint8 v1, bytes32 r1, bytes32 s1) = vm.sign(adminPrivateKey, ethHashForUserA);
//         bytes memory signatureForUser = abi.encodePacked(r1, s1, v1);

//         nexaAuthority.issueClaimToIdentity(
//             user, CLAIMTOPICFORKYC, 1, signatureForUser, data, "https://example.com/kyc"
//         );

//         vm.stopPrank();
//     }

//     function testDeployedOrderManagerCannotBeInitializedAgain() public {
//         vm.startPrank(admin);

//         address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);

//         NexaAssetFactory.DeployAssetParams memory params = NexaAssetFactory.DeployAssetParams({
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

//         (address asset,,) = nexaAssetFactory.deployAsset(params);
//         address deployedOrderManager = nexaAssetFactory.orderManagerOf(address(asset));

//         vm.expectRevert();
//         NexaOrderManager(deployedOrderManager)
//             .initialize(
//                 address(nexaAsset),
//                 address(nexaAssetManager),
//                 address(admin),
//                 address(admin),
//                 address(nexaAssetFactory)
//             );
//         vm.stopPrank();
//     }

//     function testCreateOrder() public {
//         vm.startPrank(admin);

//         address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);

//         NexaAssetFactory.DeployAssetParams memory params = NexaAssetFactory.DeployAssetParams({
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

//         (address asset,,) = nexaAssetFactory.deployAsset(params);
//         address deployedOrderManager = nexaAssetFactory.orderManagerOf(address(asset));
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         uint256 orderId = NexaOrderManager(deployedOrderManager).createOrder(user,1e18);

//         NexaOrderManager.PurchaseOrder memory order =
//             NexaOrderManager(deployedOrderManager).getPurchasedOrder(orderId);
//         assertEq(order.investor, user);
//         assertEq(order.amount, 1e18);
//         assertEq(uint256(order.status), 0); // Pending

//         vm.stopPrank();
//     }

//     function testCancelOrder() public {
//         vm.startPrank(admin);

//         address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);

//         NexaAssetFactory.DeployAssetParams memory params = NexaAssetFactory.DeployAssetParams({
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

//         (address asset,,) = nexaAssetFactory.deployAsset(params);
//         address deployedOrderManager = nexaAssetFactory.orderManagerOf(address(asset));
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         uint256 orderId = NexaOrderManager(deployedOrderManager).createOrder(user,1e18);
//         vm.stopPrank();

//         vm.startPrank(user);
//         NexaOrderManager(deployedOrderManager).cancelOrder(orderId);
//         vm.stopPrank();

//         vm.startPrank(admin);
//         NexaOrderManager.PurchaseOrder memory order =
//             NexaOrderManager(deployedOrderManager).getPurchasedOrder(orderId);
//         assertEq(order.investor, user);
//         assertEq(order.amount, 1e18);
//         assertEq(uint256(order.status), 2); // Cancelled
//         vm.stopPrank();
//     }

//     function testOnlyTheInvestorCanCancelOrder() public {
//         vm.startPrank(admin);

//         address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);

//         NexaAssetFactory.DeployAssetParams memory params = NexaAssetFactory.DeployAssetParams({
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

//         (address asset,,) = nexaAssetFactory.deployAsset(params);
//         address deployedOrderManager = nexaAssetFactory.orderManagerOf(address(asset));
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         uint256 orderId = NexaOrderManager(deployedOrderManager).createOrder(user,1e18);
//         vm.stopPrank();

//         vm.startPrank(unauthorized);
//         vm.expectRevert();
//         NexaOrderManager(deployedOrderManager).cancelOrder(orderId);
//         vm.stopPrank();
//     }

//     function testCompleteOrder() public {
//         vm.startPrank(admin);

//         address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);

//         NexaAssetFactory.DeployAssetParams memory params = NexaAssetFactory.DeployAssetParams({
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

//         (address asset, address assetManager, address orderManager) = nexaAssetFactory.deployAsset(params);
//         address deployedOrderManager = nexaAssetFactory.orderManagerOf(address(asset));
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         uint256 orderId = NexaOrderManager(deployedOrderManager).createOrder(user,1e18);
//         vm.stopPrank();

//         vm.startPrank(admin);
//         NexaOrderManager(deployedOrderManager).completeOrder(orderId);
//         vm.stopPrank();

//         vm.startPrank(admin);
//         NexaOrderManager.PurchaseOrder memory order =
//             NexaOrderManager(deployedOrderManager).getPurchasedOrder(orderId);
//         assertEq(order.investor, user);
//         assertEq(order.amount, 1e18);
//         assertEq(uint256(order.status), 1); // Completed
//         vm.stopPrank();

//         //check if the user has the tokens
//         uint256 investorBalance = NexaAsset(address(asset)).balanceOf(user);
//         assertEq(investorBalance, 1e18);

//         //check if the asset manager has the tokens
//         uint256 assetManagerBalance = NexaAsset(address(asset)).balanceOf(assetManager);
//         assertEq(assetManagerBalance, MAX_SUPPLY - 1e18);
//     }

//     function testOnlyRelayerCanCompleteOrder() public {
//         vm.startPrank(admin);

//         address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);

//         NexaAssetFactory.DeployAssetParams memory params = NexaAssetFactory.DeployAssetParams({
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

//         (address asset, address assetManager, address orderManager) = nexaAssetFactory.deployAsset(params);
//         address deployedOrderManager = nexaAssetFactory.orderManagerOf(address(asset));
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         uint256 orderId = NexaOrderManager(deployedOrderManager).createOrder(user,1e18);
//         vm.stopPrank();

//         vm.startPrank(unauthorized);
//         vm.expectRevert();
//         NexaOrderManager(deployedOrderManager).completeOrder(orderId);
//         vm.stopPrank();
//     }

//     function testOrdersCannotBePlacedWhenPaused() public {
//         vm.startPrank(admin);
//         address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
//         NexaAssetFactory.DeployAssetParams memory params = NexaAssetFactory.DeployAssetParams({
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
//         (address asset, address assetManager, address orderManager) = nexaAssetFactory.deployAsset(params);
//         address deployedOrderManager = nexaAssetFactory.orderManagerOf(address(asset));
//         vm.stopPrank();
//         vm.startPrank(admin);
//         NexaOrderManager(deployedOrderManager).pause();
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         vm.expectRevert();
//         NexaOrderManager(deployedOrderManager).createOrder(user,1e18);
//         vm.stopPrank();
//     }

//     function testOrdersCannotBeCancelledWhenPaused() public {
//         vm.startPrank(admin);
//         address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
//         NexaAssetFactory.DeployAssetParams memory params = NexaAssetFactory.DeployAssetParams({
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
//         (address asset, address assetManager, address orderManager) = nexaAssetFactory.deployAsset(params);
//         address deployedOrderManager = nexaAssetFactory.orderManagerOf(address(asset));
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         uint256 orderId = NexaOrderManager(deployedOrderManager).createOrder(user,1e18);
//         vm.stopPrank();
//         vm.startPrank(admin);
//         NexaOrderManager(deployedOrderManager).pause();
//         vm.stopPrank();
//         vm.startPrank(user);
//         vm.expectRevert();
//         NexaOrderManager(deployedOrderManager).cancelOrder(orderId);
//         vm.stopPrank();
//     }

//     function testOrdersCannotBeCompletedWhenPaused() public {
//         vm.startPrank(admin);
//         address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
//         NexaAssetFactory.DeployAssetParams memory params = NexaAssetFactory.DeployAssetParams({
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
//         (address asset, address assetManager, address orderManager) = nexaAssetFactory.deployAsset(params);
//         address deployedOrderManager = nexaAssetFactory.orderManagerOf(address(asset));
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         uint256 orderId = NexaOrderManager(deployedOrderManager).createOrder(user,1e18);
//         vm.stopPrank();
//         vm.startPrank(admin);
//         NexaOrderManager(deployedOrderManager).pause();
//         vm.stopPrank();
//         vm.startPrank(admin);
//         vm.expectRevert();
//         NexaOrderManager(deployedOrderManager).completeOrder(orderId);
//         vm.stopPrank();
//     }

//     function testOrdersCannotBePausedByNonAdmin() public {
//         vm.startPrank(admin);
//         address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
//         NexaAssetFactory.DeployAssetParams memory params = NexaAssetFactory.DeployAssetParams({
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
//         (address asset, address assetManager, address orderManager) = nexaAssetFactory.deployAsset(params);
//         address deployedOrderManager = nexaAssetFactory.orderManagerOf(address(asset));
//         vm.stopPrank();
//         vm.startPrank(user);
//         vm.expectRevert();
//         NexaOrderManager(deployedOrderManager).pause();
//         vm.stopPrank();
//     }

//     function testOrdersCannotBeUnpausedByNonAdmin() public {
//         vm.startPrank(admin);
//         address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
//         NexaAssetFactory.DeployAssetParams memory params = NexaAssetFactory.DeployAssetParams({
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
//         (address asset, address assetManager, address orderManager) = nexaAssetFactory.deployAsset(params);
//         address deployedOrderManager = nexaAssetFactory.orderManagerOf(address(asset));
//         vm.stopPrank();
//         vm.startPrank(admin);
//         NexaOrderManager(deployedOrderManager).pause();
//         vm.stopPrank();
//         vm.startPrank(user);
//         vm.expectRevert();
//         NexaOrderManager(deployedOrderManager).unpause();
//         vm.stopPrank();
//     }

//     function testPauseAndUnpause() public {
//         vm.startPrank(admin);
//         address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
//         NexaAssetFactory.DeployAssetParams memory params = NexaAssetFactory.DeployAssetParams({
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
//         (address asset, address assetManager, address orderManager) = nexaAssetFactory.deployAsset(params);
//         address deployedOrderManager = nexaAssetFactory.orderManagerOf(address(asset));
//         vm.stopPrank();
//         vm.startPrank(admin);
//         NexaOrderManager(deployedOrderManager).pause();
//         vm.stopPrank();
//         vm.startPrank(admin);
//         NexaOrderManager(deployedOrderManager).unpause();
//         vm.stopPrank();
//     }

//     function testUpgradeDeployedOrderManager() public {
//         vm.startPrank(admin);
//         address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
//         NexaAssetFactory.DeployAssetParams memory params = NexaAssetFactory.DeployAssetParams({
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
//         (address asset, address assetManager, address orderManager) = nexaAssetFactory.deployAsset(params);
//         address deployedOrderManager = nexaAssetFactory.orderManagerOf(address(asset));

//         NexaOrderManager(deployedOrderManager).upgradeTo(address(new NexaOrderManager()));
//         vm.stopPrank();
//     }

//     function testOnlyAdminCanCallUpgradeDeployedOrderManager() public {
//         vm.startPrank(admin);
//         address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
//         NexaAssetFactory.DeployAssetParams memory params = NexaAssetFactory.DeployAssetParams({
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
//         (address asset, address assetManager, address orderManager) = nexaAssetFactory.deployAsset(params);
//         address deployedOrderManager = nexaAssetFactory.orderManagerOf(address(asset));

//         vm.stopPrank();

//         vm.startPrank(user);
//         address newImpl = address(new NexaOrderManager());
//         vm.expectRevert();

//         NexaOrderManager(deployedOrderManager).upgradeTo(newImpl);
//         vm.stopPrank();
//     }
// }
