// // SPDX-License-Identifier: MIT
// pragma solidity =0.8.17;

// import {Nexa_Authority} from "../../src/contracts/Nexa_Authority.sol";
// import {Test} from "forge-std/Test.sol";
// import {console} from "forge-std/console.sol";
// import {NexaAssetFactory} from "../../src/contracts/Nexa_AssetFactory.sol";
// import {NexaRegistry} from "../../src/contracts/Nexa_Registry.sol";
// import {NexaAsset} from "../../src/contracts/Nexa_Asset.sol";
// import {NexaAssetManager} from "../../src/contracts/Nexa_AssetManager.sol";
// import {NexaOrderManager} from "../../src/contracts/Nexa_OrderManager.sol";
// import {NexaSPV} from "../../src/contracts/Nexa_SPV.sol";
// import {NexaSPVFactory} from "../../src/contracts/Nexa_SPVFactory.sol";
// import {INexaAsset} from "../../src/interfaces/INexa_Asset.sol";
// import "@onchain-id/solidity/contracts/ClaimIssuer.sol";
// import "@onchain-id/solidity/contracts/interface/IClaimIssuer.sol";
// import {MockModule} from "../../Mocks/MockModular.sol";
// import "@erc3643/registry/implementation/IdentityRegistry.sol";
// import "@erc3643/compliance/modular/ModularCompliance.sol";
// import {ERC1967Proxy} from "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";
// import "@onchain-id/solidity/contracts/proxy/ImplementationAuthority.sol";
// import "@onchain-id/solidity/contracts/factory/IIdFactory.sol";
// import "@openzeppelin/contracts/access/Ownable.sol";
// import "@erc3643/registry/implementation/IdentityRegistry.sol";
// import "@erc3643/roles/AgentRoleUpgradeable.sol";

// contract NexaAuthorityTest is Test {
//     address admin;
//     uint256 adminPrivateKey;
//     address public owner = makeAddr("owner");
//     address public assetOwner = makeAddr("assetOwner");
//     address public userA = makeAddr("userA");
//     address public userB = makeAddr("userB");
//     address public userC = makeAddr("userC");
//     address public userD = makeAddr("userD");
//     address public userE = makeAddr("userE");
//     address public investor = makeAddr("INVESTOR");
//     address public relayer = makeAddr("RELAYER");
//     address public authorityAgent = makeAddr("AUTHORITY_AGENT");
//     uint256 public lockUpDuration = 11 days;

//     address userAOnchainId;
//     address userBOnchainId;
//     address userCOnchainId;
//     address userDOnchainId;

//     NexaAssetFactory public nexaAssetFactory;
//     NexaRegistry public registry;
//     NexaAsset public nexaAsset;
//     NexaAssetManager public nexaAssetManager;
//     NexaOrderManager public nexaOrderManager;
//     NexaSPV public nexaSPV;
//     NexaSPVFactory public nexaSPVFactory;
//     Nexa_Authority public nexaAuthority;

//     string public constant SPV_ID = "SPV_001";
//     bytes32 public SPV_ID_HASH = keccak256(bytes(SPV_ID));
//     string public constant SPV_NAME = "Test SPV";
//     bytes32 public constant SPV_META_CID = keccak256("SPV_META_CID");

//     string public constant ASSET_ID = "asset_001";
//     string public constant ASSET_NAME = "Test Real Estate";
//     string public constant ASSET_SYMBOL = "TRE";
//     string public constant COUNTRY = "IN";
//     uint8 public constant DECIMALS = 18;
//     uint256 public constant TOTAL_SUPPLY = 1000000 * 10 ** 18;
//     bytes32 public constant ASSET_META_CID = keccak256("QmTest");
//     string public constant TOKEN_VERSION = "4.1.3";
//     uint256 public constant CLAIMTOPICFORKYC = 1;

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

//         //Deploy Factories
//         nexaSPVFactory = new NexaSPVFactory();
//         nexaAssetFactory = new NexaAssetFactory();

//         registry = new NexaRegistry();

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

//         //add asset factory as agent
//         nexaAuthority.addAgent(address(nexaAssetFactory));

//         //add authorityAgent as agent
//         nexaAuthority.addAgent(address(authorityAgent));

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

//         //creating user, userB, userC, userD onchainId in nexaauthority
//         userAOnchainId =
//             nexaAuthority.createUserIdentityWithIssuerAsManagerInIdFactory(userA, "salt1", managementKey);
//         userBOnchainId =
//             nexaAuthority.createUserIdentityWithIssuerAsManagerInIdFactory(userB, "salt2", managementKey);
//         userCOnchainId =
//             nexaAuthority.createUserIdentityWithIssuerAsManagerInIdFactory(userC, "salt3", managementKey);
//         userDOnchainId =
//             nexaAuthority.createUserIdentityWithIssuerAsManagerInIdFactory(userD, "salt4", managementKey);

//         //add TrustedIssuer in nexaAuthority
//         //claimTopics
//         uint256[] memory claimTopics = new uint256[](1);
//         claimTopics[0] = CLAIMTOPICFORKYC;

//         nexaAuthority.addTrustedIssuerToTrustedIssuersRegistry(claimIssuer, claimTopics);

//         //addClaimTopic
//         nexaAuthority.addClaimTopicToClaimTopicsRegistry(CLAIMTOPICFORKYC);

//         //register identities
//         address[] memory users = new address[](4);
//         users[0] = userA;
//         users[1] = userB;
//         users[2] = userC;
//         users[3] = userD;

//         IIdentity[] memory identities = new IIdentity[](4);
//         identities[0] = IIdentity(userAOnchainId);
//         identities[1] = IIdentity(userBOnchainId);
//         identities[2] = IIdentity(userCOnchainId);
//         identities[3] = IIdentity(userDOnchainId);

//         uint16[] memory countries = new uint16[](4);
//         countries[0] = 404;
//         countries[1] = 404;
//         countries[2] = 404;
//         countries[3] = 404;

//         nexaAuthority.batchRegisterIdentityToIdentityRegistry(users, identities, countries);

//         _issueClaims();

//         vm.stopPrank();
//     }

//     function _issueClaims() internal {
//         //creating claim data
//         bytes memory data = abi.encode("kyc-pass");

//         //for userA
//         bytes32 dataHashForUserAOnchainId = keccak256(abi.encode(userAOnchainId, CLAIMTOPICFORKYC, data));
//         bytes32 ethHashForUserA =
//             keccak256(abi.encodePacked("\x19Ethereum Signed Message:\n32", dataHashForUserAOnchainId));

//         (uint8 v1, bytes32 r1, bytes32 s1) = vm.sign(adminPrivateKey, ethHashForUserA);
//         bytes memory signatureForUserA = abi.encodePacked(r1, s1, v1);

//         nexaAuthority.issueClaimToIdentity(
//             userA, CLAIMTOPICFORKYC, 1, signatureForUserA, data, "https://example.com/kyc"
//         );

//         //for userB
//         bytes32 dataHashForUserBOnchainId = keccak256(abi.encode(userBOnchainId, CLAIMTOPICFORKYC, data));
//         bytes32 ethHashForUserB =
//             keccak256(abi.encodePacked("\x19Ethereum Signed Message:\n32", dataHashForUserBOnchainId));

//         (uint8 v2, bytes32 r2, bytes32 s2) = vm.sign(adminPrivateKey, ethHashForUserB);
//         bytes memory signatureForUserB = abi.encodePacked(r2, s2, v2);

//         nexaAuthority.issueClaimToIdentity(
//             userB, CLAIMTOPICFORKYC, 1, signatureForUserB, data, "https://example.com/kyc"
//         );

//         //for userC
//         bytes32 dataHashForUserCOnchainId = keccak256(abi.encode(userCOnchainId, CLAIMTOPICFORKYC, data));
//         bytes32 ethHashForUserC =
//             keccak256(abi.encodePacked("\x19Ethereum Signed Message:\n32", dataHashForUserCOnchainId));

//         (uint8 v3, bytes32 r3, bytes32 s3) = vm.sign(adminPrivateKey, ethHashForUserC);
//         bytes memory signatureForUserC = abi.encodePacked(r3, s3, v3);

//         nexaAuthority.issueClaimToIdentity(
//             userC, CLAIMTOPICFORKYC, 1, signatureForUserC, data, "https://example.com/kyc"
//         );

//         //for userD
//         bytes32 dataHashForUserDOnchainId = keccak256(abi.encode(userDOnchainId, CLAIMTOPICFORKYC, data));
//         bytes32 ethHashForUserD =
//             keccak256(abi.encodePacked("\x19Ethereum Signed Message:\n32", dataHashForUserDOnchainId));

//         (uint8 v4, bytes32 r4, bytes32 s4) = vm.sign(adminPrivateKey, ethHashForUserD);
//         bytes memory signatureForUserD = abi.encodePacked(r4, s4, v4);

//         nexaAuthority.issueClaimToIdentity(
//             userD, CLAIMTOPICFORKYC, 1, signatureForUserD, data, "https://example.com/kyc"
//         );
//     }

//     function _deploySPVAndAsset() internal returns (address, address, address) {
//         vm.startPrank(admin);
//         address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);

//         NexaAssetFactory.DeployAssetParams memory params = NexaAssetFactory.DeployAssetParams({
//             spvId: SPV_ID,
//             assetId: ASSET_ID,
//             name: ASSET_NAME,
//             symbol: ASSET_SYMBOL,
//             decimals: DECIMALS,
//             totalSupply: TOTAL_SUPPLY,
//             metaCID: ASSET_META_CID,
//             spv: address(spv),
//             assetOwner: assetOwner,
//             lockUpDuration: lockUpDuration
//         });

//         (address assetAddr, address assetManagerAddr, address assetOrderManagerAddr) =
//             nexaAssetFactory.deployAsset(params);

//         vm.stopPrank();

//         console.log("asset ", assetAddr);
//         console.log("assetManager ", assetManagerAddr);
//         console.log("assetOrderManager ", assetOrderManagerAddr);

//         return (assetAddr, assetManagerAddr, assetOrderManagerAddr);
//     }

//     function test_Deployment() public view {
//         assertEq(nexaAuthority.owner(), admin);
//     }

//     function testDeployedAuthorityCannotBeInitializedAgain() public {
//         vm.startPrank(admin);
//         vm.expectRevert();
//         nexaAuthority.initialize(admin);
//         vm.stopPrank();
//     }

//     function testCreateUserOnchainId() public {
//         address user1 = makeAddr("user1");
//         address user2 = makeAddr("user2");
//         address user3 = makeAddr("user3");
//         address user4 = makeAddr("user4");

//         address user1OnchainId;
//         address user2OnchainId;
//         address user3OnchainId;
//         address user4OnchainId;

//         vm.startPrank(admin);
//         IClaimIssuer claimIssuer = IClaimIssuer(nexaAuthority.getClaimIssuerInAuthority());
//         bytes32[] memory managementKey = new bytes32[](1);
//         managementKey[0] = keccak256(abi.encode(address(claimIssuer)));
//         user1OnchainId =
//             nexaAuthority.createUserIdentityWithIssuerAsManagerInIdFactory(user1, "userA", managementKey);
//         user2OnchainId =
//             nexaAuthority.createUserIdentityWithIssuerAsManagerInIdFactory(user2, "userB", managementKey);
//         user3OnchainId =
//             nexaAuthority.createUserIdentityWithIssuerAsManagerInIdFactory(user3, "userC", managementKey);
//         user4OnchainId =
//             nexaAuthority.createUserIdentityWithIssuerAsManagerInIdFactory(user4, "userD", managementKey);

//         address user1OnchainIdFromFactory = nexaAuthority.getIdentityInIdFactory(user1);
//         address user2OnchainIdFromFactory = nexaAuthority.getIdentityInIdFactory(user2);
//         address user3OnchainIdFromFactory = nexaAuthority.getIdentityInIdFactory(user3);
//         address user4OnchainIdFromFactory = nexaAuthority.getIdentityInIdFactory(user4);

//         assertEq(user1OnchainId, user1OnchainIdFromFactory);
//         assertEq(user2OnchainId, user2OnchainIdFromFactory);
//         assertEq(user3OnchainId, user3OnchainIdFromFactory);
//         assertEq(user4OnchainId, user4OnchainIdFromFactory);

//         vm.stopPrank();
//     }

//     function testCreateAssetTokenOnchainId() public {
//         vm.startPrank(admin);

//         address asset = address(0x11);

//         address assetOnchainId = nexaAuthority.createTokenOnchainIdentityInIdFactory(asset, assetOwner, "asset");

//         assertEq(assetOnchainId, nexaAuthority.getIdentityInIdFactory(asset));

//         vm.stopPrank();
//     }

//     function testCreateAssetTokenOnchainIdFromAssetFactoryWhenDeployingAsset() public {
//         vm.startPrank(admin);

//         address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);

//         NexaAssetFactory.DeployAssetParams memory params = NexaAssetFactory.DeployAssetParams({
//             spvId: SPV_ID,
//             assetId: ASSET_ID,
//             name: ASSET_NAME,
//             symbol: ASSET_SYMBOL,
//             decimals: DECIMALS,
//             totalSupply: TOTAL_SUPPLY,
//             metaCID: ASSET_META_CID,
//             spv: address(spv),
//             assetOwner: assetOwner,
//             lockUpDuration: lockUpDuration
//         });
//         (address asset,,) = nexaAssetFactory.deployAsset(params);
//         address onchainId = INexaAsset(asset).onchainID();
//         assertEq(onchainId, nexaAuthority.getIdentityInIdFactory(asset));

//         vm.stopPrank();
//     }

//     function testTokenOnchainIdCannotBeCreatedTwice() public {
//         vm.startPrank(admin);

//         address spv = nexaSPVFactory.deploySPV(SPV_ID, SPV_NAME, SPV_META_CID);

//         NexaAssetFactory.DeployAssetParams memory params = NexaAssetFactory.DeployAssetParams({
//             spvId: SPV_ID,
//             assetId: ASSET_ID,
//             name: ASSET_NAME,
//             symbol: ASSET_SYMBOL,
//             decimals: DECIMALS,
//             totalSupply: TOTAL_SUPPLY,
//             metaCID: ASSET_META_CID,
//             spv: address(spv),
//             assetOwner: assetOwner,
//             lockUpDuration: lockUpDuration
//         });
//         (address asset,,) = nexaAssetFactory.deployAsset(params);

//         vm.expectRevert();
//         nexaAuthority.createTokenOnchainIdentityInIdFactory(asset, assetOwner, "asset");

//         vm.stopPrank();
//     }

//     function test_GetKey_Simple() public {
//         vm.startPrank(admin);

//         bytes32 myKey = keccak256(abi.encode(makeAddr("manager")));
//         bytes32[] memory keys = new bytes32[](1);
//         keys[0] = myKey;

//         nexaAuthority.createUserIdentityWithIssuerAsManagerInIdFactory(userE, "userE", keys);

//         (uint256[] memory purposes, uint256 keyType, bytes32 keyValue) =
//             nexaAuthority.getKeyFromIdentity(userE, myKey);

//         assertEq(purposes[0], 1);
//         assertEq(keyType, 1);
//         assertEq(keyValue, myKey);

//         vm.stopPrank();
//     }

//     function test_GetKey_With_AddKey() public {
//         vm.startPrank(admin);

//         bytes32 managerKey = keccak256(abi.encode(makeAddr("admin")));
//         bytes32 authorityKey = keccak256(abi.encode(address(nexaAuthority)));
//         bytes32[] memory keys = new bytes32[](2);
//         keys[0] = managerKey;
//         keys[1] = authorityKey;
//         nexaAuthority.createUserIdentityWithIssuerAsManagerInIdFactory(userE, "userE_addKey", keys);

//         bytes32 actionKey = keccak256(abi.encode(makeAddr("actionKey")));
//         nexaAuthority.addKeyToIdentity(userE, actionKey, 2, 1);

//         (uint256[] memory purposesAction, uint256 keyTypeAction, bytes32 keyValAction) =
//             nexaAuthority.getKeyFromIdentity(userE, actionKey);

//         assertEq(keyValAction, actionKey); //actionKey
//         assertEq(purposesAction[0], 2); //ACTION
//         assertEq(keyTypeAction, 1); //ECDSA

//         //for managerKey

//         (uint256[] memory purposesManager, uint256 keyTypeManager, bytes32 keyValManager) =
//             nexaAuthority.getKeyFromIdentity(userE, managerKey);
//         assertEq(keyValManager, managerKey); //managerKey
//         assertEq(purposesManager[0], 1); //MANAGEMENT
//         assertEq(keyTypeManager, 1); //ECDSA

//         //for authorityKey

//         (uint256[] memory purposesAuthority, uint256 keyTypeAuthority, bytes32 keyValAuthority) =
//             nexaAuthority.getKeyFromIdentity(userE, authorityKey);
//         assertEq(keyValAuthority, authorityKey); //authorityKey
//         assertEq(purposesAuthority[0], 1); //MANAGEMENT
//         assertEq(keyTypeAuthority, 1); //ECDSA

//         //check getKeyPurposes
//         uint256[] memory actionKeyPurposes = nexaAuthority.getKeyPurposesFromIdentity(userE, actionKey);
//         assertEq(actionKeyPurposes[0], 2); //ACTION
//         uint256[] memory managerKeyPurposes = nexaAuthority.getKeyPurposesFromIdentity(userE, managerKey);
//         assertEq(managerKeyPurposes[0], 1); //MANAGEMENT
//         uint256[] memory authorityKeyPurposes = nexaAuthority.getKeyPurposesFromIdentity(userE, authorityKey);
//         assertEq(authorityKeyPurposes[0], 1); //MANAGEMENT
//         //check getKeysByPurpose
//         bytes32[] memory actionKeys = nexaAuthority.getKeysByPurposeFromIdentity(userE, 2);
//         assertEq(actionKeys[0], actionKey);

//         bytes32[] memory managementKeys = nexaAuthority.getKeysByPurposeFromIdentity(userE, 1);
//         assertEq(managementKeys.length, 2); // Should have 2 management keys

//         // Check that both keys exist (order may vary)
//         bool foundManagerKey = false;
//         bool foundAuthorityKey = false;
//         for (uint256 i = 0; i < managementKeys.length; i++) {
//             if (managementKeys[i] == managerKey) foundManagerKey = true;
//             if (managementKeys[i] == authorityKey) foundAuthorityKey = true;
//         }
//         assertTrue(foundManagerKey, "managerKey not found");
//         assertTrue(foundAuthorityKey, "authorityKey not found");

//         //check remove key for userE (actionKey)
//         nexaAuthority.removeKeyFromIdentity(userE, actionKey, 2);
//         (
//             uint256[] memory purposesActionAfterRemove,
//             uint256 keyTypeActionAfterRemove,
//             bytes32 keyValActionAfterRemove
//         ) = nexaAuthority.getKeyFromIdentity(userE, actionKey);
//         // After removal, the Identity contract clears all key data
//         assertEq(purposesActionAfterRemove.length, 0);
//         assertEq(keyTypeActionAfterRemove, 0);
//         assertEq(keyValActionAfterRemove, bytes32(0));

//         //check remove key for userE (managerKey)
//         nexaAuthority.removeKeyFromIdentity(userE, managerKey, 1);
//         (
//             uint256[] memory purposesManagerAfterRemove,
//             uint256 keyTypeManagerAfterRemove,
//             bytes32 keyValManagerAfterRemove
//         ) = nexaAuthority.getKeyFromIdentity(userE, managerKey);
//         // After removal, the Identity contract clears all key data
//         assertEq(purposesManagerAfterRemove.length, 0);
//         assertEq(keyTypeManagerAfterRemove, 0);
//         assertEq(keyValManagerAfterRemove, bytes32(0));

//         //check remove key for userE (authorityKey)
//         nexaAuthority.removeKeyFromIdentity(userE, authorityKey, 1);
//         (
//             uint256[] memory purposesAuthorityAfterRemove,
//             uint256 keyTypeAuthorityAfterRemove,
//             bytes32 keyValAuthorityAfterRemove
//         ) = nexaAuthority.getKeyFromIdentity(userE, authorityKey);
//         // After removal, the Identity contract clears all key data
//         assertEq(purposesAuthorityAfterRemove.length, 0);
//         assertEq(keyTypeAuthorityAfterRemove, 0);
//         assertEq(keyValAuthorityAfterRemove, bytes32(0));

//         vm.stopPrank();
//     }

//     function testUpgradeAuthority() public {
//         vm.startPrank(admin);
//         Nexa_Authority oldImpl = new Nexa_Authority();

//         ERC1967Proxy proxy = new ERC1967Proxy(address(oldImpl), abi.encodeCall(Nexa_Authority.initialize, (admin)));
//         Nexa_Authority oldAuthorityProxy = Nexa_Authority(address(proxy));

//         Nexa_Authority newImpl = new Nexa_Authority();
//         oldAuthorityProxy.upgradeTo(address(newImpl));

//         // Verify state is preserved
//         assertEq(oldAuthorityProxy.owner(), admin);
//         vm.stopPrank();
//     }

//     // test all the view functions
//     function testAllViewFunctions() public {
//         (address asset, address assetManager, address assetOrderManager) = _deploySPVAndAsset();
//         assertEq(INexaAsset(asset).identityRegistry(), nexaAuthority.getIdentityRegistry());

//         assertEq(nexaAuthority.owner(), admin);
//         assertEq(INexaAsset(asset).identityRegistry(), nexaAuthority.getIdentityRegistry());
//         assertEq(INexaAsset(asset).onchainID(), nexaAuthority.getIdentityInIdFactory(asset));

//         //console
//         assertEq(nexaAuthority.contains(userA), true);
//         assertEq(nexaAuthority.contains(userB), true);
//         assertEq(nexaAuthority.contains(userC), true);
//         assertEq(nexaAuthority.contains(userD), true);

//         //isVerified
//         assertEq(nexaAuthority.isVerified(userA), true);
//         assertEq(nexaAuthority.isVerified(userB), true);
//         assertEq(nexaAuthority.isVerified(userC), true);
//         assertEq(nexaAuthority.isVerified(userD), true);

//         //getRegisteredIdentity
//         IIdentity identity = nexaAuthority.getRegisteredIdentity(userA);
//         assertEq(address(identity), userAOnchainId);
//         identity = nexaAuthority.getRegisteredIdentity(userB);
//         assertEq(address(identity), userBOnchainId);
//         identity = nexaAuthority.getRegisteredIdentity(userC);
//         assertEq(address(identity), userCOnchainId);
//         identity = nexaAuthority.getRegisteredIdentity(userD);
//         assertEq(address(identity), userDOnchainId);

//         //console -getIdentityStorage
//         console.log("getIdentityStorage", address(nexaAuthority.getIdentityStorage()));
//         //console -getTopicsRegistry
//         console.log("getTopicsRegistry", address(nexaAuthority.getTopicsRegistry()));
//         //console -getIssuerRegistry
//         console.log("getIssuerRegistry", address(nexaAuthority.getIssuerRegistry()));
//         //console -getInvestorCountry
//         console.log("getInvestorCountry", uint256(nexaAuthority.getInvestorCountry(userA)));
//         console.log("getInvestorCountry", uint256(nexaAuthority.getInvestorCountry(userB)));
//         console.log("getInvestorCountry", uint256(nexaAuthority.getInvestorCountry(userC)));
//         console.log("getInvestorCountry", uint256(nexaAuthority.getInvestorCountry(userD)));

//         //console -getIdentityRegistry
//         console.log("getIdentityRegistry", nexaAuthority.getIdentityRegistry());
//         //console -getClaimIssuerInAuthority
//         console.log("getClaimIssuerInAuthority", nexaAuthority.getClaimIssuerInAuthority());
//         //console -getImplementationOfIdentity
//         console.log("getImplementationOfIdentity", nexaAuthority.getImplementationOfIdentity());

//         //hasClaimTopic
//         assertEq(nexaAuthority.hasClaimTopic(nexaAuthority.getClaimIssuerInAuthority(), CLAIMTOPICFORKYC), true);

//         assertEq(nexaAuthority.getTrustedIssuers().length, 1);
//         assertEq(address(nexaAuthority.getTrustedIssuers()[0]), nexaAuthority.getClaimIssuerInAuthority());

//         assertEq(nexaAuthority.getTrustedIssuersForClaimTopic(CLAIMTOPICFORKYC).length, 1);
//         assertEq(
//             address(nexaAuthority.getTrustedIssuersForClaimTopic(CLAIMTOPICFORKYC)[0]),
//             nexaAuthority.getClaimIssuerInAuthority()
//         );

//         assertEq(nexaAuthority.isTrustedIssuer(nexaAuthority.getClaimIssuerInAuthority()), true);
//         assertEq(
//             nexaAuthority.getTrustedIssuerClaimTopics(IClaimIssuer(nexaAuthority.getClaimIssuerInAuthority()))
//             .length,
//             1
//         );
//         assertEq(
//             nexaAuthority.getTrustedIssuerClaimTopics(IClaimIssuer(nexaAuthority.getClaimIssuerInAuthority()))[0],
//             CLAIMTOPICFORKYC
//         );

//         assertEq(nexaAuthority.getClaimTopics().length, 1);
//         assertEq(nexaAuthority.getClaimTopics()[0], CLAIMTOPICFORKYC);

//         assertEq(nexaAuthority.getWalletsOfIdentity(userAOnchainId).length, 1);
//         assertEq(nexaAuthority.getWalletsOfIdentity(userBOnchainId).length, 1);
//         assertEq(nexaAuthority.getWalletsOfIdentity(userCOnchainId).length, 1);
//         assertEq(nexaAuthority.getWalletsOfIdentity(userDOnchainId).length, 1);

//         assertEq(nexaAuthority.getToken(INexaAsset(asset).onchainID()), asset);

//         vm.stopPrank();
//     }

//     //test revoke claim
//     function testRevokeClaimFromIdentity() public {
//         vm.startPrank(admin);
//         nexaAuthority.revokeClaimFromIdentity(userA, CLAIMTOPICFORKYC);
//         vm.stopPrank();
//     }

//     //updateImplementationOfIdentity
//     function testUpdateImplementationOfIdentity() public {
//         vm.startPrank(admin);
//         address initialManagementKey = makeAddr("initialManagementKey");
//         Identity identity = new Identity(address(initialManagementKey), true);
//         ImplementationAuthority implAuthority = new ImplementationAuthority(address(identity));
//         nexaAuthority.updateImplementationOfIdentity(address(implAuthority));
//         vm.stopPrank();
//     }

//     //test addTokenFactory
//     function testAddTokenFactory() public {
//         vm.startPrank(admin);
//         address tokenFactory = makeAddr("tokenFactory");
//         nexaAuthority.addTokenFactoryToIdFactory(tokenFactory);
//         assertEq(nexaAuthority.isTokenFactory(tokenFactory), true);
//         vm.stopPrank();
//     }

//     //test removeTokenFactory
//     function testRemoveTokenFactory() public {
//         vm.startPrank(admin);
//         address tokenFactory = makeAddr("tokenFactory");
//         nexaAuthority.addTokenFactoryToIdFactory(tokenFactory);
//         nexaAuthority.removeTokenFactoryFromIdFactory(tokenFactory);
//         assertEq(nexaAuthority.isTokenFactory(tokenFactory), false);
//         vm.stopPrank();
//     }

//     //test createUserIdentity
//     function testCreateUserIdentity() public {
//         vm.startPrank(admin);
//         address user = makeAddr("user");
//         nexaAuthority.createUserIdentityInIdFactory(user, "salt");
//         vm.stopPrank();
//     }

//     function testViewFunctions2() public {
//         (address asset, address assetManager, address assetOrderManager) = _deploySPVAndAsset();

//         bytes32 keyId = keccak256(abi.encodePacked(userA));

//         (uint256[] memory purposes, uint256 keyType, bytes32 keyValue) =
//             nexaAuthority.getKeyFromIdentity(userA, keyId);

//         if (keyType != 0) {
//             assertEq(keyType, 1);
//             assertEq(purposes[0], 1);
//             assertTrue(nexaAuthority.identityKeyHasPurpose(userA, keyId, 1));
//         } else {
//             console.log("Note: Default Key ID logic did not match UserA. Skipping Key specific assertions.");
//         }

//         bytes32[] memory claimIds = nexaAuthority.getClaimIdsByTopicFromIdentity(userA, CLAIMTOPICFORKYC);
//         assertGt(claimIds.length, 0);
//         bytes32 claimId = claimIds[0];

//         (uint256 topic, uint256 scheme, address issuer, bytes memory signature, bytes memory data, string memory uri) =
//             nexaAuthority.getClaimFromIdentity(userA, claimId);

//         assertEq(topic, CLAIMTOPICFORKYC);
//         assertEq(issuer, nexaAuthority.getClaimIssuerInAuthority());

//         bool validAtIdentityLevel = nexaAuthority.isClaimValidOfIdentity(userA, topic, signature, data);
//         console.log("Claim valid at UserIdentity level (Expect False for Contract Issuers):", validAtIdentityLevel);

//         bool validAtIssuerLevel = nexaAuthority.isClaimValid(userA, topic, signature, data);
//         assertTrue(validAtIssuerLevel);

//         assertFalse(nexaAuthority.isClaimRevoked(signature));

//         address[] memory linkedRegistries = nexaAuthority.linkedIdentityRegistries();
//         if (linkedRegistries.length > 0) {
//             assertEq(linkedRegistries[0], nexaAuthority.getIdentityRegistry());
//         }

//         assertFalse(nexaAuthority.isTokenFactory(address(0xDEAD)));
//         assertTrue(nexaAuthority.implementationAuthority() != address(0));

//         vm.stopPrank();
//     }

//     function testGetRecoveredAddress() public view {
//         uint256 privateKey = 0xA111;
//         address signer = vm.addr(privateKey);

//         bytes32 dataHash = keccak256(abi.encodePacked("Hello World"));

//         (uint8 v, bytes32 r, bytes32 s) = vm.sign(privateKey, dataHash);
//         bytes memory signature = abi.encodePacked(r, s, v);

//         address recovered = nexaAuthority.getRecoveredAddressFromIdentity(signature, dataHash);

//         assertEq(recovered, signer);
//     }
//     //link wallet

//     function testLinkWallet() public {
//         vm.startPrank(userA);
//         address newWallet = makeAddr("NewWallet");
//         address idFactory = nexaAuthority.getIdFactory();
//         IIdFactory(idFactory).linkWallet(newWallet);
//         assertEq(IIdFactory(idFactory).getWallets(userAOnchainId).length, 2);
//         assertEq(IIdFactory(idFactory).getWallets(userAOnchainId)[0], userA);
//         assertEq(IIdFactory(idFactory).getWallets(userAOnchainId)[1], newWallet);
//         vm.stopPrank();
//     }

//     //unlink wallet
//     function testUnlinkWallet() public {
//         vm.startPrank(userA);
//         address idFactory = nexaAuthority.getIdFactory();
//         address newWallet = makeAddr("NewWallet");
//         IIdFactory(idFactory).linkWallet(newWallet);
//         IIdFactory(idFactory).unlinkWallet(newWallet);
//         assertEq(IIdFactory(idFactory).getWallets(userAOnchainId).length, 1);
//         assertEq(IIdFactory(idFactory).getWallets(userAOnchainId)[0], userA);
//         vm.stopPrank();
//     }

//     //transferFactoryOwnership
//     function testTransferFactoryOwnership() public {
//         vm.startPrank(admin);
//         address newOwner = makeAddr("NewOwner");
//         nexaAuthority.transferFactoryOwnershipOfIdFactory(newOwner);
//         assertEq(Ownable(nexaAuthority.getIdFactory()).owner(), newOwner);
//         vm.stopPrank();
//     }

//     //revokeClaimBySignature
//     function testRevokeClaimBySignature() public {
//         vm.startPrank(admin);
//         address claimIssuerAddr = nexaAuthority.getClaimIssuerInAuthority();

//         // Get the claim signature from userA's existing claim
//         bytes32 claimId = keccak256(abi.encode(claimIssuerAddr, CLAIMTOPICFORKYC));
//         (,,, bytes memory signature,,) = nexaAuthority.getClaimFromIdentity(userA, claimId);

//         // Call through nexaAuthority which has management key on ClaimIssuer
//         nexaAuthority.revokeClaimBySignatureFromClaimIssuer(signature);
//         assertEq(nexaAuthority.isClaimRevoked(signature), true);
//         vm.stopPrank();
//     }

//     //revokeClaim
//     function testRevokeClaimFromClaimIssuer() public {
//         vm.startPrank(admin);
//         address claimIssuerAddr = nexaAuthority.getClaimIssuerInAuthority();
//         // Get the claim signature from userA's existing claim
//         bytes32 claimId = keccak256(abi.encode(claimIssuerAddr, CLAIMTOPICFORKYC));
//         (,,, bytes memory signature,,) = nexaAuthority.getClaimFromIdentity(userA, claimId);
//         // Pass the identity contract address (userAOnchainId), not the wallet address (userA)
//         nexaAuthority.revokeClaimFromClaimIssuer(claimId, userAOnchainId);
//         assertEq(nexaAuthority.isClaimRevoked(signature), true);
//         vm.stopPrank();
//     }

//     //removeClaimTopicFromClaimTopicsRegistry
//     function testRemoveClaimTopicFromClaimTopicsRegistry() public {
//         vm.startPrank(admin);
//         nexaAuthority.removeClaimTopicFromClaimTopicsRegistry(CLAIMTOPICFORKYC);
//         assertEq(nexaAuthority.getClaimTopics().length, 0);
//         vm.stopPrank();
//     }

//     //addTrustedIssuerAsNexaAuthority
//     function testAddTrustedIssuerAsNexaAuthority() public {
//         vm.startPrank(admin);
//         uint256[] memory topics = new uint256[](1);
//         topics[0] = CLAIMTOPICFORKYC;
//         vm.expectRevert();
//         nexaAuthority.addTrustedIssuerAsNexaAuthority(topics);
//         vm.stopPrank();
//     }

//     //removeTrustedIssuerFromTrustedIssuersRegistry
//     function testRemoveTrustedIssuerFromTrustedIssuersRegistry() public {
//         vm.startPrank(admin);
//         IClaimIssuer claimIssuer = IClaimIssuer(nexaAuthority.getClaimIssuerInAuthority());
//         nexaAuthority.removeTrustedIssuerFromTrustedIssuersRegistry(claimIssuer);
//         assertEq(nexaAuthority.getTrustedIssuers().length, 0);
//         vm.stopPrank();
//     }

//     //updateIssuerClaimTopicsInTrustedIssuersRegistry
//     function testUpdateIssuerClaimTopicsInTrustedIssuersRegistry() public {
//         vm.startPrank(admin);
//         IClaimIssuer claimIssuer = IClaimIssuer(nexaAuthority.getClaimIssuerInAuthority());
//         uint256[] memory newTopics = new uint256[](1);
//         newTopics[0] = 2; //AML
//         nexaAuthority.updateIssuerClaimTopicsInTrustedIssuersRegistry(claimIssuer, newTopics);
//         assertEq(nexaAuthority.getTrustedIssuerClaimTopics(claimIssuer).length, 1);
//         assertEq(nexaAuthority.getTrustedIssuerClaimTopics(claimIssuer)[0], 2);
//         vm.stopPrank();
//     }

//     //bindIdentityRegistryToIdentityRegistryStorage
//     function testBindIdentityRegistryToIdentityRegistryStorage() public {
//         vm.startPrank(admin);
//         address identityRegistry2 = makeAddr("identityRegistry2");
//         nexaAuthority.bindIdentityRegistryToIdentityRegistryStorage(identityRegistry2);
//         address[] memory linkedIdentityRegistries = nexaAuthority.linkedIdentityRegistries();
//         assertEq(linkedIdentityRegistries.length, 2);
//         assertEq(linkedIdentityRegistries[0], nexaAuthority.getIdentityRegistry());
//         assertEq(linkedIdentityRegistries[1], identityRegistry2);

//         vm.stopPrank();
//     }

//     //unbindIdentityRegistryFromIdentityRegistryStorage
//     function testUnbindIdentityRegistryFromIdentityRegistryStorage() public {
//         vm.startPrank(admin);
//         address identityRegistry2 = makeAddr("identityRegistry2");
//         nexaAuthority.bindIdentityRegistryToIdentityRegistryStorage(identityRegistry2);
//         nexaAuthority.unbindIdentityRegistryFromIdentityRegistryStorage(identityRegistry2);
//         address[] memory linkedIdentityRegistries = nexaAuthority.linkedIdentityRegistries();
//         assertEq(linkedIdentityRegistries.length, 1);
//         assertEq(linkedIdentityRegistries[0], nexaAuthority.getIdentityRegistry());
//         vm.stopPrank();
//     }

//     //updateIdentityInIdentityRegistry
//     function testUpdateIdentityInIdentityRegistry() public {
//         vm.startPrank(authorityAgent);

//         // Create a new identity to update userA's record with
//         IClaimIssuer claimIssuer = IClaimIssuer(nexaAuthority.getClaimIssuerInAuthority());
//         bytes32[] memory managementKey = new bytes32[](2);
//         managementKey[0] = keccak256(abi.encode(address(claimIssuer)));
//         managementKey[1] = keccak256(abi.encode(address(nexaAuthority)));

//         address newIdentity = nexaAuthority.createUserIdentityWithIssuerAsManagerInIdFactory(
//             makeAddr("tempUser"), "saltForNewIdentity", managementKey
//         );

//         // Verify userA has an identity before update
//         assertEq(nexaAuthority.contains(userA), true);

//         // Update userA's identity to the new one (userA is already registered)
//         nexaAuthority.updateIdentityInIdentityRegistry(userA, IIdentity(newIdentity));

//         // Verify userA still has an identity (the updated one)
//         assertEq(nexaAuthority.contains(userA), true);

//         vm.stopPrank();
//     }

//     //updateIdentityCountryInIdentityRegistry
//     function testUpdateIdentityCountryInIdentityRegistry() public {
//         vm.startPrank(authorityAgent);
//         nexaAuthority.updateIdentityCountryInIdentityRegistry(userA, 1);
//         assertEq(nexaAuthority.getInvestorCountry(userA), 1);
//         vm.stopPrank();
//     }

//     //deleteIdentityFromIdentityRegistry
//     function testDeleteIdentityFromIdentityRegistry() public {
//         vm.startPrank(authorityAgent);
//         nexaAuthority.deleteIdentityFromIdentityRegistry(userA);
//         assertEq(nexaAuthority.contains(userA), false);
//         vm.stopPrank();
//     }

//     //setIdentityRegistryStorage
//     function testSetIdentityRegistryStorage() public {
//         vm.startPrank(admin);
//         address identityRegistryStorage = makeAddr("identityRegistryStorage");
//         nexaAuthority.setIdentityRegistryStorage(identityRegistryStorage);
//         assertEq(address(nexaAuthority.getIdentityStorage()), identityRegistryStorage);
//         vm.stopPrank();
//     }

//     //setClaimTopicsRegistry
//     function testSetClaimTopicsRegistry() public {
//         vm.startPrank(admin);
//         address claimTopicsRegistry = makeAddr("claimTopicsRegistry");
//         nexaAuthority.setClaimTopicsRegistry(claimTopicsRegistry);
//         assertEq(address(nexaAuthority.getTopicsRegistry()), claimTopicsRegistry);
//         vm.stopPrank();
//     }

//     //setTrustedIssuersRegistry
//     function testSetTrustedIssuersRegistry() public {
//         vm.startPrank(admin);
//         address trustedIssuersRegistry = makeAddr("trustedIssuersRegistry");
//         nexaAuthority.setTrustedIssuersRegistry(trustedIssuersRegistry);
//         assertEq(address(nexaAuthority.getIssuerRegistry()), trustedIssuersRegistry);
//         vm.stopPrank();
//     }

//     //registerIdentityToIdentityRegistry
//     function testRegisterIdentityToIdentityRegistry() public {
//         vm.startPrank(admin);
//         IClaimIssuer claimIssuer = IClaimIssuer(nexaAuthority.getClaimIssuerInAuthority());
//         bytes32[] memory managementKey = new bytes32[](2);
//         managementKey[0] = keccak256(abi.encode(address(claimIssuer)));
//         managementKey[1] = keccak256(abi.encode(address(nexaAuthority)));

//         address tempUser = makeAddr("tempUser");
//         address newIdentity = nexaAuthority.createUserIdentityWithIssuerAsManagerInIdFactory(
//             tempUser, "saltForNewIdentity", managementKey
//         );
//         // Pass the wallet address (tempUser), not the identity contract address (newIdentity)
//         nexaAuthority.registerIdentityToIdentityRegistry(tempUser, 1);
//         assertEq(nexaAuthority.contains(tempUser), true);
//         vm.stopPrank();
//     }

//     //addAgentToIdentityRegistry
//     function testAddAgentToIdentityRegistry() public {
//         vm.startPrank(admin);
//         nexaAuthority.addAgentToIdentityRegistry(authorityAgent);
//         vm.stopPrank();
//     }

//     //removeAgentFromIdentityRegistry
//     function testRemoveAgentFromIdentityRegistry() public {
//         vm.startPrank(admin);
//         nexaAuthority.addAgentToIdentityRegistry(authorityAgent);
//         assertTrue(AgentRoleUpgradeable(nexaAuthority.getIdentityRegistry()).isAgent(authorityAgent));
//         nexaAuthority.removeAgentFromIdentityRegistry(authorityAgent);
//         assertFalse(AgentRoleUpgradeable(nexaAuthority.getIdentityRegistry()).isAgent(authorityAgent));
//         vm.stopPrank();
//     }

//     //addKeyToClaimIssuer
//     function testAddKeyToClaimIssuer() public {
//         vm.startPrank(admin);
//         nexaAuthority.addKeyToClaimIssuer(keccak256(abi.encode(authorityAgent)), 1, 1);
//         vm.stopPrank();
//     }
// }
