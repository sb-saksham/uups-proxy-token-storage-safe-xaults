# AssetToken: UUPS Upgradeable Financial Asset
An upgradeable ERC-20 token implementation designed for long-term financial instruments. This project utilizes the **UUPS (Universal Upgradeable Proxy Standard)** and **ERC-7201 Namespaced Storage** to ensure maximum security and upgrade flexibility.
* **Framework:** Foundry
* **Language:** Solidity ^0.8.28
* **Library:** OpenZeppelin Upgradeable Contracts
* **Pattern:** UUPS Proxy with Namespaced Storage (ERC-7201)
---
## Architecture Overview
The system consists of a Proxy-Implementation architecture where the Proxy holds the state and the Implementation holds the logic.
### Storage Layout Safety (ERC-7201)
To prevent "Storage Collisions" (where a new variable in V2 overwrites a variable from V1 or a base contract), we use the **Namespaced Storage Pattern**.
* We define a `struct AssetTokenStorage` and anchor it to a specific, pseudo-random slot in EVM memory.
* Slot Calculation: `keccak256(abi.encode(uint256(keccak256("asset.token.storage")) - 1)) & ~0xff`.
* The `__reserved`Buffer: Within our namespaced struct, we include a `uint256[50] __reserved` array. This serves as a pre-allocated "buffer" inside the namespace.
* In AssetTokenV2, we added the bool paused variable. To maintain a consistent storage footprint, we effectively "consumed" one slot from the buffer, reducing it to `uint256[49] __reserved`. This ensures the total size of the struct remains constant and prevents shifts in the storage offsets of any subsequent inherited contracts.

### Versioning
* **V1:** Core ERC-20 functionality, `minting` (capped by `maxSupply`), and Role-Based Access Control (RBAC).
* **V2:** Introduces a `pause` mechanism that halts all transfers and minting during emergencies.
---

## Setup & Installation

1. **Install Foundry:**
```bash
curl -L https://foundry.paradigm.xyz | bash
foundryup

```


2.  **Clone & Install Dependencies:**

```bash

git clone <repository-url>

cd xaluts

forge install OpenZeppelin/openzeppelin-contracts-upgradeable

forge install OpenZeppelin/openzeppelin-contracts
```
Add this to `foundry.toml`
```
remappings = [
	"@openzeppelin/contracts/=lib/openzeppelin-contracts-upgradeable/lib/openzeppelin-contracts/contracts/",
	"@openzeppelin/contracts-upgradeable/=lib/openzeppelin-contracts-upgradeable/contracts/"
]
```
---
## Deployment & Interaction 

- Spin up a local chain using Anvil by running
```bash
anvil
```
Copy private keys and public addresses from it to `.env` using `.env.example` for reference.

You can use a Testnet and personal wallets too.

### Deploy V1
Set your environment variables using `.env.example` and run the deployment script.

```bash
source  .env`
```
```bash
forge script script/AssetTokenV1Deploy.s.sol --rpc-url <RPC_URL> --private-key <PRIVATE_KEY> --broadcast --verify
```

### Manual CLI Interaction
To mint 100 tokens to a user using `cast`:
```bash
cast  send <PROXY> "mint(address,uint256)" <USER_ADDRESS> 100000000000000000000  --private-key <MINTER_PRIVATE_KEY> --rpc-url <RPC_URL>
```
The proxy address is the only address the frontend, exchanges, or any other user interact with. It does a delegate call to the implmentation contract. So all the action mint, tranfer, could be performed using this address with appropriate parameters.

### Upgrade to V2
To upgrade the contract to V2 to enable the `pause` functionality:
- Add the proxy address to environment variables, and again update using (or just hard code it to the command):
```bash
source .env
```
```bash
forge script script/UpgradeToV2.s.sol --rpc-url <RPC_URL> --private-key <ADMIN_PRIVATE_KEY> --broadcast --verify
```

---
## Testing Suite 

The test suite validates the entire lifecycle, ensuring state persistence across upgrades.

- `AssetTokenTest.t.sol` has the generalized test for the contract implementation including `test_MintSucceedsAsMinter`, `test_Revert_MintExceedsMaxSupply`, `test_Revert_MintToZeroAddress`,`test_UpdateMaxSupplyAsAdmin`, `test_Revert_UpdateMaxSupplyAsNonAdmin`, and `test_Revert_UnauthorizedUpgradeRequest`.


- `UpgradeToV2.t.sol` has the complete upgrade lifecycle to update V1 from V2.

**Run all tests:**  

```bash
forge test -vv 
```
---

## Security  

*  **Namespace Protection:** By using ERC-7201, we ensure that our custom variables never collide with OpenZeppelin's internal storage (like `_balances` or `_allowances`), which occupy the standard incremental slots starting at 0.

*  **Reserved Slot Logic:** The use of `uint256[50] __reserved` (and its subsequent decrement in V2) provides a predictable storage footprint. This is a critical safeguard for long-term institutional assets where storage corruption is not an option.

*  **Initializers:** Implementation contracts use `_disableInitializers()` in the constructor to prevent unauthorized initialization of the logic contract itself.

*  **RBAC:**  `DEFAULT_ADMIN_ROLE` is the only role capable of authorizing upgrades, preventing unauthorized logic changes.

*  **Base Gaps:** In addition to the namespace, we include a `uint256[50] private __gap` at the end of the contract. This follows the standard "Storage Gap" pattern to allow for future variables in base contracts without disrupting the child contract's storage.