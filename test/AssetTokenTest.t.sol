// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import "forge-std/Test.sol";
import "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";
import "../src/AssetTokenV1.sol";

/**
 * @title AssetTokenV1Test
 * @dev Unit tests for AssetTokenV1 focusing on 
 * initialization, minting constraints, and role-based permissions.
 */
contract AssetTokenV1Test is Test {
    AssetTokenV1 public token;
    
    // Test accounts/roles
    address public admin = makeAddr("admin");
    address public minter = makeAddr("minter");
    address public user = makeAddr("user");

    uint256 public constant MAX_SUPPLY = 1000 ether;

    /**
     * @dev Deploys the contract using the UUPS pattern:
     * 1. Deploys the Logic/Implementation contract.
     * 2. Deploys the ERC1967Proxy pointing to the logic.
     * 3. Calls the initialize function through the proxy.
     */
    function setUp() public {
        AssetTokenV1 impl = new AssetTokenV1();
        
        // Prepare initialization data based on AssetTokenV1.initialize signature
        bytes memory initData = abi.encodeWithSelector(
            AssetTokenV1.initialize.selector,
            "Asset Token", 
            "ASSET", 
            MAX_SUPPLY, 
            18, 
            admin, 
            minter
        );
        
        ERC1967Proxy proxy = new ERC1967Proxy(address(impl), initData);
        
        // Wrap the proxy address in the AssetTokenV1 interface
        token = AssetTokenV1(address(proxy));
    }

    // Minting & Supply Tests

    /**
     * @dev Verifies that an address with MINTER_ROLE can successfully mint tokens.
     */
    function test_MintSucceedsAsMinter() public {
        vm.prank(minter); // Next call will be from 'minter' address
        token.mint(user, 100 ether);
        assertEq(token.balanceOf(user), 100 ether);
    }

    /**
     * @dev Verifies that minting above maxSupply must revert.
     */
    function test_Revert_MintExceedsMaxSupply() public {
        vm.prank(minter);
        vm.expectRevert(AssetTokenV1.MaxSupplyExceeded.selector);
        token.mint(user, MAX_SUPPLY + 1);
    }

    /**
     * @dev Verifies non-minters should not be able to mint.
     */
    function test_Revert_MintByNonMinter() public {
        vm.startPrank(user);
        bytes32 minterRole = token.MINTER_ROLE();
        
        // Custom error format: AccessControlUnauthorizedAccount(address,bytes32)
        vm.expectRevert(
            abi.encodeWithSignature("AccessControlUnauthorizedAccount(address,bytes32)", user, minterRole)
        );
        token.mint(user, 1 ether);
        vm.stopPrank();
    }

    /**
     * @dev Verifies sanity check for zero-address minting.
     */
    function test_Revert_MintToZeroAddress() public {
        vm.prank(minter);
        vm.expectRevert(AssetTokenV1.InvalidAddress.selector);
        token.mint(address(0), 1 ether);
    }

    //Role & Governance Tests

    /**
     * @dev Verifies that the admin can adjust the max supply.
     */
    function test_UpdateMaxSupplyAsAdmin() public {
        vm.prank(admin);
        token.updateMaxSupply(5000 ether);
        assertEq(token.maxSupply(), 5000 ether);
    }

    /**
     * @dev Verifies that unauthorized users cannot change global state(maxSupply).
     */
    function test_Revert_UpdateMaxSupplyAsNonAdmin() public {
        vm.prank(user);
        vm.expectRevert(); // Default AccessControl error
        token.updateMaxSupply(5000 ether);
    }

    /**
     * @dev This Test ensures only the admin can trigger a UUPS upgrade.
     */
    function test_Revert_UnauthorizedUpgradeRequest() public {
        AssetTokenV1 newImpl = new AssetTokenV1();
        vm.prank(user);
        
        // upgradeToAndCall is the standard UUPS entry point for upgrades
        vm.expectRevert(); 
        token.upgradeToAndCall(address(newImpl), "");
    }
}