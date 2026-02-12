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
// import "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";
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
//     address public investor = makeAddr("INVESTOR");
//     address public unauthorized = makeAddr("UNAUTHORIZED");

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

//     function testDeployedAssetManagerCannotBeInitializedAgain() public {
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
//         address deployedAssetManager = ownmaliAssetFactory.assetManagerOf(address(asset));

//         vm.expectRevert();
//         OwnmaliAssetManager(deployedAssetManager)
//             .initialize(
//                 address(admin),
//                 address(spv),
//                 SPV_ID,
//                 ASSET_ID,
//                 assetOwner,
//                 address(ownmaliAsset),
//                 address(ownmaliAssetFactory)
//             );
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

//         (address asset,,) = ownmaliAssetFactory.deployAsset(params);
//         address deployedAssetManager = ownmaliAssetFactory.assetManagerOf(address(asset));

//         OwnmaliAssetManager(deployedAssetManager).pause();
//         OwnmaliAssetManager(deployedAssetManager).unpause();

//         vm.stopPrank();
//     }

//     function testOnlyAuthorizedCanPause() public {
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
//         address deployedAssetManager = ownmaliAssetFactory.assetManagerOf(address(asset));

//         vm.stopPrank();

//         vm.startPrank(unauthorized);
//         vm.expectRevert();
//         OwnmaliAssetManager(deployedAssetManager).pause();
//         vm.stopPrank();
//     }

//     function testAllViewFunctions() public {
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
//         address deployedAssetManager = ownmaliAssetFactory.assetManagerOf(address(asset));

//         // Test view functions
//         assertEq(OwnmaliAssetManager(deployedAssetManager).spvContract(), address(spv));
//         assertEq(OwnmaliAssetManager(deployedAssetManager).spvId(), SPV_ID);
//         assertEq(OwnmaliAssetManager(deployedAssetManager).assetId(), ASSET_ID);
//         assertEq(OwnmaliAssetManager(deployedAssetManager).assetOwner(), assetOwner);
//         assertEq(OwnmaliAssetManager(deployedAssetManager).assetToken(), asset);

//         vm.stopPrank();
//     }

//     function testTransferTokens() public {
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
//             assetOwner: admin,
//             lockUpDuration: lockUpDuration
//         });

//         (address asset,,) = ownmaliAssetFactory.deployAsset(params);
//         address deployedAssetManager = ownmaliAssetFactory.assetManagerOf(address(asset));

//         uint256 balanceOfAssetManagerAfterDeployment = OwnmaliAsset(asset).balanceOf(deployedAssetManager);
//         assertEq(balanceOfAssetManagerAfterDeployment, MAX_SUPPLY);

//         // Test transfer tokens
//         OwnmaliAssetManager(deployedAssetManager).transferTokens(user, 100e18);

//         assertEq(OwnmaliAsset(asset).balanceOf(user), 100e18);
//         assertEq(OwnmaliAsset(asset).balanceOf(deployedAssetManager), MAX_SUPPLY - 100e18);

//         vm.stopPrank();
//     }

//     function testDeployedAssetManagerUpgrade() public {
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
//             assetOwner: admin,
//             lockUpDuration: lockUpDuration
//         });

//         (address asset,,) = ownmaliAssetFactory.deployAsset(params);
//         address deployedAssetManager = ownmaliAssetFactory.assetManagerOf(address(asset));

//         // Test view functions
//         assertEq(OwnmaliAssetManager(deployedAssetManager).spvContract(), address(spv));
//         assertEq(OwnmaliAssetManager(deployedAssetManager).spvId(), SPV_ID);
//         assertEq(OwnmaliAssetManager(deployedAssetManager).assetId(), ASSET_ID);
//         assertEq(OwnmaliAssetManager(deployedAssetManager).assetOwner(), admin);
//         assertEq(OwnmaliAssetManager(deployedAssetManager).assetToken(), asset);

//         // Upgrade the AssetManager implementation
//         address newImpl = address(new OwnmaliAssetManager());
//         OwnmaliAssetManager(deployedAssetManager).upgradeTo(newImpl);

//         vm.stopPrank();
//     }

//     function testUpdatedAssetManagerViewFunctions() public {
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
//             assetOwner: admin,
//             lockUpDuration: lockUpDuration
//         });

//         (address asset,,) = ownmaliAssetFactory.deployAsset(params);
//         address deployedAssetManager = ownmaliAssetFactory.assetManagerOf(address(asset));

//         // Test view functions
//         assertEq(OwnmaliAssetManager(deployedAssetManager).spvContract(), address(spv));
//         assertEq(OwnmaliAssetManager(deployedAssetManager).spvId(), SPV_ID);
//         assertEq(OwnmaliAssetManager(deployedAssetManager).assetId(), ASSET_ID);
//         assertEq(OwnmaliAssetManager(deployedAssetManager).assetOwner(), admin);
//         assertEq(OwnmaliAssetManager(deployedAssetManager).assetToken(), asset);

//         // Upgrade the AssetManager implementation
//         address newImpl = address(new OwnmaliAssetManager());
//         OwnmaliAssetManager(deployedAssetManager).upgradeTo(newImpl);

//         OwnmaliAssetManager(newImpl)
//             .initialize(admin, address(spv), SPV_ID, ASSET_ID, admin, asset, address(ownmaliAssetFactory));

//         assertEq(OwnmaliAssetManager(newImpl).spvContract(), address(spv));
//         assertEq(OwnmaliAssetManager(newImpl).spvId(), SPV_ID);
//         assertEq(OwnmaliAssetManager(newImpl).assetId(), ASSET_ID);
//         assertEq(OwnmaliAssetManager(newImpl).assetOwner(), admin);
//         assertEq(OwnmaliAssetManager(newImpl).assetToken(), asset);

//         vm.stopPrank();
//     }
// }
