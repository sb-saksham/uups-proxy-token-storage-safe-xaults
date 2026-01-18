// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import "forge-std/Test.sol";
import "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";
import "../src/AssetTokenV1.sol";
import "../src/AssetTokenV2.sol";

/**
 * @title AssetTokenUpgradeTest
 * @dev Validates the transition from V1 to V2 implementation via the UUPS proxy.
 */
contract AssetTokenUpgradeTest is Test {
    AssetTokenV1 public proxyV1; 
    AssetTokenV2 public proxyV2;
    
    address public admin = makeAddr("admin");
    address public minter = makeAddr("minter");
    address public user = makeAddr("user");

    /**
     * @dev Deploys V1 and performs initial state changes.
     */
    function setUp() public {
        AssetTokenV1 implV1 = new AssetTokenV1();
        bytes memory initData = abi.encodeWithSelector(
            AssetTokenV1.initialize.selector,
            "Asset Token", "ASSET", 1_000_000 ether, 18, admin, minter
        );
        ERC1967Proxy proxy = new ERC1967Proxy(address(implV1), initData);
        proxyV1 = AssetTokenV1(address(proxy));
        
        vm.prank(minter);
        proxyV1.mint(user, 100 ether);
    }

    /**
     * @notice Tests the complete upgrade flow and functional changes in V2.
     */
    function test_FullUpgradeLifecycle() public {
        AssetTokenV2 implV2 = new AssetTokenV2();
        
        // We call upgradeToAndCall on the PROXY address using the Admin role.
        vm.prank(admin);
        proxyV1.upgradeToAndCall(address(implV2), "");
        
        // The address remains the same, but we use the V2 interface to access new functions.
        proxyV2 = AssetTokenV2(address(proxyV1));

        // These values were set in V1 but must remain same in V2.
        assertEq(proxyV2.balanceOf(user), 100 ether, "Balance lost during upgrade");
        assertEq(proxyV2.decimals(), 18, "Decimals corrupted");
        assertEq(proxyV2.maxSupply(), 1_000_000 ether, "MaxSupply corrupted");

        // Verify pausing of contract
        vm.prank(admin);
        proxyV2.pause();
        assertTrue(proxyV2.paused(), "Pause failed");

        // Transfers should revert when paused
        vm.prank(user);
        vm.expectRevert("PAUSED");
        proxyV2.transfer(makeAddr("receiver"), 10 ether);

        // Testing Unpausing of contract
        vm.prank(admin);
        proxyV2.unpause();
        assertFalse(proxyV2.paused(), "Unpause failed");
        vm.prank(user);
        proxyV2.transfer(makeAddr("receiver"), 10 ether);
        assertEq(proxyV2.balanceOf(user), 90 ether, "Transfer failed after upgrade");
    }
}