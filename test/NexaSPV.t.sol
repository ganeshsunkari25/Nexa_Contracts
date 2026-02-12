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
// import {ERC1967Proxy} from "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";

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
//     bytes32 public constant SPV_META_CID_2 = keccak256("SPV_META_CID_2");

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

//         //Deploy Factories
//         ownmaliSPVFactory = new OwnmaliSPVFactory();
//         ownmaliAssetFactory = new OwnmaliAssetFactory();
//         ownmaliAuthority = new Ownmali_Authority();
//         ownmaliAuthority.initialize(assetOwner);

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
//         vm.stopPrank();
//     }

//     function testOnceInitializedCannotBeInitializedAgain() public {
//         vm.startPrank(admin);
//         vm.expectRevert();
//         ownmaliSPVFactory.initialize(address(registry), address(ownmaliSPV), admin);
//         vm.stopPrank();
//     }

//     function testDeploySPVOnlyAdmin() public {
//         vm.startPrank(admin);
//         address spv = ownmaliSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
//         console.log("SPV deployed at: ", spv);

//         //check whether it is registerd or not
//         assertEq(registry.getSPVAddress(SPV_ID_HASH), spv);
//         vm.stopPrank();
//     }

//     function testDeployedSpvCannotBeInitializedAgain() public {
//         vm.startPrank(admin);
//         address spv = ownmaliSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
//         console.log("SPV deployed at: ", spv);
//         vm.expectRevert();
//         OwnmaliSPV(spv).initialize(SPV_ID, address(registry), admin, SPV_META_CID);
//         vm.stopPrank();
//     }

//     //spv contract functions
//     function testDeploySPVAndGetFunctions() public {
//         vm.startPrank(admin);
//         address spv = ownmaliSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
//         console.log("SPV deployed at: ", spv);

//         //check whether it is registerd or not
//         assertEq(registry.getSPVAddress(SPV_ID_HASH), spv);

//         //cannot deploy when admin is paused
//         ownmaliSPVFactory.pause();
//         vm.expectRevert();
//         ownmaliSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
//         ownmaliSPVFactory.unpause();

//         //update metaCID in deployed spv
//         OwnmaliSPV(spv).updateMetaCID(SPV_META_CID);

//         //add investor in deployed spv
//         OwnmaliSPV(spv).addInvestor(investor);

//         //remove investor in deployed spv
//         OwnmaliSPV(spv).removeInvestor(investor);

//         //pause deployed spv
//         OwnmaliSPV(spv).pause();

//         //unpause deployed spv
//         OwnmaliSPV(spv).unpause();

//         //getSPVId in deployed spv
//         assertEq(OwnmaliSPV(spv).getSPVId(), SPV_ID);

//         //getRegistry in deployed spv
//         assertEq(OwnmaliSPV(spv).getRegistry(), address(registry));

//         //getRegistry in deployed spv factory
//         assertEq(ownmaliSPVFactory.getRegistry(), address(registry));

//         //getSpvImpl in deployed spv factory
//         assertEq(ownmaliSPVFactory.getSpvImpl(), address(ownmaliSPV));



//         //getMetaCID in deployed spv
//         assertEq(OwnmaliSPV(spv).getMetaCID(), SPV_META_CID);

//         //getInvestors in deployed spv

//         OwnmaliSPV(spv).addInvestor(investor);
//         address[] memory investorInSPV = OwnmaliSPV(spv).getInvestors();
//         assertEq(investorInSPV.length, 1);
//         assertEq(investorInSPV[0], investor);

//         //isInvestor in deployed spv
//         assertEq(OwnmaliSPV(spv).isInvestor(investor), true);

//         //update registry in deployed spv
//         OwnmaliSPV(spv).updateRegistry(address(new OwnmaliRegistry()));

//         vm.stopPrank();
//     }

//     function testDeployedSpvInvestors() public {
//         vm.startPrank(admin);
//         address spv = ownmaliSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
//         console.log("SPV deployed at: ", spv);

//         //add investor in deployed spv
//         OwnmaliSPV(spv).addInvestor(investor);

//         //remove investor in deployed spv
//         OwnmaliSPV(spv).removeInvestor(investor);

//         //getInvestors in deployed spv
//         address[] memory investorInSPV = OwnmaliSPV(spv).getInvestors();
//         assertEq(investorInSPV.length, 0);

//         //isInvestor in deployed spv
//         assertEq(OwnmaliSPV(spv).isInvestor(investor), false);

//         vm.stopPrank();
//     }

//     function testDeployedSpvPauseUnpause() public {
//         vm.startPrank(admin);
//         address spv = ownmaliSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
//         console.log("SPV deployed at: ", spv);

//         //pause deployed spv
//         OwnmaliSPV(spv).pause();

//         //unpause deployed spv
//         OwnmaliSPV(spv).unpause();

//         vm.stopPrank();
//     }

//     function testDeployedSpvUpdateMetaCID() public {
//         vm.startPrank(admin);
//         address spv = ownmaliSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
//         console.log("SPV deployed at: ", spv);

//         //update meta cid in deployed spv
//         OwnmaliSPV(spv).updateMetaCID(SPV_META_CID_2);

//         //getMetaCID in deployed spv
//         assertEq(OwnmaliSPV(spv).getMetaCID(), SPV_META_CID_2);

//         vm.stopPrank();
//     }

//     function testDeployedSpvUpdateMetaCIDCannotBeCalledByUnAuthorized() public {
//         vm.startPrank(admin);
//         address spv = ownmaliSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
//         console.log("SPV deployed at: ", spv);
//         vm.stopPrank();

//         //cannot update meta cid in deployed spv by un authorized
//         vm.startPrank(investor);
//         vm.expectRevert();
//         OwnmaliSPV(spv).updateMetaCID(SPV_META_CID_2);

//         vm.stopPrank();
//     }

//     function testDeployedSpvPauseCannotBeCalledByUnAuthorized() public {
//         vm.startPrank(admin);
//         address spv = ownmaliSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
//         console.log("SPV deployed at: ", spv);
//         vm.stopPrank();

//         //cannot pause deployed spv by un authorized
//         vm.startPrank(investor);
//         vm.expectRevert();
//         OwnmaliSPV(spv).pause();

//         vm.stopPrank();
//     }

//     function testDeployedSpvPauseCannotBeCalledWhenAlreadyPaused() public {
//         vm.startPrank(admin);
//         address spv = ownmaliSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
//         console.log("SPV deployed at: ", spv);
//         vm.stopPrank();

//         //cannot pause deployed spv by un authorized
//         vm.startPrank(investor);
//         vm.expectRevert();
//         OwnmaliSPV(spv).pause();
//         vm.stopPrank();
//     }

//     function testDeployedSpsvAddInvestorCannotBeCalledByUnAuthorized() public {
//         vm.startPrank(admin);
//         address spv = ownmaliSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
//         console.log("SPV deployed at: ", spv);
//         vm.stopPrank();

//         //cannot add investor to deployed spv by un authorized
//         vm.startPrank(investor);
//         vm.expectRevert();
//         OwnmaliSPV(spv).addInvestor(investor);
//         vm.stopPrank();
//     }

//     function testDeployedSpsvRemoveInvestorCannotBeCalledByUnAuthorized() public {
//         vm.startPrank(admin);
//         address spv = ownmaliSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
//         console.log("SPV deployed at: ", spv);
//         OwnmaliSPV(spv).addInvestor(investor);
//         vm.stopPrank();

//         //cannot remove investor from deployed spv by un authorized
//         vm.startPrank(investor);
//         vm.expectRevert();
//         OwnmaliSPV(spv).removeInvestor(investor);
//         vm.stopPrank();
//     }

//     function testDeployedSpsvUpdateRegistryCannotBeCalledByUnAuthorized() public {
//         vm.startPrank(admin);
//         address spv = ownmaliSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
//         console.log("SPV deployed at: ", spv);
//         vm.stopPrank();

//         //cannot update registry of deployed spv by un authorized
//         vm.startPrank(investor);
//         vm.expectRevert();
//         OwnmaliSPV(spv).updateRegistry(address(0));
//         vm.stopPrank();
//     }

//     function testDeployedSpvUnpauseCannotBeCalledByUnAuthorized() public {
//         vm.startPrank(admin);
//         address spv = ownmaliSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
//         console.log("SPV deployed at: ", spv);
//         vm.stopPrank();

//         //cannot unpause deployed spv by un authorized
//         vm.startPrank(investor);
//         vm.expectRevert();
//         OwnmaliSPV(spv).unpause();

//         vm.stopPrank();
//     }

//     function testCheckDeployedSpvUpgradeWithNewImplementation() public {
//         vm.startPrank(admin);
//         address spv = ownmaliSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
//         console.log("SPV deployed at: ", spv);

//         // Upgrade the SPV implementation
//         address newImpl = address(new OwnmaliSPV());
//         OwnmaliSPV(spv).upgradeTo(newImpl);

//         vm.stopPrank();
//     }

//     function testCheckDeployedSpvUpgradeWithNewImplementationFromUnauthorized() public {
//         vm.startPrank(admin);
//         address spv = ownmaliSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
//         console.log("SPV deployed at: ", spv);

//         vm.stopPrank();
//         // Upgrade the SPV implementation
//         address newImpl = address(new OwnmaliSPV());
//         vm.startPrank(investor);
//         vm.expectRevert();
//         OwnmaliSPV(spv).upgradeTo(newImpl);
//         vm.stopPrank();
//     }

//     function testDeployedSpvUpgradeWithNewImplementationFromAdmin() public {
//         vm.startPrank(admin);
//         address spv = ownmaliSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
//         console.log("SPV deployed at: ", spv);

//         // Upgrade the SPV implementation
//         address newImpl = address(new OwnmaliSPV());
//         OwnmaliSPV(spv).upgradeTo(newImpl);

//         vm.stopPrank();
//     }

//     function testUpgradeSPVFactory() public {
//         vm.startPrank(admin);

//         OwnmaliSPVFactory oldImpl = new OwnmaliSPVFactory();
//         ERC1967Proxy proxy = new ERC1967Proxy(
//             address(oldImpl),
//             abi.encodeCall(OwnmaliSPVFactory.initialize, (address(registry), address(ownmaliSPV), admin))
//         );

//         OwnmaliSPVFactory factoryProxy = OwnmaliSPVFactory(address(proxy));

//         OwnmaliSPVFactory newImpl = new OwnmaliSPVFactory();
//         factoryProxy.upgradeTo(address(newImpl));

//         vm.stopPrank();
//     }

//     function testSPVRelatedDataInRegistry() public {
//         vm.startPrank(admin);
//         address spv = ownmaliSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
//         console.log("SPV deployed at: ", spv);

//         //check whether it is registerd or not
//         assertEq(registry.getSPVAddress(SPV_ID_HASH), spv);
//         assertEq(ownmaliSPVFactory.getSPVAddress(SPV_ID_HASH), spv);

//         //cannot deploy when admin is paused
//         ownmaliSPVFactory.pause();
//         vm.expectRevert();
//         ownmaliSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);

//         //check SPV data in registry
//         registry.getSPV(SPV_ID_HASH);
//     }

//     function testDeployUnauthorised() public {
//         vm.startPrank(user);
//         vm.expectRevert();
//         ownmaliSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
//         vm.stopPrank();
//     }

//     function testSetImplOnlyAdmin() public {
//         vm.startPrank(admin);
//         ownmaliSPVFactory.setImpl("spv", address(new OwnmaliSPV()));
//         vm.stopPrank();
//     }

//     function testSetImplUnauthorised() public {
//         vm.startPrank(user);
//         vm.expectRevert();
//         ownmaliSPVFactory.setImpl("spv", address(0x11));
//         vm.stopPrank();
//     }

//     function testUpdateRegistry() public {
//         vm.startPrank(admin);
//         ownmaliSPVFactory.updateRegistry(address(new OwnmaliRegistry()));
//         vm.stopPrank();
//     }

//     function testPauseAndUnpauseOnlyAdmin() public {
//         vm.startPrank(admin);
//         ownmaliSPVFactory.pause();
//         assertEq(ownmaliSPVFactory.paused(), true);
//         ownmaliSPVFactory.unpause();
//         assertEq(ownmaliSPVFactory.paused(), false);
//         vm.stopPrank();
//     }

//     function testPauseUnpauseUnauthorised() public {
//         vm.startPrank(user);
//         vm.expectRevert();
//         ownmaliSPVFactory.pause();
//         vm.expectRevert();
//         ownmaliSPVFactory.unpause();
//         vm.stopPrank();
//     }
// }
