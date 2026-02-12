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

//     address public admin = makeAddr("ADMIN");
//     address public assetOwner = makeAddr("ASSET_OWNER");
//     address public user = makeAddr("USER");
//     address public ledger = makeAddr("LEDGER");
//     address public investor = makeAddr("INVESTOR");
//     address public assetCreationAgent = makeAddr("ASSET_CREATION_AGENT");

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

//     event AssetSuiteDeployed(
//         bytes32 indexed spvIdHash,
//         bytes32 indexed assetId,
//         address indexed asset,
//         address assetManager,
//         address orderManager
//     );

//     function setUp() public {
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

//         vm.stopPrank();
//     }

//     function testCannotBeInitializedAgain() public {
//         vm.startPrank(admin);
//         vm.expectRevert();
//         ownmaliAssetFactory.initialize(
//             address(registry),
//             address(ownmaliAsset),
//             address(ownmaliAssetManager),
//             address(ownmaliOrderManager),
//             admin,
//             address(ownmaliAuthority)
//         );

//         vm.stopPrank();
//     }

//     function testDeployAssetThroughFactory() public {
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
//         ownmaliAssetFactory.deployAsset(params);
//         vm.stopPrank();
//     }

//     //asset factory related function test
//     function testAssetFactoryPauseAndUnpause() public {
//         vm.startPrank(admin);
//         ownmaliAssetFactory.pause();
//         ownmaliAssetFactory.unpause();
//         vm.stopPrank();
//     }

//     function testGetFunctions() public {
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

//         ownmaliAssetFactory.deployAsset(params);
//         vm.stopPrank();

//         address asset = ownmaliAssetFactory.getAsset(SPV_ID_HASH);
//         assertEq(ownmaliAssetFactory.getSPVIDHash(asset), SPV_ID_HASH);
//         address factoryStoredModularCompliance = ownmaliAssetFactory.getAssetModularCompliance(asset);
//         console.log("factoryStoredModularCompliance", factoryStoredModularCompliance);

//         address tokenStoredModularCompliance = address(OwnmaliAsset(asset).compliance());
//         console.log("tokenStoredModularCompliance", tokenStoredModularCompliance);

//         assertEq(factoryStoredModularCompliance, tokenStoredModularCompliance);

//         address assetSPVInFactory = ownmaliAssetFactory.getAssetSPV(asset);
//         console.log("assetSPVInFactory", assetSPVInFactory);
//         assertEq(assetSPVInFactory, address(spv));

//         console.log("assetManager", ownmaliAssetFactory.assetManagerOf(asset));
//         console.log("orderManager", ownmaliAssetFactory.orderManagerOf(asset));
//     }

//     function testSetImplementationOfAsset() public {
//         vm.startPrank(admin);
//         ownmaliAssetFactory.setImpl("asset", address(new OwnmaliAsset()));
//         vm.stopPrank();
//     }

//     function testSetImplementationOfAssetManager() public {
//         vm.startPrank(admin);
//         ownmaliAssetFactory.setImpl("assetManager", address(new OwnmaliAssetManager()));
//         vm.stopPrank();
//     }

//     function testSetImplementationOfOrderManager() public {
//         vm.startPrank(admin);
//         ownmaliAssetFactory.setImpl("orderManager", address(new OwnmaliOrderManager()));
//         vm.stopPrank();
//     }

//     function testAddRelayer() public {
//         vm.startPrank(admin);
//         ownmaliAssetFactory.addRelayer(user);
//         assertTrue(ownmaliAssetFactory.isRelayer(user));
//         vm.stopPrank();
//     }

//     function testRemoveRelayer() public {
//         vm.startPrank(admin);
//         ownmaliAssetFactory.addRelayer(user);
//         ownmaliAssetFactory.removeRelayer(user);
//         assertFalse(ownmaliAssetFactory.isRelayer(user));
//         vm.stopPrank();
//     }

//     //ModularCompliance

//     function deployAsset() public returns (address, address, address) {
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

//         vm.stopPrank();
//         return (asset, assetManager, orderManager);
//     }

//     function testBindToken() public {
//         (address asset,,) = deployAsset();
//         vm.startPrank(admin);
//         ownmaliAssetFactory.bindToken(asset);
//         vm.stopPrank();
//     }

//     function testUnbindToken() public {
//         (address asset,,) = deployAsset();
//         vm.startPrank(admin);
//         ownmaliAssetFactory.bindToken(asset);
//         ownmaliAssetFactory.unbindToken(asset);
//         vm.stopPrank();
//     }

//     function testAddModuleToToken() public {
//         (address asset,,) = deployAsset();
//         vm.startPrank(admin);
//         mockModule = new MockModule();
//         ownmaliAssetFactory.addModuleToToken(asset, address(mockModule));
//         vm.stopPrank();
//     }

//     function testRemoveModuleFromToken() public {
//         (address asset,,) = deployAsset();
//         vm.startPrank(admin);
//         mockModule = new MockModule();
//         ownmaliAssetFactory.addModuleToToken(asset, address(mockModule));
//         ownmaliAssetFactory.removeModuleFromToken(asset, address(mockModule));
//         vm.stopPrank();
//     }

//     function testUpgradeAssetFactory() public {
//         vm.startPrank(admin);
//         OwnmaliAssetFactory oldImpl = new OwnmaliAssetFactory();

//         ERC1967Proxy proxy = new ERC1967Proxy(
//             address(oldImpl),
//             abi.encodeCall(
//                 OwnmaliAssetFactory.initialize,
//                 (
//                     address(registry),
//                     address(ownmaliAsset),
//                     address(ownmaliAssetManager),
//                     address(ownmaliOrderManager),
//                     address(admin),
//                     address(ownmaliAuthority)
//                 )
//             )
//         );
//         OwnmaliAssetFactory oldFactoryProxy = OwnmaliAssetFactory(address(proxy));

//         OwnmaliAssetFactory newImpl = new OwnmaliAssetFactory();
//         oldFactoryProxy.upgradeTo(address(newImpl));
//         vm.stopPrank();
//     }

//     function testRegisteredAssetCreationAgentCanDeployAsset() public {
//         vm.startPrank(admin);
//         address[] memory agents = new address[](1);
//         agents[0] = assetCreationAgent;
//         registry.registerAssetCreationAgent(agents);
//         registry.registerSPVCreationAgent(agents);
//         assertEq(registry.isAssetCreationAgent(assetCreationAgent), true);
//         vm.stopPrank();
//         vm.startPrank(assetCreationAgent);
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

//         ownmaliAssetFactory.deployAsset(params);
//         vm.stopPrank();
//     }

//     function testRemoveAssetCreationAgent() public {
//         vm.startPrank(admin);
//         address[] memory agents = new address[](1);
//         agents[0] = assetCreationAgent;
//         registry.removeAssetCreationAgent(agents);
//         assertEq(registry.isAssetCreationAgent(assetCreationAgent), false);
//         vm.stopPrank();
//     }
// }
