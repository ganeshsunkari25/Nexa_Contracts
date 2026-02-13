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
import {ERC1967Proxy} from "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";

contract DeployContracts is Test {
    NexaAssetFactory public nexaAssetFactory;
    NexaRegistry public registry;
    NexaAsset public nexaAsset;
    NexaAssetManager public nexaAssetManager;
    NexaOrderManager public nexaOrderManager;
    NexaSPV public nexaSPV;
    NexaSPVFactory public nexaSPVFactory;
    Nexa_Authority public nexaAuthority;

    address public admin = makeAddr("ADMIN");
    address public assetOwner = makeAddr("ASSET_OWNER");
    address public user = makeAddr("USER");
    address public ledger = makeAddr("LEDGER");
    address public investor = makeAddr("INVESTOR");

    uint256 public lockUpDuration = 11 days;

    string public constant SPV_ID = "SPV_001";
    bytes32 public SPV_ID_HASH = keccak256(bytes(SPV_ID));
    string public constant SPV_NAME = "Test SPV";
    bytes32 public constant SPV_META_CID = keccak256("SPV_META_CID");
    bytes32 public constant SPV_META_CID_2 = keccak256("SPV_META_CID_2");

    string public constant ASSET_ID = "asset_001";
    string public constant ASSET_NAME = "Test Real Estate";
    string public constant ASSET_SYMBOL = "TRE";
    string public constant COUNTRY = "IN";
    uint8 public constant DECIMALS = 18;
    uint256 public constant MAX_SUPPLY = 1000000 * 10 ** 18;
    bytes32 public constant ASSET_META_CID = keccak256("QmTest");

    function setUp() public {
        vm.startPrank(admin);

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
        nexaAuthority = new Nexa_Authority();
        nexaAuthority.initialize(assetOwner);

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
        vm.stopPrank();
    }

    function testOnceInitializedCannotBeInitializedAgain() public {
        vm.startPrank(admin);
        vm.expectRevert();
        nexaSPVFactory.initialize(address(registry), address(nexaSPV), admin);
        vm.stopPrank();
    }

    function testDeploySPVOnlyAdmin() public {
        vm.startPrank(admin);
        address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
        console.log("SPV deployed at: ", spv);

        //check whether it is registerd or not
        assertEq(registry.getSPVAddress(SPV_ID_HASH), spv);
        vm.stopPrank();
    }

    function testDeployedSpvCannotBeInitializedAgain() public {
        vm.startPrank(admin);
        address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
        console.log("SPV deployed at: ", spv);
        vm.expectRevert();
        NexaSPV(spv).initialize(SPV_ID, address(registry), admin, SPV_META_CID);
        vm.stopPrank();
    }

    //spv contract functions
    function testDeploySPVAndGetFunctions() public {
        vm.startPrank(admin);
        address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
        console.log("SPV deployed at: ", spv);

        //check whether it is registerd or not
        assertEq(registry.getSPVAddress(SPV_ID_HASH), spv);

        //cannot deploy when admin is paused
        nexaSPVFactory.pause();
        vm.expectRevert();
        nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
        nexaSPVFactory.unpause();

        //update metaCID in deployed spv
        NexaSPV(spv).updateMetaCID(SPV_META_CID);

        //add investor in deployed spv
        NexaSPV(spv).addInvestor(investor);

        //remove investor in deployed spv
        NexaSPV(spv).removeInvestor(investor);

        //pause deployed spv
        NexaSPV(spv).pause();

        //unpause deployed spv
        NexaSPV(spv).unpause();

        //getSPVId in deployed spv
        assertEq(NexaSPV(spv).getSPVId(), SPV_ID);

        //getRegistry in deployed spv
        assertEq(NexaSPV(spv).getRegistry(), address(registry));

        //getRegistry in deployed spv factory
        assertEq(nexaSPVFactory.getRegistry(), address(registry));

        //getSpvImpl in deployed spv factory
        assertEq(nexaSPVFactory.getSpvImpl(), address(nexaSPV));



        //getMetaCID in deployed spv
        assertEq(NexaSPV(spv).getMetaCID(), SPV_META_CID);

        //getInvestors in deployed spv

        NexaSPV(spv).addInvestor(investor);
        address[] memory investorInSPV = NexaSPV(spv).getInvestors();
        assertEq(investorInSPV.length, 1);
        assertEq(investorInSPV[0], investor);

        //isInvestor in deployed spv
        assertEq(NexaSPV(spv).isInvestor(investor), true);

        //update registry in deployed spv
        NexaSPV(spv).updateRegistry(address(new NexaRegistry()));

        vm.stopPrank();
    }

    function testDeployedSpvInvestors() public {
        vm.startPrank(admin);
        address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
        console.log("SPV deployed at: ", spv);

        //add investor in deployed spv
        NexaSPV(spv).addInvestor(investor);

        //remove investor in deployed spv
        NexaSPV(spv).removeInvestor(investor);

        //getInvestors in deployed spv
        address[] memory investorInSPV = NexaSPV(spv).getInvestors();
        assertEq(investorInSPV.length, 0);

        //isInvestor in deployed spv
        assertEq(NexaSPV(spv).isInvestor(investor), false);

        vm.stopPrank();
    }

    function testDeployedSpvPauseUnpause() public {
        vm.startPrank(admin);
        address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
        console.log("SPV deployed at: ", spv);

        //pause deployed spv
        NexaSPV(spv).pause();

        //unpause deployed spv
        NexaSPV(spv).unpause();

        vm.stopPrank();
    }

    function testDeployedSpvUpdateMetaCID() public {
        vm.startPrank(admin);
        address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
        console.log("SPV deployed at: ", spv);

        //update meta cid in deployed spv
        NexaSPV(spv).updateMetaCID(SPV_META_CID_2);

        //getMetaCID in deployed spv
        assertEq(NexaSPV(spv).getMetaCID(), SPV_META_CID_2);

        vm.stopPrank();
    }

    function testDeployedSpvUpdateMetaCIDCannotBeCalledByUnAuthorized() public {
        vm.startPrank(admin);
        address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
        console.log("SPV deployed at: ", spv);
        vm.stopPrank();

        //cannot update meta cid in deployed spv by un authorized
        vm.startPrank(investor);
        vm.expectRevert();
        NexaSPV(spv).updateMetaCID(SPV_META_CID_2);

        vm.stopPrank();
    }

    function testDeployedSpvPauseCannotBeCalledByUnAuthorized() public {
        vm.startPrank(admin);
        address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
        console.log("SPV deployed at: ", spv);
        vm.stopPrank();

        //cannot pause deployed spv by un authorized
        vm.startPrank(investor);
        vm.expectRevert();
        NexaSPV(spv).pause();

        vm.stopPrank();
    }

    function testDeployedSpvPauseCannotBeCalledWhenAlreadyPaused() public {
        vm.startPrank(admin);
        address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
        console.log("SPV deployed at: ", spv);
        vm.stopPrank();

        //cannot pause deployed spv by un authorized
        vm.startPrank(investor);
        vm.expectRevert();
        NexaSPV(spv).pause();
        vm.stopPrank();
    }

    function testDeployedSpsvAddInvestorCannotBeCalledByUnAuthorized() public {
        vm.startPrank(admin);
        address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
        console.log("SPV deployed at: ", spv);
        vm.stopPrank();

        //cannot add investor to deployed spv by un authorized
        vm.startPrank(investor);
        vm.expectRevert();
        NexaSPV(spv).addInvestor(investor);
        vm.stopPrank();
    }

    function testDeployedSpsvRemoveInvestorCannotBeCalledByUnAuthorized() public {
        vm.startPrank(admin);
        address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
        console.log("SPV deployed at: ", spv);
        NexaSPV(spv).addInvestor(investor);
        vm.stopPrank();

        //cannot remove investor from deployed spv by un authorized
        vm.startPrank(investor);
        vm.expectRevert();
        NexaSPV(spv).removeInvestor(investor);
        vm.stopPrank();
    }

    function testDeployedSpsvUpdateRegistryCannotBeCalledByUnAuthorized() public {
        vm.startPrank(admin);
        address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
        console.log("SPV deployed at: ", spv);
        vm.stopPrank();

        //cannot update registry of deployed spv by un authorized
        vm.startPrank(investor);
        vm.expectRevert();
        NexaSPV(spv).updateRegistry(address(0));
        vm.stopPrank();
    }

    function testDeployedSpvUnpauseCannotBeCalledByUnAuthorized() public {
        vm.startPrank(admin);
        address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
        console.log("SPV deployed at: ", spv);
        vm.stopPrank();

        //cannot unpause deployed spv by un authorized
        vm.startPrank(investor);
        vm.expectRevert();
        NexaSPV(spv).unpause();

        vm.stopPrank();
    }

    function testCheckDeployedSpvUpgradeWithNewImplementation() public {
        vm.startPrank(admin);
        address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
        console.log("SPV deployed at: ", spv);

        // Upgrade the SPV implementation
        address newImpl = address(new NexaSPV());
        NexaSPV(spv).upgradeTo(newImpl);

        vm.stopPrank();
    }

    function testCheckDeployedSpvUpgradeWithNewImplementationFromUnauthorized() public {
        vm.startPrank(admin);
        address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
        console.log("SPV deployed at: ", spv);

        vm.stopPrank();
        // Upgrade the SPV implementation
        address newImpl = address(new NexaSPV());
        vm.startPrank(investor);
        vm.expectRevert();
        NexaSPV(spv).upgradeTo(newImpl);
        vm.stopPrank();
    }

    function testDeployedSpvUpgradeWithNewImplementationFromAdmin() public {
        vm.startPrank(admin);
        address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
        console.log("SPV deployed at: ", spv);

        // Upgrade the SPV implementation
        address newImpl = address(new NexaSPV());
        NexaSPV(spv).upgradeTo(newImpl);

        vm.stopPrank();
    }

    function testUpgradeSPVFactory() public {
        vm.startPrank(admin);

        NexaSPVFactory oldImpl = new NexaSPVFactory();
        ERC1967Proxy proxy = new ERC1967Proxy(
            address(oldImpl),
            abi.encodeCall(NexaSPVFactory.initialize, (address(registry), address(nexaSPV), admin))
        );

        NexaSPVFactory factoryProxy = NexaSPVFactory(address(proxy));

        NexaSPVFactory newImpl = new NexaSPVFactory();
        factoryProxy.upgradeTo(address(newImpl));

        vm.stopPrank();
    }

    function testSPVRelatedDataInRegistry() public {
        vm.startPrank(admin);
        address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
        console.log("SPV deployed at: ", spv);

        //check whether it is registerd or not
        assertEq(registry.getSPVAddress(SPV_ID_HASH), spv);
        assertEq(nexaSPVFactory.getSPVAddress(SPV_ID_HASH), spv);

        //cannot deploy when admin is paused
        nexaSPVFactory.pause();
        vm.expectRevert();
        nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);

        //check SPV data in registry
        registry.getSPV(SPV_ID_HASH);
    }

    function testDeployUnauthorised() public {
        vm.startPrank(user);
        vm.expectRevert();
        nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);
        vm.stopPrank();
    }

    function testSetImplOnlyAdmin() public {
        vm.startPrank(admin);
        nexaSPVFactory.setImpl("spv", address(new NexaSPV()));
        vm.stopPrank();
    }

    function testSetImplUnauthorised() public {
        vm.startPrank(user);
        vm.expectRevert();
        nexaSPVFactory.setImpl("spv", address(0x11));
        vm.stopPrank();
    }

    function testUpdateRegistry() public {
        vm.startPrank(admin);
        nexaSPVFactory.updateRegistry(address(new NexaRegistry()));
        vm.stopPrank();
    }

    function testPauseAndUnpauseOnlyAdmin() public {
        vm.startPrank(admin);
        nexaSPVFactory.pause();
        assertEq(nexaSPVFactory.paused(), true);
        nexaSPVFactory.unpause();
        assertEq(nexaSPVFactory.paused(), false);
        vm.stopPrank();
    }

    function testPauseUnpauseUnauthorised() public {
        vm.startPrank(user);
        vm.expectRevert();
        nexaSPVFactory.pause();
        vm.expectRevert();
        nexaSPVFactory.unpause();
        vm.stopPrank();
    }
}
