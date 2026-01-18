// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import "forge-std/Script.sol";
import "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";
import "../src/AssetTokenV1.sol";

/**
 * @title AssetTokenV1Deploy
 * @dev Foundry script to deploy AssetTokenV1 behind a UUPS Proxy.
 * * Execution:
 * forge script script/AssetTokenV1Deploy.s.sol --rpc-url <RPC_URL> --private-key <PRIVATE_KEY> --broadcast --verify 
 */
contract AssetTokenV1Deploy is Script {
    
    /**
     * @notice The main entry point for the deployment script.
     * @return The address of the newly deployed ERC1967Proxy.
     */
    function run() external returns (address) {
        // Environment Variable for local chain wallets
        address admin = vm.envAddress("ADMIN");
        address minter = vm.envAddress("MINTER");

        vm.startBroadcast();

        AssetTokenV1 impl = new AssetTokenV1();

        // Encode the 'initialize' function call to be executed by the proxy during deployment.
        bytes memory initData = abi.encodeWithSelector(
            AssetTokenV1.initialize.selector,
            "Asset Token",    // Token Name
            "ASSET",          // Token Symbol
            1_000_000 ether,  // Max Supply (1M tokens)
            18,               // Decimals
            admin,            // DEFAULT_ADMIN_ROLE
            minter            // MINTER_ROLE
        );

        // Pass the implementation address and the encoded data and 
        // then Proxy's constructor will call 'initialize' via delegatecall.
        ERC1967Proxy proxy = new ERC1967Proxy(address(impl), initData);

        vm.stopBroadcast();
        // --- Broadcast End ---

        return address(proxy);
    }
}