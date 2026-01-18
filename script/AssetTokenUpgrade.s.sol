// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import "forge-std/Script.sol";
import "../src/AssetTokenV2.sol";

/**
 * @title UpgradeToV2
 * @dev Foundry script to upgrade an existing AssetTokenV1 proxy to AssetTokenV2.
 * * Execution:
 * forge script script/UpgradeToV2.s.sol --rpc-url <RPC_URL> --private-key <PRIVATE_KEY> --broadcast --verify
 */
contract UpgradeToV2 is Script {
    
    /**
     * @notice Performs the upgrade from V1 to V2.
     * @dev Requirements:
     * - The PROXY address must be the address of the existing deployed proxy.
     */
    function run() external {
        // Environment Setup
        address proxyAddr = vm.envAddress("PROXY");

        vm.startBroadcast();

        // This is the V2 logic contract. It is stateless and will be used by the Proxy via delegatecall.
        AssetTokenV2 newImpl = new AssetTokenV2();
        
        // We cast the proxy address to the V1 interface because 'upgradeToAndCall' 
        // is defined in the V1 logic inherited from UUPSUpgradeable.
        // The second argument ("") is for optional initialization data (e.g., re-initializers).
        AssetTokenV1(proxyAddr).upgradeToAndCall(address(newImpl), "");

        vm.stopBroadcast();
    }
}