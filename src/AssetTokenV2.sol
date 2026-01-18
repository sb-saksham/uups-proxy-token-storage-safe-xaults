// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import {AssetTokenV1} from "./AssetTokenV1.sol";

/**
 * @title AssetTokenV2
 * @dev Extension of AssetTokenV1 adding Pausable functionality via Namespaced Storage.
 */
contract AssetTokenV2 is AssetTokenV1 {
    
    // Events
    event Paused(address indexed by);
    event Unpaused(address indexed by);

    /**
     * @dev Extended storage structure. 
     * IMPORTANT: The order of maxSupply and decimals or any other variables must remain identical to V1.
     * We replace one uint256 slot from the __reserved array with our new state.
     */
    struct AssetTokenStorageV2 {
        uint256 maxSupply; // Index 0: Matches V1
        uint8 decimals;    // Index 1: Matches V1

        /** * @dev New state variable in V2. 
         * Occupies the space previously held by the start of the V1 __reserved array.
         */
        bool paused;

        /**
         * @dev Decremented from 50 (V1) to 49 (V2) to maintain the exact same 
         * total storage footprint for this namespace.
         */
        uint256[49] __reserved;
    }

    /**
     * @dev Internal helper to access the SAME storage slot as V1 but cast to the V2 struct.
     * This allows V2 logic to see the old data (maxSupply) and the new data (paused).
     */
    function _getAssetTokenStorageV2() internal pure returns (AssetTokenStorageV2 storage $) {
        bytes32 slot = ASSET_TOKEN_STORAGE_LOCATION; // Inherited from V1
        assembly {
            $.slot := slot
        }
    }

    /**
     * @notice Returns the current pause status of the token.
     */
    function paused() public view returns (bool) {
        return _getAssetTokenStorageV2().paused;
    }

    /**
     * @notice Halts all token transfers, minting, and burning.
     * @dev Requirements: Caller must have DEFAULT_ADMIN_ROLE.
     */
    function pause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _getAssetTokenStorageV2().paused = true;
        emit Paused(msg.sender);
    }

    /**
     * @notice Resumes all token activity.
     * @dev Requirements: Caller must have DEFAULT_ADMIN_ROLE.
     */
    function unpause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _getAssetTokenStorageV2().paused = false;
        emit Unpaused(msg.sender);
    }

    /**
     * @dev Hook that is called before any transfer of tokens(also before minting and burning).
     * Overrides the OpenZeppelin ERC20 _update function.
     * * @custom:requirement Reverts if the contract is paused.
     */
    function _update(address from, address to, uint256 value) internal override {
        if (paused()) revert("PAUSED");
        
        // Call the parent implementation to execute the transfer
        super._update(from, to, value);
    }

    /**
     * @dev Additional gap for V2 to prevent collisions if this contract is inherited.
     */
    uint256[50] private __gapV2;
}