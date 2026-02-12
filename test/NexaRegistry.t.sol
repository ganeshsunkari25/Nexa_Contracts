// //SPDX-License-Identifier:MIT
// pragma solidity 0.8.17;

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

// contract DeployContracts is Test {
//     OwnmaliAssetFactory public ownmaliAssetFactory;
//     OwnmaliRegistry public registry;
//     OwnmaliAsset public ownmaliAsset;
//     OwnmaliAssetManager public ownmaliAssetManager;
//     OwnmaliOrderManager public ownmaliOrderManager;
//     OwnmaliSPV public ownmaliSPV;
//     OwnmaliSPVFactory public ownmaliSPVFactory;
//     Ownmali_Authority public ownmaliAuthority;

//     address public admin = makeAddr("ADMIN");
//     address public assetOwner = makeAddr("ASSET_OWNER");
//     address public user = makeAddr("USER");
//     address public ledger = makeAddr("LEDGER");
//     address public investor = makeAddr("INVESTOR");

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

//     function setUp() public {
//         vm.startPrank(admin);

//         //Deploy Implementation Contracts
//         ownmaliAsset = new OwnmaliAsset(); //implementation contract
//         ownmaliAssetManager = new OwnmaliAssetManager(); //implementation contract
//         ownmaliOrderManager = new OwnmaliOrderManager(); //implementation contract
//         ownmaliSPV = new OwnmaliSPV(); //implementation contract

//         //Deploy Registry
//         registry = new OwnmaliRegistry();

//         ownmaliAuthority = new Ownmali_Authority();
//         ownmaliAuthority.initialize(admin);
//         assertEq(ownmaliAuthority.owner(), admin);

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

//     function testDeployedRegistryCannotBeInitializedAgain() public {
//         vm.startPrank(admin);
//         vm.expectRevert();
//         registry.initialize(address(ownmaliSPVFactory), address(ownmaliAssetFactory));
//         vm.stopPrank();
//     }

//     function testRegistryGetFunctions() public {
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

//         (uint256 totalSPVs, uint256 totalAssets) = registry.registryCounts();
//         console.log("Total SPVs: ", totalSPVs);
//         console.log("Total Assets: ", totalAssets);

//         console.log("SPV Address: ", registry.getSPVAddress(SPV_ID_HASH));
//         assertEq(spv, registry.getSPVAddress(SPV_ID_HASH));
//         console.log("Asset Address: ", registry.getAssetAddress(keccak256(bytes(ASSET_ID))));

//         console.log("Asset Address with SPV: ", registry.getAssetAddressWithSPV(SPV_ID_HASH));
//         assertEq(registry.getAssetAddressWithSPV(SPV_ID_HASH), registry.getAssetAddress(keccak256(bytes(ASSET_ID))));

//         console.log("SPV Address: ", registry.getSPV(SPV_ID_HASH).spvAddress);
//         assertEq(registry.getSPV(SPV_ID_HASH).metadata, SPV_META_CID);
//         assertEq(registry.getSPV(SPV_ID_HASH).active, true);
//         assertEq(registry.getSPV(SPV_ID_HASH).name, SPV_NAME);

//         console.log("Asset Address: ", registry.getAsset(keccak256(bytes(ASSET_ID))).assetAddress);
//         assertEq(registry.getAsset(keccak256(bytes(ASSET_ID))).metadata, ASSET_META_CID);
//         assertEq(registry.getAsset(keccak256(bytes(ASSET_ID))).active, true);
//         assertEq(registry.getAsset(keccak256(bytes(ASSET_ID))).name, ASSET_NAME);
//         assertEq(registry.getAsset(keccak256(bytes(ASSET_ID))).symbol, ASSET_SYMBOL);
//         assertEq(registry.getAsset(keccak256(bytes(ASSET_ID))).decimals, DECIMALS);
//         assertEq(registry.getAsset(keccak256(bytes(ASSET_ID))).maxSupply, MAX_SUPPLY);

//         vm.stopPrank();
//     }

//     //update Functions testing
//     function testUpdateFunctions() public {
//         vm.startPrank(admin);

//         registry.updateSPV(
//             SPV_ID_HASH, SPV_NAME, SPV_META_CID, ownmaliSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID)
//         );
//         registry.updateAsset(
//             keccak256(bytes(ASSET_ID)), ASSET_NAME, ASSET_SYMBOL, DECIMALS, MAX_SUPPLY, ASSET_META_CID, address(0x11)
//         );

//         console.log("SPV Address: ", registry.getSPV(SPV_ID_HASH).spvAddress);
//         console.log("Asset Address: ", registry.getAsset(keccak256(bytes(ASSET_ID))).assetAddress);

//         assertEq(registry.getSPV(SPV_ID_HASH).metadata, SPV_META_CID);
//         assertEq(registry.getSPV(SPV_ID_HASH).active, true);
//         assertEq(registry.getSPV(SPV_ID_HASH).name, SPV_NAME);

//         assertEq(registry.getAsset(keccak256(bytes(ASSET_ID))).metadata, ASSET_META_CID);
//         assertEq(registry.getAsset(keccak256(bytes(ASSET_ID))).active, true);
//         assertEq(registry.getAsset(keccak256(bytes(ASSET_ID))).name, ASSET_NAME);
//         assertEq(registry.getAsset(keccak256(bytes(ASSET_ID))).symbol, ASSET_SYMBOL);
//         assertEq(registry.getAsset(keccak256(bytes(ASSET_ID))).decimals, DECIMALS);
//         assertEq(registry.getAsset(keccak256(bytes(ASSET_ID))).maxSupply, MAX_SUPPLY);

//         //update factories
//         registry.UpdateSPVFactoryAddress(address(0x11));
//         registry.UpdateAssetFactoryAddress(address(0x11));

//         assertEq(registry.getSPVFactory(), address(0x11));
//         assertEq(registry.getAssetFactory(), address(0x11));

//         vm.stopPrank();
//     }

//     function testPauseAndUnpause() public {
//         vm.startPrank(admin);
//         registry.pause();
//         registry.unpause();
//         vm.stopPrank();
//     }

//     function testPauseAndUnpauseRevertWhenCalledByUnauthorized() public {
//         vm.startPrank(user);
//         vm.expectRevert();
//         registry.pause();
//         vm.stopPrank();
//     }

//     //register functions testing
//     function testRegisterSPVFunction() public {
//         vm.startPrank(admin);
//         registry.registerSPV(SPV_ID_HASH, SPV_NAME, SPV_META_CID, address(0x10));

//         assertEq(registry.getSPVAddress(SPV_ID_HASH), address(0x10));
//         vm.stopPrank();
//     }

//     function testRegisterAssetFunction() public {
//         vm.startPrank(admin);
//         registry.registerSPV(SPV_ID_HASH, SPV_NAME, SPV_META_CID, address(0x10));
//         registry.registerAsset(
//             keccak256(bytes(ASSET_ID)),
//             SPV_ID_HASH,
//             ASSET_NAME,
//             ASSET_SYMBOL,
//             DECIMALS,
//             MAX_SUPPLY,
//             ASSET_META_CID,
//             address(0x11)
//         );
//         registry.syncSpvWithAsset(SPV_ID_HASH, keccak256(bytes(ASSET_ID)));

//         assertEq(registry.getSPVAddress(SPV_ID_HASH), address(0x10));
//         assertEq(registry.getAssetAddress(keccak256(bytes(ASSET_ID))), address(0x11));
//         assertEq(registry.getAssetAddressWithSPV(SPV_ID_HASH), address(0x11));
//         assertEq(registry.getSPVAddressFromAsset(address(0x11)), address(0x10));
//         vm.stopPrank();
//     }

//     function testRegisterSPVCreationAgent() public {
//         vm.startPrank(admin);
//         address[] memory agents = new address[](1);
//         agents[0] = address(0x10);
//         registry.registerSPVCreationAgent(agents);
//         assertEq(registry.isSPVCreationAgent(address(0x10)), true);
//         vm.stopPrank();
//     }

//     function testRemoveSPVCreationAgent() public {
//         vm.startPrank(admin);
//         address[] memory agents = new address[](1);
//         agents[0] = address(0x10);
//         registry.registerSPVCreationAgent(agents);
//         assertEq(registry.isSPVCreationAgent(address(0x10)), true);
//         registry.removeSPVCreationAgent(agents);
//         assertEq(registry.isSPVCreationAgent(address(0x10)), false);
//         vm.stopPrank();
//     }

//     function testRegisterAssetCreationAgent() public {
//         vm.startPrank(admin);
//         address[] memory agents = new address[](1);
//         agents[0] = address(0x10);
//         registry.registerAssetCreationAgent(agents);
//         assertEq(registry.isAssetCreationAgent(address(0x10)), true);
//         vm.stopPrank();
//     }

//     function testRemoveAssetCreationAgent() public {
//         vm.startPrank(admin);
//         address[] memory agents = new address[](1);
//         agents[0] = address(0x10);
//         registry.registerAssetCreationAgent(agents);
//         assertEq(registry.isAssetCreationAgent(address(0x10)), true);
//         registry.removeAssetCreationAgent(agents);
//         assertEq(registry.isAssetCreationAgent(address(0x10)), false);
//         vm.stopPrank();
//     }

//     function testUpdateDeployedRegistry() public {
//         vm.startPrank(admin);

//         OwnmaliRegistry oldImpl = new OwnmaliRegistry();
//         ERC1967Proxy proxy = new ERC1967Proxy(
//             address(oldImpl),
//             abi.encodeCall(OwnmaliRegistry.initialize, (address(ownmaliSPVFactory), address(ownmaliAssetFactory)))
//         );

//         OwnmaliRegistry registryProxy = OwnmaliRegistry(address(proxy));

//         OwnmaliRegistry newImpl = new OwnmaliRegistry();
//         registryProxy.upgradeTo(address(newImpl));

//         vm.stopPrank();
//     }
// }
