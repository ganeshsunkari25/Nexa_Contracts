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
// import "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";
// import {Nexa_Authority} from "../../src/contracts/Nexa_Authority.sol";
// import {MockModule} from "../../Mocks/MockModular.sol";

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

//         vm.stopPrank();
//     }

//     function testCannotBeInitializedAgain() public {
//         vm.startPrank(admin);
//         vm.expectRevert();
//         nexaAssetFactory.initialize(
//             address(registry),
//             address(nexaAsset),
//             address(nexaAssetManager),
//             address(nexaOrderManager),
//             admin,
//             address(nexaAuthority)
//         );

//         vm.stopPrank();
//     }

//     function testDeployAssetThroughFactory() public {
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
//         nexaAssetFactory.deployAsset(params);
//         vm.stopPrank();
//     }

//     //asset factory related function test
//     function testAssetFactoryPauseAndUnpause() public {
//         vm.startPrank(admin);
//         nexaAssetFactory.pause();
//         nexaAssetFactory.unpause();
//         vm.stopPrank();
//     }

//     function testGetFunctions() public {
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

//         nexaAssetFactory.deployAsset(params);
//         vm.stopPrank();

//         address asset = nexaAssetFactory.getAsset(SPV_ID_HASH);
//         assertEq(nexaAssetFactory.getSPVIDHash(asset), SPV_ID_HASH);
//         address factoryStoredModularCompliance = nexaAssetFactory.getAssetModularCompliance(asset);
//         console.log("factoryStoredModularCompliance", factoryStoredModularCompliance);

//         address tokenStoredModularCompliance = address(NexaAsset(asset).compliance());
//         console.log("tokenStoredModularCompliance", tokenStoredModularCompliance);

//         assertEq(factoryStoredModularCompliance, tokenStoredModularCompliance);

//         address assetSPVInFactory = nexaAssetFactory.getAssetSPV(asset);
//         console.log("assetSPVInFactory", assetSPVInFactory);
//         assertEq(assetSPVInFactory, address(spv));

//         console.log("assetManager", nexaAssetFactory.assetManagerOf(asset));
//         console.log("orderManager", nexaAssetFactory.orderManagerOf(asset));
//     }

//     function testSetImplementationOfAsset() public {
//         vm.startPrank(admin);
//         nexaAssetFactory.setImpl("asset", address(new NexaAsset()));
//         vm.stopPrank();
//     }

//     function testSetImplementationOfAssetManager() public {
//         vm.startPrank(admin);
//         nexaAssetFactory.setImpl("assetManager", address(new NexaAssetManager()));
//         vm.stopPrank();
//     }

//     function testSetImplementationOfOrderManager() public {
//         vm.startPrank(admin);
//         nexaAssetFactory.setImpl("orderManager", address(new NexaOrderManager()));
//         vm.stopPrank();
//     }

//     function testAddRelayer() public {
//         vm.startPrank(admin);
//         nexaAssetFactory.addRelayer(user);
//         assertTrue(nexaAssetFactory.isRelayer(user));
//         vm.stopPrank();
//     }

//     function testRemoveRelayer() public {
//         vm.startPrank(admin);
//         nexaAssetFactory.addRelayer(user);
//         nexaAssetFactory.removeRelayer(user);
//         assertFalse(nexaAssetFactory.isRelayer(user));
//         vm.stopPrank();
//     }

//     //ModularCompliance

//     function deployAsset() public returns (address, address, address) {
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

//         vm.stopPrank();
//         return (asset, assetManager, orderManager);
//     }

//     function testBindToken() public {
//         (address asset,,) = deployAsset();
//         vm.startPrank(admin);
//         nexaAssetFactory.bindToken(asset);
//         vm.stopPrank();
//     }

//     function testUnbindToken() public {
//         (address asset,,) = deployAsset();
//         vm.startPrank(admin);
//         nexaAssetFactory.bindToken(asset);
//         nexaAssetFactory.unbindToken(asset);
//         vm.stopPrank();
//     }

//     function testAddModuleToToken() public {
//         (address asset,,) = deployAsset();
//         vm.startPrank(admin);
//         mockModule = new MockModule();
//         nexaAssetFactory.addModuleToToken(asset, address(mockModule));
//         vm.stopPrank();
//     }

//     function testRemoveModuleFromToken() public {
//         (address asset,,) = deployAsset();
//         vm.startPrank(admin);
//         mockModule = new MockModule();
//         nexaAssetFactory.addModuleToToken(asset, address(mockModule));
//         nexaAssetFactory.removeModuleFromToken(asset, address(mockModule));
//         vm.stopPrank();
//     }

//     function testUpgradeAssetFactory() public {
//         vm.startPrank(admin);
//         NexaAssetFactory oldImpl = new NexaAssetFactory();

//         ERC1967Proxy proxy = new ERC1967Proxy(
//             address(oldImpl),
//             abi.encodeCall(
//                 NexaAssetFactory.initialize,
//                 (
//                     address(registry),
//                     address(nexaAsset),
//                     address(nexaAssetManager),
//                     address(nexaOrderManager),
//                     address(admin),
//                     address(nexaAuthority)
//                 )
//             )
//         );
//         NexaAssetFactory oldFactoryProxy = NexaAssetFactory(address(proxy));

//         NexaAssetFactory newImpl = new NexaAssetFactory();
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

//         nexaAssetFactory.deployAsset(params);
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
