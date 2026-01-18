// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import "@openzeppelin/contracts-upgradeable/token/ERC20/ERC20Upgradeable.sol";
import "@openzeppelin/contracts-upgradeable/access/AccessControlUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";

/**
 * @title AssetTokenV1
 * @dev Implementation of an upgradeable ERC20 token using the UUPS pattern and Namespaced Storage (ERC-7201).
 * * Key Features:
 * - Role-based access control for minting and upgrades.
 * - Dynamic Max Supply management.
 * - Namespaced storage to prevent collisions during future upgrades.
 */
contract AssetTokenV1 is Initializable, ERC20Upgradeable, AccessControlUpgradeable, UUPSUpgradeable {
    
    /**
     * @dev Storage structure for AssetToken specific state variables.
     * Following ERC-7201 "Namespaced Storage Layout" to ensure safety during upgrades.
     * @param maxSupply The maximum number of tokens that can ever be minted.
     * @param decimals Custom decimal precision for the token.
     * @param __reserved Reserved slots for future layout expansions without breaking storage.
     */
    struct AssetTokenStorage {
        uint256 maxSupply;
        uint8 decimals;
        uint256[50] __reserved;
    }
    
    /**
     * @dev Storage slot seed for AssetTokenStorage.
     * Computed as: keccak256(abi.encode(uint256(keccak256("asset.token.storage")) - 1)) & ~0xff
     */
    bytes32 internal constant ASSET_TOKEN_STORAGE_LOCATION = 
        0x9f36f6d63496035970c0f862590240371a53b2664537622998399589d8137300;

    bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE");
    
    // Errors
    error MaxSupplyExceeded();
    error InvalidAddress();
    error InvalidMaxSupply();

    // Events
    event MaxSupplyUpdated(uint256 oldMax, uint256 newMax);

    /**
     * @dev Disables initializers for the implementation contract to prevent unauthorized 
     * initialization of the logic contract itself.
     */
    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() {
        _disableInitializers();
    }

    /**
     * @dev Replaces the constructor for upgradeable contracts.
     * @param name_ Token name.
     * @param symbol_ Token symbol.
     * @param maxSupply_ Initial maximum supply limit.
     * @param decimals_ Number of decimal places.
     * @param admin_ Address granted DEFAULT_ADMIN_ROLE (can upgrade and change max supply).
     * @param minter_ Address granted MINTER_ROLE (can mint new tokens).
     */
    function initialize(
        string calldata name_,
        string calldata symbol_,
        uint256 maxSupply_,
        uint8 decimals_,
        address admin_,
        address minter_
    ) public initializer {
        __ERC20_init(name_, symbol_);
        __AccessControl_init();

        AssetTokenStorage storage $ = _getAssetTokenStorage();
        $.maxSupply = maxSupply_;
        $.decimals = decimals_;

        _grantRole(DEFAULT_ADMIN_ROLE, admin_);
        _grantRole(MINTER_ROLE, minter_);
    }
    
    /**
     * @dev Helper to access the namespaced storage slot.
     */
    function _getAssetTokenStorage() internal pure returns (AssetTokenStorage storage $) {
        assembly { $.slot := ASSET_TOKEN_STORAGE_LOCATION }
    }

    /**
     * @notice Returns the current maximum supply limit.
     */
    function maxSupply() public view returns (uint256) {
        return _getAssetTokenStorage().maxSupply;
    }

    /**
     * @notice Mints new tokens to a specific address.
     * @dev Requirements:
     * - Caller must have `MINTER_ROLE`.
     * - `totalSupply() + amount` must not exceed `maxSupply()`.
     * - Address cannot be a Zero Address
     * @param to The recipient address.
     * @param amount The amount of tokens to mint.
     */
    function mint(address to, uint256 amount) external onlyRole(MINTER_ROLE) {
        if (to == address(0)) revert InvalidAddress();
        if (totalSupply() + amount > maxSupply()) revert MaxSupplyExceeded();
        _mint(to, amount);
    }

    /**
     * @notice Updates the maximum supply limit.
     * @dev Requirements:
     * - Caller must have `DEFAULT_ADMIN_ROLE`.
     * - New max supply cannot be less than the current total supply.
     * @param newMaxSupply The new cap for token minting.
     */
    function updateMaxSupply(uint256 newMaxSupply) external onlyRole(DEFAULT_ADMIN_ROLE) {
        if (newMaxSupply < totalSupply()) revert InvalidMaxSupply();
        AssetTokenStorage storage $ = _getAssetTokenStorage();
        emit MaxSupplyUpdated($.maxSupply, newMaxSupply);
        $.maxSupply = newMaxSupply;
    }

    /**
     * @dev Internal function to authorize an upgrade to a new implementation.
     * Required by OpenZeppelin UUPSUpgradeable module.
     * @param newImplementation Address of the new contract logic.
     */
    function _authorizeUpgrade(address newImplementation) internal override onlyRole(DEFAULT_ADMIN_ROLE) {}
    
    /**
     * @dev Overrides the default ERC20 18 decimals.
     */
    function decimals() public view override returns (uint8) {
        return _getAssetTokenStorage().decimals;
    }
    
    /**
     * @dev Gap for future base contract extensions. 
     * Note: Since you are using Namespaced storage, this gap is less critical for the 
     * main contract but remains good practice for inheritance safety.
     */
    uint256[50] private __gap;
}