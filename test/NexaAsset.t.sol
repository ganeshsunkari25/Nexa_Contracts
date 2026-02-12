// // SPDX-License-Identifier:MIT
// pragma solidity =0.8.17;

// import {Test} from "forge-std/Test.sol";
// import {console} from "forge-std/console.sol";
// import {NexaAssetFactory} from "../src/contracts/Nexa_AssetFactory.sol";
// import {NexaRegistry} from "../src/contracts/Nexa_Registry.sol";
// import {NexaAsset} from "../src/contracts/Nexa_Asset.sol";
// import {NexaAssetManager} from "../src/contracts/Nexa_AssetManager.sol";
// import {NexaOrderManager} from "../src/contracts/Nexa_OrderManager.sol";
// import {NexaSPV} from "../src/contracts/Nexa_SPV.sol";
// import {NexaSPVFactory} from "../src/contracts/Nexa_SPVFactory.sol";
// import "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";
// import {INexaOrderManager} from "../src/interfaces/INexa_OrderManager.sol";
// import {INexaAsset} from "../src/interfaces/INexa_Asset.sol";
// import {Nexa_Authority} from "../src/contracts/Nexa_Authority.sol";
// import {MockModule} from "../Mocks/MockModular.sol";
// import "@erc3643/registry/implementation/IdentityRegistry.sol";
// import "@erc3643/compliance/modular/ModularCompliance.sol";

// contract DeployContracts is Test {
//     NexaAssetFactory public nexaAssetFactory;
//     NexaRegistry public registry;
//     NexaAsset public nexaAsset;
//     NexaAssetManager public nexaAssetManager;
//     NexaOrderManager public nexaOrderManager;
//     NexaSPV public nexaSPV;
//     OwnmaliSPVFactory public ownmaliSPVFactory;
//     Ownmali_Authority public ownmaliAuthority;

//     // address public admin = makeAddr("ADMIN");
//     address admin;
//     uint256 adminPrivateKey;
//     address public assetOwner = makeAddr("ASSET_OWNER");
//     address public userA = makeAddr("USER_A");
//     address public userB = makeAddr("USER_B");
//     address public userC = makeAddr("USER_C");
//     address public userD = makeAddr("USER_D");

//     address public investor = makeAddr("INVESTOR");
//     address public relayer = makeAddr("RELAYER");

//     //user onchainIds
//     address userAOnchainId;
//     address userBOnchainId;
//     address userCOnchainId;
//     address userDOnchainId;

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
//     uint256 public constant TOTAL_SUPPLY = 1000000 * 10 ** 18;
//     bytes32 public constant ASSET_META_CID = keccak256("QmTest");
//     string public constant TOKEN_VERSION = "4.1.3";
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

//         //creating user, userB, userC, userD onchainId in ownmaliauthority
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

//         vm.stopPrank();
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

//     function testInitializedAssetCannotBeInitializedAgain() public {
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

//         (address assetAddr,,) = nexaAssetFactory.deployAsset(params);

//         address identityRegistry = address(NexaAsset(assetAddr).identityRegistry());
//         address compliance = address(NexaAsset(assetAddr).compliance());

//         vm.expectRevert();
//         NexaAsset(assetAddr)
//             .initialize(
//                 ASSET_NAME,
//                 ASSET_SYMBOL,
//                 DECIMALS,
//                 TOTAL_SUPPLY,
//                 identityRegistry,
//                 compliance,
//                 assetOwner,
//                 ASSET_META_CID,
//                 address(ownmaliAssetFactory),
//                 lockUpDuration
//             );

//         vm.stopPrank();
//     }

//     function testInitialMintOnlyAssetFactory() public {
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

//         (address assetAddr, address assetManagerAddr,) = nexaAssetFactory.deployAsset(params);

//         vm.stopPrank();

//         vm.startPrank(address(nexaAssetFactory));
//         NexaAsset(assetAddr).initialMint(assetManagerAddr, 100e18);
//         assertEq(NexaAsset(assetAddr).balanceOf(assetManagerAddr), 100e18 + TOTAL_SUPPLY);

//         vm.stopPrank();
//     }

//     function testCreateAndCompleteOrder() public {
//         (address asset, address assetManagerAddr, address orderMngr) = _deploySPVAndAsset();
//         console.log("asset ", asset);
//         console.log("orderMngr ", orderMngr);
//         vm.startPrank(relayer);
//         uint256 userCreatedOrderAmount = 1e20;
//         (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA,userCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         INexaOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         assertEq(INexaAsset(asset).balanceOf(userA), userCreatedOrderAmount);
//         assertEq(INexaAsset(asset).balanceOf(assetManagerAddr), TOTAL_SUPPLY - userCreatedOrderAmount);
//     }

//     function testUserCannotTransferTokensBeforeLockUpDuration() public {
//         (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
//         console.log("asset ", asset);
//         vm.startPrank(relayer);
//         uint256 userCreatedOrderAmount = 1e20;
//         (uint256 orderId) = INexaOrderManager(orderMngr).createOrder(userA,userCreatedOrderAmount);

//         vm.stopPrank();
//         vm.startPrank(relayer);
//         INexaOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         assertEq(INexaAsset(asset).balanceOf(userA), userCreatedOrderAmount);
//         assertEq(INexaAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userCreatedOrderAmount);
//         vm.startPrank(userA);
//         vm.expectRevert();

//         INexaAsset(asset).transfer(userB, userCreatedOrderAmount);
//         vm.stopPrank();
//     }

//     function testUserCanTransferTokensAfterLockUpDuration() public {
//         (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
//         console.log("asset ", asset);
//         vm.startPrank(relayer);
//         uint256 userCreatedOrderAmount = 1e20;
//         (uint256 orderId) = IOwnmaliOrderManager(orderMngr).createOrder(userA,userCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userCreatedOrderAmount);

//         //userA transfers tokens to userB after lockup duration
//         vm.warp(block.timestamp + lockUpDuration);
//         vm.startPrank(userA);
//         IOwnmaliAsset(asset).transfer(userB, userCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userCreatedOrderAmount - userCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userB), userCreatedOrderAmount);
//         vm.stopPrank();

//         //then userB transfer tokens to userC after lockup duration
//         vm.warp(block.timestamp + lockUpDuration);
//         vm.startPrank(userB);
//         IOwnmaliAsset(asset).transfer(userC, userCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userB), userCreatedOrderAmount - userCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userC), userCreatedOrderAmount);
//         vm.stopPrank();

//         // //then userC transfer tokens to userD after lockup duration
//         vm.warp(block.timestamp + lockUpDuration);
//         vm.startPrank(userC);
//         IOwnmaliAsset(asset).transfer(userD, userCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userC), userCreatedOrderAmount - userCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userD), userCreatedOrderAmount);
//         vm.stopPrank();
//     }

//     function testUserMakePartialTransfer() public {
//         ///User Makes partial transfers to different user after lockup period
//         (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
//         console.log("asset ", asset);
//         vm.startPrank(relayer);
//         uint256 userCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId) = IOwnmaliOrderManager(orderMngr).createOrder(userA,userCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userCreatedOrderAmount);
//         vm.startPrank(userA);
//         //userA transfers half of tokens to userB after lockup duration
//         vm.warp(block.timestamp + lockUpDuration);
//         IOwnmaliAsset(asset).transfer(userB, userCreatedOrderAmount / 2);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userCreatedOrderAmount - userCreatedOrderAmount / 2);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userB), userCreatedOrderAmount / 2);

//         //userA transfers remaining tokens to userB after lockup duration
//         IOwnmaliAsset(asset).transfer(userC, userCreatedOrderAmount / 2);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userCreatedOrderAmount - userCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userC), userCreatedOrderAmount / 2);
//         vm.stopPrank();
//     }

//     function testUserCannotTransferTokensWithoutSufficientBalance() public {
//         ///User Makes partial transfers to different user after lockup period
//         (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
//         console.log("asset ", asset);
//         vm.startPrank(relayer);
//         uint256 userCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId) = IOwnmaliOrderManager(orderMngr).createOrder(userA,userCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userCreatedOrderAmount);
//         vm.startPrank(userA);
//         //userA transfers half of tokens to userB after lockup duration
//         vm.warp(block.timestamp + lockUpDuration);
//         IOwnmaliAsset(asset).transfer(userB, userCreatedOrderAmount / 2);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userCreatedOrderAmount - userCreatedOrderAmount / 2);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userB), userCreatedOrderAmount / 2);

//         //userA transfers remaining tokens to userB after lockup duration
//         IOwnmaliAsset(asset).transfer(userC, userCreatedOrderAmount / 2);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userCreatedOrderAmount - userCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userC), userCreatedOrderAmount / 2);

//         //Revert when userA transfers less than 1 token
//         vm.expectRevert();
//         IOwnmaliAsset(asset).transfer(userD, 1);

//         //Revert when userA transfers more than he has after transferred to other users
//         vm.expectRevert();
//         IOwnmaliAsset(asset).transfer(userD, userCreatedOrderAmount);

//         vm.stopPrank();
//     }

//     ///test fullyUsedTokens should be true when user transfers all tokens
//     function testUserFullyUsedTokensIsFalse() public {
//         ///User Makes partial transfers to different user after lockup period
//         (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
//         console.log("asset ", asset);
//         vm.startPrank(relayer);
//         uint256 userCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId) = IOwnmaliOrderManager(orderMngr).createOrder(userA, userCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userCreatedOrderAmount);
//         vm.startPrank(userA);
//         //userA transfers half of tokens to userB after lockup duration
//         vm.warp(block.timestamp + lockUpDuration);
//         IOwnmaliAsset(asset).transfer(userB, userCreatedOrderAmount / 2); //50 tokens to userB
//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userCreatedOrderAmount - userCreatedOrderAmount / 2);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userB), userCreatedOrderAmount / 2);

//         //userA transfers remaining tokens to userB after lockup duration
//         IOwnmaliAsset(asset).transfer(userC, userCreatedOrderAmount / 2); //50 tokens to userC
//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userCreatedOrderAmount - userCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userC), userCreatedOrderAmount / 2);

//         (
//             uint256 amount,
//             uint256 purchaseTimestamp,
//             uint256 amountRemainingToSpend,
//             bool fullyUsedTokens,
//             address investorAddress,
//             uint256 id
//         ) = IOwnmaliAsset(asset).getUserTransferData(userA, 1);
//         console.log("amount", amount);
//         console.log("purchaseTimestamp", purchaseTimestamp);
//         console.log("amountRemainingToSpend", amountRemainingToSpend);
//         console.log("fullyUsedTokens", fullyUsedTokens);
//         console.log("investor", investorAddress);
//         console.log("id", id);

//         assertEq(amount, userCreatedOrderAmount);
//         assertEq(amountRemainingToSpend, 0);
//         assertEq(fullyUsedTokens, true);
//         assertEq(investorAddress, userA);
//         assertEq(id, 1);

//         vm.stopPrank();
//     }

//     //test user cannot transfer the locked tokens
//     function testUserCannotTransferTheLockedTokens() public {
//         ///User Makes partial transfers to different user after lockup period
//         (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
//         console.log("asset ", asset);
//         vm.startPrank(relayer);
//         uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId) = IOwnmaliOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

//         //after 2 days the userA make another order
//         vm.warp(block.timestamp + 2 days);
//         vm.startPrank(relayer);
//         uint256 userSecondCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId2) = IOwnmaliOrderManager(orderMngr).createOrder(userA, userSecondCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId2);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount + userSecondCreatedOrderAmount);
//         assertEq(
//             IOwnmaliAsset(asset).balanceOf(assetManager),
//             TOTAL_SUPPLY - (userFirstCreatedOrderAmount + userSecondCreatedOrderAmount)
//         );
//         vm.startPrank(userA);
//         //now after lockup period, user wants to send tokens (first order amount and second order amount) to userB
//         vm.warp(block.timestamp + 9 days);
//         vm.expectRevert("Insufficient unlocked balance");
//         IOwnmaliAsset(asset).transfer(userB, userFirstCreatedOrderAmount + userSecondCreatedOrderAmount);

//         vm.stopPrank();
//     }

//     function testUserCanOnlyTransferTheUnlockedTokens() public {
//         (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
//         console.log("asset ", asset);
//         vm.startPrank(relayer);
//         uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId) = IOwnmaliOrderManager(orderMngr).createOrder(userA,userFirstCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

//         vm.startPrank(relayer);
//         //after 2 days the userA make another order
//         vm.warp(block.timestamp + 2 days);
//         uint256 userSecondCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId2) = IOwnmaliOrderManager(orderMngr).createOrder(userA, userSecondCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId2);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount + userSecondCreatedOrderAmount);
//         assertEq(
//             IOwnmaliAsset(asset).balanceOf(assetManager),
//             TOTAL_SUPPLY - (userFirstCreatedOrderAmount + userSecondCreatedOrderAmount)
//         );
//         vm.startPrank(userA);
//         //now after lockup period, userA   send tokens to userB
//         vm.warp(block.timestamp + 9 days);
//         IOwnmaliAsset(asset).transfer(userB, userFirstCreatedOrderAmount);

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userSecondCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userB), userFirstCreatedOrderAmount);

//         vm.warp(block.timestamp + 2 days);
//         IOwnmaliAsset(asset).transfer(userB, userSecondCreatedOrderAmount);

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), 0);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userB), userFirstCreatedOrderAmount + userSecondCreatedOrderAmount);

//         vm.stopPrank();
//     }

//     function testCannotTransferWithoutHavingBalance() public {
//         (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
//         console.log("asset ", asset);
//         vm.startPrank(relayer);
//         uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId) = IOwnmaliOrderManager(orderMngr).createOrder(userA,userFirstCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);
//         vm.startPrank(relayer);
//         //after 2 days the userA make another order
//         vm.warp(block.timestamp + 2 days);
//         uint256 userSecondCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId2) = IOwnmaliOrderManager(orderMngr).createOrder(userA, userSecondCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId2);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount + userSecondCreatedOrderAmount);
//         assertEq(
//             IOwnmaliAsset(asset).balanceOf(assetManager),
//             TOTAL_SUPPLY - (userFirstCreatedOrderAmount + userSecondCreatedOrderAmount)
//         );
//         vm.startPrank(userA);
//         //now after lockup period, userA   send tokens to userB
//         vm.warp(block.timestamp + 9 days);
//         IOwnmaliAsset(asset).transfer(userB, userFirstCreatedOrderAmount);

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userSecondCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userB), userFirstCreatedOrderAmount);

//         vm.warp(block.timestamp + 2 days);
//         IOwnmaliAsset(asset).transfer(userB, userSecondCreatedOrderAmount);

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), 0);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userB), userFirstCreatedOrderAmount + userSecondCreatedOrderAmount);

//         //revert when userA try to transfer without having balance
//         vm.expectRevert();
//         IOwnmaliAsset(asset).transfer(userC, userSecondCreatedOrderAmount);

//         vm.stopPrank();
//     }

//     //test userA got the tokens and approved to userB before lockin period and revert when userB transfers tokens from UserA
//     function testCanApproveBeforeLockinPeriodAndRevertWhenUserBTransfersTokensFromUserA() public {
//         (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
//         console.log("asset ", asset);
//         vm.startPrank(relayer);
//         uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId) = IOwnmaliOrderManager(orderMngr).createOrder(userA,userFirstCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);
//         vm.startPrank(userA);
//         //now the userA approves tokens to userB
//         IOwnmaliAsset(asset).approve(userB, userFirstCreatedOrderAmount);

//         assertEq(IOwnmaliAsset(asset).allowance(userA, userB), userFirstCreatedOrderAmount);

//         vm.stopPrank();

//         //Revert when userB try to transfer tokens from userA
//         vm.startPrank(userB);
//         vm.expectRevert();
//         IOwnmaliAsset(asset).transferFrom(userA, userB, userFirstCreatedOrderAmount);
//         vm.stopPrank();

//         //revert even after 10 days(before lockup period) userB try to transfer tokens from userA
//         vm.warp(block.timestamp + 10 days);
//         vm.startPrank(userB);
//         vm.expectRevert();
//         IOwnmaliAsset(asset).transferFrom(userA, userB, userFirstCreatedOrderAmount);
//         vm.stopPrank();
//     }

//     function testCanApproveBeforeLockupPeriodAndUserBTransfersTokensFromUserAAfterLockupPeriod() public {
//         (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
//         console.log("asset ", asset);
//         vm.startPrank(relayer);
//         uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId) = IOwnmaliOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);
//         vm.startPrank(userA);
//         //now the userA approves tokens to userB
//         IOwnmaliAsset(asset).approve(userB, userFirstCreatedOrderAmount);

//         assertEq(IOwnmaliAsset(asset).allowance(userA, userB), userFirstCreatedOrderAmount);

//         vm.stopPrank();

//         vm.warp(block.timestamp + lockUpDuration);

//         //Revert when userB try to transfer tokens from userA
//         vm.startPrank(userB);

//         IOwnmaliAsset(asset).transferFrom(userA, userB, userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), 0);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userB), userFirstCreatedOrderAmount);
//         vm.stopPrank();
//     }

//     //test all view functions
//     function testGetFunctionsOfAsset() public {
//         (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
//         vm.startPrank(relayer);
//         uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId) = IOwnmaliOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

//         //get Metadata
//         assertEq(IOwnmaliAsset(asset).name(), ASSET_NAME);
//         assertEq(IOwnmaliAsset(asset).symbol(), ASSET_SYMBOL);
//         assertEq(IOwnmaliAsset(asset).decimals(), 18);
//         assertEq(IOwnmaliAsset(asset).totalSupply(), TOTAL_SUPPLY);
//         assertEq(IOwnmaliAsset(asset).getLockUpDuration(), lockUpDuration);
//         assertEq(IOwnmaliAsset(asset).getAssetOwner(), assetOwner);
//         assertEq(IOwnmaliAsset(asset).getOrderManager(), orderMngr);
//         assertEq(IOwnmaliAsset(asset).getAssetManager(), assetManager);
//         assertEq(IOwnmaliAsset(asset).getMetaCID(), ASSET_META_CID);

//         assertEq(IOwnmaliAsset(asset).allowance(userA, userB), 0);
//         assertEq(IOwnmaliAsset(asset).identityRegistry(), ownmaliAuthority.getIdentityRegistry());
//         assertEq(IOwnmaliAsset(asset).compliance(), ownmaliAssetFactory.getAssetModularCompliance(asset));
//         assertEq(IOwnmaliAsset(asset).paused(), false);
//         assertEq(IOwnmaliAsset(asset).isFrozen(userA), false);
//         assertEq(IOwnmaliAsset(asset).getFrozenTokens(userA), 0);
//         assertEq(IOwnmaliAsset(asset).decimals(), 18);
//         assertEq(IOwnmaliAsset(asset).name(), ASSET_NAME);
//         assertEq(IOwnmaliAsset(asset).symbol(), ASSET_SYMBOL);
//         assertEq(IOwnmaliAsset(asset).onchainID(), ownmaliAuthority.getIdentityInIdFactory(asset));
//         assertEq(IOwnmaliAsset(asset).version(), TOKEN_VERSION);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).getSPV(), ownmaliAssetFactory.getAssetSPV(asset));

//         uint256[] memory transferIds = IOwnmaliAsset(asset).getUserTransferIds(userA);
//         console.log("TransferId of UserA", transferIds[0]);

//         (
//             uint256 amount,
//             uint256 purchaseTimestamp,
//             uint256 amountRemainingToSpend,
//             bool fullyUsedTokens,
//             address investorAddress,
//             uint256 id
//         ) = IOwnmaliAsset(asset).getUserTransferData(userA, transferIds[0]);
//         console.log("amount", amount);
//         console.log("purchaseTimestamp", purchaseTimestamp);
//         console.log("amountRemainingToSpend", amountRemainingToSpend);
//         console.log("fullyUsedTokens", fullyUsedTokens);
//         console.log("investor", investorAddress);
//         console.log("id", id);
//     }

//     //test without allowance from userA, userB cant transfer tokens from userA
//     function testWithoutAllowanceFromUserAUserBCantTransferTokensFromUserA() public {
//         (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
//         console.log("asset ", asset);
//         vm.startPrank(relayer);
//         uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId) = IOwnmaliOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

//         vm.stopPrank();

//         vm.warp(block.timestamp + lockUpDuration);

//         //Revert when userB try to transfer tokens from userA
//         vm.startPrank(userB);
//         vm.expectRevert();
//         IOwnmaliAsset(asset).transferFrom(userA, userB, userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userB), 0);
//         vm.stopPrank();
//     }

//     //test user got the token on lockupDuration of 12 days and admin changed it to 9 days. Then user can transfer tokens after 9 days
//     function testUpdateLockUpDurationFunctionality() public {
//         (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
//         console.log("asset ", asset);
//         vm.startPrank(relayer);
//         uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId) = IOwnmaliOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

//         vm.startPrank(assetOwner);
//         IOwnmaliAsset(asset).updateLockUpDuration(9 days);
//         vm.stopPrank();

//         vm.warp(block.timestamp + 9 days);

//         vm.startPrank(userA);
//         IOwnmaliAsset(asset).transfer(userB, userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), 0);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userB), userFirstCreatedOrderAmount);
//         vm.stopPrank();
//     }

//     function testEveryUserCanTransferTokensAfterLockUpDuration() public {
//         (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
//         console.log("asset ", asset);
//         vm.startPrank(relayer);
//         uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId) = IOwnmaliOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

//         vm.startPrank(assetOwner);
//         IOwnmaliAsset(asset).updateLockUpDuration(9 days);
//         vm.stopPrank();

//         vm.warp(block.timestamp + 9 days);

//         vm.startPrank(userA);
//         IOwnmaliAsset(asset).transfer(userB, userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), 0);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userB), userFirstCreatedOrderAmount);
//         vm.stopPrank();

//         vm.warp(block.timestamp + 9 days);

//         vm.startPrank(userB);
//         IOwnmaliAsset(asset).transfer(userA, userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userB), 0);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
//         vm.stopPrank();
//     }

//     //test cannot transfer before newly updated lockup duration
//     function testCannotTransferBeforeNewlyUpdatedLockupDuration() public {
//         (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
//         console.log("asset ", asset);
//         vm.startPrank(relayer);
//         uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId) = IOwnmaliOrderManager(orderMngr).createOrder(userA,userFirstCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

//         vm.stopPrank();

//         vm.startPrank(assetOwner);
//         IOwnmaliAsset(asset).updateLockUpDuration(7 days);
//         vm.stopPrank();

//         vm.warp(block.timestamp + 6 days);

//         vm.startPrank(userA);
//         vm.expectRevert();
//         IOwnmaliAsset(asset).transfer(userB, userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userB), 0);
//         vm.stopPrank();
//     }

//     //test all admin functions
//     function testAllAdminFunctions() public {
//         (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
//         console.log("asset ", asset);

//         vm.startPrank(relayer);
//         uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId) = IOwnmaliOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

//         vm.startPrank(assetOwner);
//         //updateLockUpDuration
//         IOwnmaliAsset(asset).updateLockUpDuration(9 days);
//         assertEq(IOwnmaliAsset(asset).getLockUpDuration(), 9 days);

//         //setName
//         IOwnmaliAsset(asset).setName("New Name");
//         assertEq(IOwnmaliAsset(asset).name(), "New Name");

//         //setSymbol
//         IOwnmaliAsset(asset).setSymbol("New Symbol");
//         assertEq(IOwnmaliAsset(asset).symbol(), "New Symbol");

//         //setOnchainID
//         IOwnmaliAsset(asset).setOnchainID(address(1));
//         assertEq(IOwnmaliAsset(asset).onchainID(), address(1));

//         //pause
//         IOwnmaliAsset(asset).pause();
//         assertEq(IOwnmaliAsset(asset).paused(), true);

//         //unpause
//         IOwnmaliAsset(asset).unpause();
//         assertEq(IOwnmaliAsset(asset).paused(), false);

//         //updateMetadata
//         IOwnmaliAsset(asset).updateMetaCID("New Metadata");
//         assertEq(IOwnmaliAsset(asset).getMetaCID(), "New Metadata");

//         //forceUnlock
//         IOwnmaliAsset(asset)
//             .forceUnlock(userFirstCreatedOrderAmount, 11 days, userFirstCreatedOrderAmount, false, userA, 1);
//         assertEq(IOwnmaliAsset(asset).getUserTransferIds(userA)[0], 1);

//         //setIdentityRegistry
//         address identityRegistryHere = address(new IdentityRegistry());
//         IOwnmaliAsset(asset).setIdentityRegistry(identityRegistryHere);
//         assertEq(IOwnmaliAsset(asset).identityRegistry(), identityRegistryHere);

//         //setCompliance
//         address complianceHere = address(new ModularCompliance());
//         IOwnmaliAsset(asset).setCompliance(complianceHere);
//         assertEq(IOwnmaliAsset(asset).compliance(), complianceHere);

//         vm.stopPrank();
//     }

//     function testUnAuthorizedCannotCallAdminFunctions() public {
//         (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
//         console.log("asset ", asset);

//         vm.startPrank(relayer);
//         uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId) = IOwnmaliOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

//         vm.startPrank(userC);
//         //updateLockUpDuration
//         vm.expectRevert();
//         IOwnmaliAsset(asset).updateLockUpDuration(9 days);

//         //setName
//         vm.expectRevert();

//         IOwnmaliAsset(asset).setName("New Name");

//         //setSymbol
//         vm.expectRevert();

//         IOwnmaliAsset(asset).setSymbol("New Symbol");

//         //setOnchainID
//         vm.expectRevert();

//         IOwnmaliAsset(asset).setOnchainID(address(1));

//         //pause
//         vm.expectRevert();

//         IOwnmaliAsset(asset).pause();

//         //unpause
//         vm.expectRevert();

//         IOwnmaliAsset(asset).unpause();

//         //updateMetadata
//         vm.expectRevert();

//         IOwnmaliAsset(asset).updateMetaCID("New Metadata");

//         //forceUnlock
//         vm.expectRevert();

//         IOwnmaliAsset(asset)
//             .forceUnlock(userFirstCreatedOrderAmount, 11 days, userFirstCreatedOrderAmount, false, userA, 1);

//         //setIdentityRegistry
//         vm.expectRevert();

//         IOwnmaliAsset(asset).setIdentityRegistry(address(1));

//         //setCompliance
//         vm.expectRevert();

//         IOwnmaliAsset(asset).setCompliance(address(1));

//         vm.stopPrank();
//     }

//     //test can't mint any tokens when token is deployed.
//     function testCanMintTokensWhenTokenIsDeployed() public {
//         (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
//         console.log("asset ", asset);

//         vm.startPrank(relayer);
//         uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId) = IOwnmaliOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

//         vm.startPrank(assetOwner);
//         IOwnmaliAsset(asset).mint(userA, 1e20);
//         vm.stopPrank();
//     }

//     //test burning functionality
//     function testBurningFunctionality() public {
//         (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
//         console.log("asset ", asset);

//         vm.startPrank(relayer);
//         uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId) = IOwnmaliOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

//         vm.startPrank(assetOwner);
//         IOwnmaliAsset(asset).burn(userA, 1e20);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), 0);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);
//         vm.stopPrank();
//     }

//     //test frozen functionality
//     //frozen wallets should not be able to transfer tokens
//     function testFrozenFunctionality() public {
//         (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
//         console.log("asset ", asset);

//         vm.startPrank(relayer);
//         uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId) = IOwnmaliOrderManager(orderMngr).createOrder(userA,userFirstCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

//         vm.startPrank(assetOwner);
//         IOwnmaliAsset(asset).setAddressFrozen(userA, true);
//         assertEq(IOwnmaliAsset(asset).isFrozen(userA), true);
//         vm.stopPrank();

//         vm.warp(block.timestamp + lockUpDuration);

//         vm.startPrank(userA);
//         vm.expectRevert();
//         IOwnmaliAsset(asset).transfer(userB, 1e20);
//         vm.stopPrank();
//     }

//     //test frozen wallet address cannot make an order
//     function testFrozenWalletCannotMakeOrder() public {
//         (address asset,, address orderMngr) = _deploySPVAndAsset();
//         console.log("asset ", asset);

//         vm.startPrank(assetOwner);
//         IOwnmaliAsset(asset).setAddressFrozen(userA, true);
//         assertEq(IOwnmaliAsset(asset).isFrozen(userA), true);
//         vm.stopPrank();

//         vm.startPrank(relayer);
//         uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId) = IOwnmaliOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
//         vm.stopPrank();
//         vm.expectRevert();

//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         vm.stopPrank();
//     }

//     //test freeze partial tokens
//     function testFreezePartialTokens() public {
//         (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
//         console.log("asset ", asset);

//         vm.startPrank(relayer);
//         uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId) = IOwnmaliOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

//         vm.startPrank(assetOwner);
//         IOwnmaliAsset(asset).freezePartialTokens(userA, userFirstCreatedOrderAmount / 2);
//         vm.stopPrank();

//         vm.warp(block.timestamp + lockUpDuration);

//         //cannot transfer frozen tokens
//         vm.startPrank(userA);
//         vm.expectRevert();
//         IOwnmaliAsset(asset).transfer(userB, 1e20);
//         vm.stopPrank();

//         //can transfer unfrozen tokens
//         vm.startPrank(userA);
//         IOwnmaliAsset(asset).transfer(userB, userFirstCreatedOrderAmount / 2);
//         vm.stopPrank();
//     }

//     //test unfreeze partial tokens
//     function testUnfreezePartialTokens() public {
//         (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
//         console.log("asset ", asset);

//         vm.startPrank(relayer);
//         uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId) = IOwnmaliOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

//         vm.startPrank(assetOwner);
//         IOwnmaliAsset(asset).freezePartialTokens(userA, userFirstCreatedOrderAmount / 2);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).getFrozenTokens(userA), userFirstCreatedOrderAmount / 2);

//         vm.warp(block.timestamp + lockUpDuration);

//         //cannot transfer frozen tokens
//         vm.startPrank(userA);
//         vm.expectRevert();
//         IOwnmaliAsset(asset).transfer(userB, 1e20);
//         vm.stopPrank();

//         //can transfer unfrozen tokens
//         vm.startPrank(userA);
//         IOwnmaliAsset(asset).transfer(userB, userFirstCreatedOrderAmount / 2);
//         vm.stopPrank();

//         vm.startPrank(assetOwner);
//         IOwnmaliAsset(asset).unfreezePartialTokens(userA, userFirstCreatedOrderAmount / 2);
//         vm.stopPrank();

//         //can transfer unfrozen tokens
//         vm.startPrank(userA);
//         IOwnmaliAsset(asset).transfer(userB, userFirstCreatedOrderAmount / 2);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).getFrozenTokens(userA), 0);
//     }

//     //test burn with frozen functionality
//     function testBurnWithFrozen() public {
//         (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
//         console.log("asset ", asset);

//         vm.startPrank(relayer);
//         uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId) = IOwnmaliOrderManager(orderMngr).createOrder(userA,userFirstCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

//         vm.startPrank(assetOwner);
//         IOwnmaliAsset(asset).freezePartialTokens(userA, userFirstCreatedOrderAmount / 2);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).getFrozenTokens(userA), userFirstCreatedOrderAmount / 2);

//         vm.startPrank(assetOwner);
//         IOwnmaliAsset(asset).burn(userA, userFirstCreatedOrderAmount / 2);
//         vm.stopPrank();
//     }

//     //test can burn more than frozen tokens
//     function testBurnMoreThanFrozenTokens() public {
//         (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
//         console.log("asset ", asset);

//         vm.startPrank(relayer);
//         uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId) = IOwnmaliOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

//         vm.startPrank(assetOwner);
//         IOwnmaliAsset(asset).freezePartialTokens(userA, userFirstCreatedOrderAmount / 2);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).getFrozenTokens(userA), userFirstCreatedOrderAmount / 2);

//         vm.startPrank(assetOwner);
//         IOwnmaliAsset(asset).burn(userA, userFirstCreatedOrderAmount);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).getFrozenTokens(userA), 0);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), 0);
//     }

//     //test burn with frozen functionality and unfrozen functionality
//     function testBurnWithFrozenAndUnfreeze() public {
//         (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
//         console.log("asset ", asset);

//         vm.startPrank(relayer);
//         uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId) = IOwnmaliOrderManager(orderMngr).createOrder(userA,userFirstCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

//         vm.startPrank(assetOwner);
//         IOwnmaliAsset(asset).freezePartialTokens(userA, userFirstCreatedOrderAmount / 2);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).getFrozenTokens(userA), userFirstCreatedOrderAmount / 2);

//         vm.startPrank(assetOwner);
//         IOwnmaliAsset(asset).unfreezePartialTokens(userA, userFirstCreatedOrderAmount / 2);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).getFrozenTokens(userA), 0);

//         vm.startPrank(assetOwner);
//         IOwnmaliAsset(asset).burn(userA, userFirstCreatedOrderAmount);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), 0);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);
//     }

//     //test assetOwner doesnt have any transferIds
//     function testAssetOwnerDoesntHaveTransferIds() public {
//         (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
//         console.log("asset ", asset);

//         vm.startPrank(relayer);
//         uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId) = IOwnmaliOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

//         uint256[] memory trasnferIds = IOwnmaliAsset(asset).getUserTransferIds(assetOwner);

//         assertEq(trasnferIds.length, 0);
//     }

//     //when paused tokens cannot be transferred
//     function testTransferPaused() public {
//         (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
//         console.log("asset ", asset);

//         vm.startPrank(relayer);
//         uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId) = IOwnmaliOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

//         vm.startPrank(assetOwner);
//         IOwnmaliAsset(asset).pause();
//         vm.stopPrank();

//         vm.startPrank(userA);
//         vm.expectRevert();
//         IOwnmaliAsset(asset).transfer(userB, 1e20);
//         vm.stopPrank();

//         vm.startPrank(relayer);
//         (uint256 orderId2) = IOwnmaliOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
//         vm.stopPrank();
//         vm.expectRevert();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId2);
//         vm.stopPrank();
//     }

//     //test can transfer after token unpaused
//     function testTransferAfterTokenUnpaused() public {
//         (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
//         console.log("asset ", asset);

//         vm.startPrank(relayer);
//         uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId) = IOwnmaliOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

//         vm.warp(block.timestamp + lockUpDuration);

//         vm.startPrank(assetOwner);
//         IOwnmaliAsset(asset).pause();
//         vm.stopPrank();

//         vm.startPrank(userA);
//         vm.expectRevert();
//         IOwnmaliAsset(asset).transfer(userB, 1e20);
//         vm.stopPrank();

//         vm.startPrank(relayer);
//         (uint256 orderId2) = IOwnmaliOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
//         vm.expectRevert();
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId2);
//         vm.stopPrank();

//         vm.startPrank(assetOwner);
//         IOwnmaliAsset(asset).unpause();
//         vm.stopPrank();

//         vm.startPrank(userA);
//         IOwnmaliAsset(asset).transfer(userB, 1e20);
//         vm.stopPrank();

//         vm.startPrank(relayer);
//         (uint256 orderId3) = IOwnmaliOrderManager(orderMngr).createOrder(userA,userFirstCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId3);
//         vm.stopPrank();
//     }

//     //test batch freeze and unfreeze functionality

//     function testBatchFreezeAndUnfreeze() public {
//         (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
//         console.log("asset ", asset);

//         vm.startPrank(relayer);
//         uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId) = IOwnmaliOrderManager(orderMngr).createOrder(userA,userFirstCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

//         vm.startPrank(relayer);
//         uint256 userSecondCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId2) = IOwnmaliOrderManager(orderMngr).createOrder(userB,userSecondCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId2);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userB), userSecondCreatedOrderAmount);
//         assertEq(
//             IOwnmaliAsset(asset).balanceOf(assetManager),
//             TOTAL_SUPPLY - userFirstCreatedOrderAmount - userSecondCreatedOrderAmount
//         );

//         vm.warp(block.timestamp + lockUpDuration);

//         address[] memory userAddresses = new address[](2);
//         userAddresses[0] = userA;
//         userAddresses[1] = userB;

//         uint256[] memory amounts = new uint256[](2);
//         amounts[0] = userFirstCreatedOrderAmount;
//         amounts[1] = userFirstCreatedOrderAmount;

//         vm.startPrank(assetOwner);
//         IOwnmaliAsset(asset).batchFreezePartialTokens(userAddresses, amounts);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).getFrozenTokens(userA), userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).getFrozenTokens(userB), userFirstCreatedOrderAmount);

//         vm.startPrank(userA);
//         vm.expectRevert();
//         IOwnmaliAsset(asset).transfer(userB, 1e20);
//         vm.stopPrank();

//         vm.startPrank(userB);
//         vm.expectRevert();
//         IOwnmaliAsset(asset).transfer(userA, 1e20);
//         vm.stopPrank();

//         vm.startPrank(assetOwner);
//         IOwnmaliAsset(asset).batchUnfreezePartialTokens(userAddresses, amounts);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).getFrozenTokens(userA), 0);
//         assertEq(IOwnmaliAsset(asset).getFrozenTokens(userB), 0);

//         vm.startPrank(userA);
//         IOwnmaliAsset(asset).transfer(userB, 1e20);
//         vm.stopPrank();

//         vm.startPrank(userB);
//         IOwnmaliAsset(asset).transfer(userA, 1e20);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userB), userFirstCreatedOrderAmount);
//     }

//     //test batch set addresses frozen

//     function testSetAddressesFrozen() public {
//         (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
//         console.log("asset ", asset);

//         vm.startPrank(relayer);
//         uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId) = IOwnmaliOrderManager(orderMngr).createOrder(userA,userFirstCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

//         vm.warp(block.timestamp + lockUpDuration);

//         address[] memory userAddresses = new address[](2);
//         userAddresses[0] = userA;
//         userAddresses[1] = userB;

//         bool[] memory freeze = new bool[](2);
//         freeze[0] = true;
//         freeze[1] = true;

//         vm.startPrank(assetOwner);
//         IOwnmaliAsset(asset).batchSetAddressFrozen(userAddresses, freeze);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).isFrozen(userA), true);
//         assertEq(IOwnmaliAsset(asset).isFrozen(userB), true);
//     }

//     //test batch mint
//     function testBatchMint() public {
//         (address asset,,) = _deploySPVAndAsset();
//         console.log("asset ", asset);

//         address[] memory addresses = new address[](2);
//         addresses[0] = userA;
//         addresses[1] = userB;

//         uint256[] memory amounts = new uint256[](2);
//         amounts[0] = 1e20;
//         amounts[1] = 1e20;

//         vm.startPrank(assetOwner);
//         IOwnmaliAsset(asset).batchMint(addresses, amounts);
//         vm.stopPrank();
//     }
//     // test batch burn

//     function testBatchBurn() public {
//         (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
//         console.log("asset ", asset);

//         vm.startPrank(relayer);
//         uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId) = IOwnmaliOrderManager(orderMngr).createOrder(userA,userFirstCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

//         vm.startPrank(relayer);
//         uint256 userSecondCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId2) = IOwnmaliOrderManager(orderMngr).createOrder(userB, userSecondCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId2);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userB), userSecondCreatedOrderAmount);
//         assertEq(
//             IOwnmaliAsset(asset).balanceOf(assetManager),
//             TOTAL_SUPPLY - userFirstCreatedOrderAmount - userSecondCreatedOrderAmount
//         );

//         address[] memory addresses = new address[](2);
//         addresses[0] = userA;
//         addresses[1] = userB;

//         uint256[] memory amounts = new uint256[](2);
//         amounts[0] = 1e20;
//         amounts[1] = 1e20;

//         vm.startPrank(assetOwner);
//         IOwnmaliAsset(asset).batchBurn(addresses, amounts);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), 0);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userB), 0);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - 2e20);
//     }

//     // test increase allowance
//     function testIncreaseAllowance() public {
//         (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
//         console.log("asset ", asset);

//         vm.startPrank(relayer);
//         uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId) = IOwnmaliOrderManager(orderMngr).createOrder(userA,userFirstCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

//         vm.warp(block.timestamp + lockUpDuration);

//         vm.startPrank(userA);
//         IOwnmaliAsset(asset).increaseAllowance(userB, 1e20);
//         assertEq(IOwnmaliAsset(asset).allowance(userA, userB), 1e20);
//         vm.stopPrank();

//         vm.startPrank(userB);
//         IOwnmaliAsset(asset).transferFrom(userA, userB, 1e20);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userB), 1e20);
//         vm.stopPrank();
//     }
//     //decrease allowance

//     function testDecreaseAllowance() public {
//         (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
//         console.log("asset ", asset);

//         vm.startPrank(relayer);
//         uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId) = IOwnmaliOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

//         vm.warp(block.timestamp + lockUpDuration);

//         vm.startPrank(userA);
//         IOwnmaliAsset(asset).increaseAllowance(userB, 1e20);
//         assertEq(IOwnmaliAsset(asset).allowance(userA, userB), 1e20);
//         vm.stopPrank();

//         vm.startPrank(userA);
//         IOwnmaliAsset(asset).decreaseAllowance(userB, 1e20);
//         assertEq(IOwnmaliAsset(asset).allowance(userA, userB), 0);
//         vm.stopPrank();

//         vm.startPrank(userB);
//         vm.expectRevert();
//         IOwnmaliAsset(asset).transferFrom(userA, userB, 1e20);
//         vm.stopPrank();
//     }
//     //batch transfer

//     function testBatchTransfer() public {
//         (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
//         console.log("asset ", asset);

//         vm.startPrank(relayer);
//         uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId) = IOwnmaliOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

//         vm.warp(block.timestamp + lockUpDuration);

//         address[] memory userAddresses = new address[](2);
//         userAddresses[0] = userB;
//         userAddresses[1] = userC;

//         uint256[] memory amounts = new uint256[](2);
//         amounts[0] = userFirstCreatedOrderAmount / 2;
//         amounts[1] = userFirstCreatedOrderAmount / 2;

//         vm.startPrank(userA);
//         IOwnmaliAsset(asset).batchTransfer(userAddresses, amounts);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userB), userFirstCreatedOrderAmount / 2);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userC), userFirstCreatedOrderAmount / 2);
//         vm.stopPrank();
//     }

//     //forced transfer
//     function testForcedTransfer() public {
//         (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
//         console.log("asset ", asset);

//         vm.startPrank(relayer);
//         uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId) = IOwnmaliOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

//         vm.stopPrank();
//         vm.warp(block.timestamp + lockUpDuration);

//         vm.startPrank(assetOwner);
//         IOwnmaliAsset(asset).freezePartialTokens(userA, userFirstCreatedOrderAmount / 2);
//         IOwnmaliAsset(asset).forcedTransfer(userA, userB, userFirstCreatedOrderAmount - 10e18);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userB), 90e18);
//         assertEq(IOwnmaliAsset(asset).getFrozenTokens(userA), 10e18);
//         vm.stopPrank();
//     }
//     //batch forced transfer

//     function testBatchForcedTransfer() public {
//         (address asset, address assetManager, address orderMngr) = _deploySPVAndAsset();
//         console.log("asset ", asset);

//         vm.startPrank(relayer);
//         uint256 userFirstCreatedOrderAmount = 1e20; //100 tokens
//         (uint256 orderId) = IOwnmaliOrderManager(orderMngr).createOrder(userA, userFirstCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - userFirstCreatedOrderAmount);

//         vm.startPrank(relayer);

//         (uint256 orderId2) = IOwnmaliOrderManager(orderMngr).createOrder(userB, userFirstCreatedOrderAmount);
//         vm.stopPrank();
//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId2);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userFirstCreatedOrderAmount);
//         assertEq(IOwnmaliAsset(asset).balanceOf(assetManager), TOTAL_SUPPLY - 2 * userFirstCreatedOrderAmount);

//         vm.warp(block.timestamp + lockUpDuration);

//         address[] memory userFromAddresses = new address[](2);
//         userFromAddresses[0] = userA;
//         userFromAddresses[1] = userB;

//         address[] memory userToAddresses = new address[](2);
//         userToAddresses[0] = userC;
//         userToAddresses[1] = userD;

//         uint256[] memory amounts = new uint256[](2);
//         amounts[0] = userFirstCreatedOrderAmount - 10e18; //90e18
//         amounts[1] = userFirstCreatedOrderAmount - 10e18; //90e18

//         vm.startPrank(assetOwner);
//         IOwnmaliAsset(asset).freezePartialTokens(userA, userFirstCreatedOrderAmount / 2);
//         IOwnmaliAsset(asset).freezePartialTokens(userB, userFirstCreatedOrderAmount / 2);
//         IOwnmaliAsset(asset).batchForcedTransfer(userFromAddresses, userToAddresses, amounts);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userC), 90e18);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userD), 90e18);
//         assertEq(IOwnmaliAsset(asset).getFrozenTokens(userA), 10e18);
//         assertEq(IOwnmaliAsset(asset).getFrozenTokens(userB), 10e18);
//         vm.stopPrank();
//     }

//     function testUpgradeDeployedAsset() public {
//         (address asset,,) = _deploySPVAndAsset();
//         console.log("asset ", asset);
//         vm.startPrank(assetOwner);
//         address newImpl = address(new OwnmaliAsset());
//         OwnmaliAsset(asset).upgradeTo(newImpl);
//         vm.stopPrank();
//     }

//     function testRecoveryAddress() public {
//         (address asset, address assetManagerAddr, address orderMngr) = _deploySPVAndAsset();

//         // Step 1: Give userA some tokens
//         vm.startPrank(relayer);
//         uint256 userCreatedOrderAmount = 1e20; // 100 tokens
//         (uint256 orderId) = IOwnmaliOrderManager(orderMngr).createOrder(userA, userCreatedOrderAmount);
//         vm.stopPrank();

//         vm.startPrank(relayer);
//         IOwnmaliOrderManager(orderMngr).completeOrder(orderId);
//         vm.stopPrank();

//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), userCreatedOrderAmount);

//         // Step 2: Create a NEW wallet for recovery (not already registered)
//         address newWallet = makeAddr("NEW_WALLET");

//         // Step 3: Add newWallet as management key (purpose=1) to userA's onchainID
//         bytes32 newWalletKey = keccak256(abi.encode(newWallet));

//         vm.startPrank(admin);
//         ownmaliAuthority.addKeyToIdentity(userA, newWalletKey, 1, 1); // purpose=1 (management), type=1 (ECDSA)
//         vm.stopPrank();

//         // Step 4: Perform recovery
//         vm.startPrank(assetOwner);
//         bool success = IOwnmaliAsset(asset).recoveryAddress(userA, newWallet, userAOnchainId);
//         vm.stopPrank();

//         // Verify results
//         assertTrue(success);
//         assertEq(IOwnmaliAsset(asset).balanceOf(userA), 0);
//         assertEq(IOwnmaliAsset(asset).balanceOf(newWallet), userCreatedOrderAmount);

//         // Verify old wallet identity was deleted and new wallet is registered
//         assertFalse(ownmaliAuthority.contains(userA));
//         assertTrue(ownmaliAuthority.contains(newWallet));
//     }

//     function testIdentityRegistryViewFunction() public {
//         (address asset,,) = _deploySPVAndAsset();

//         // identityRegistry() should return same as getIdentityRegistry()
//         assertTrue(address(IOwnmaliAsset(asset).identityRegistry())!= address(0));
//     }

//     function testComplianceViewFunction() public {
//         (address asset,,) = _deploySPVAndAsset();

//         // compliance() should return same as getCompliance()
//         assertTrue(address(IOwnmaliAsset(asset).compliance())!= address(0));
//     }
// }

