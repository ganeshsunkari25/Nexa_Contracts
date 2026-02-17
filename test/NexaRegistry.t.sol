// //SPDX-License-Identifier:MIT
// pragma solidity 0.8.17;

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

// contract DeployContracts is Test {
//     NexaAssetFactory public nexaAssetFactory;
//     NexaRegistry public registry;
//     NexaAsset public nexaAsset;
//     NexaAssetManager public nexaAssetManager;
//     NexaOrderManager public nexaOrderManager;
//     NexaSPV public nexaSPV;
//     NexaSPVFactory public nexaSPVFactory;
//     Nexa_Authority public nexaAuthority;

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
//         nexaAsset = new NexaAsset(); //implementation contract
//         nexaAssetManager = new NexaAssetManager(); //implementation contract
//         nexaOrderManager = new NexaOrderManager(); //implementation contract
//         nexaSPV = new NexaSPV(); //implementation contract

//         //Deploy Registry
//         registry = new NexaRegistry();

//         nexaAuthority = new Nexa_Authority();
//         nexaAuthority.initialize(admin);
//         assertEq(nexaAuthority.owner(), admin);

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

//     function testDeployedRegistryCannotBeInitializedAgain() public {
//         vm.startPrank(admin);
//         vm.expectRevert();
//         registry.initialize(address(nexaSPVFactory), address(nexaAssetFactory));
//         vm.stopPrank();
//     }

//     function testRegistryGetFunctions() public {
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
//             SPV_ID_HASH, SPV_NAME, SPV_META_CID, nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID)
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

//         NexaRegistry oldImpl = new NexaRegistry();
//         ERC1967Proxy proxy = new ERC1967Proxy(
//             address(oldImpl),
//             abi.encodeCall(NexaRegistry.initialize, (address(nexaSPVFactory), address(nexaAssetFactory)))
//         );

//         NexaRegistry registryProxy = NexaRegistry(address(proxy));

//         NexaRegistry newImpl = new NexaRegistry();
//         registryProxy.upgradeTo(address(newImpl));

//         vm.stopPrank();
//     }
// }
