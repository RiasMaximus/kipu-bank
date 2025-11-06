# KipuBank

A simple ETH vault where each user has a personal balance. You can deposit ETH and withdraw it back, but there is:
- a **global cap** (`bankCap`) for total ETH inside the contract; and
- a **per‑transaction withdraw limit** (`withdrawLimitPerTx`).

This version keeps the code clean and safe, but with straightforward comments (student‑friendly).

## What it includes
- Custom errors (no string `require`s)
- Checks‑Effects‑Interactions (CEI)
- Events for deposit/withdraw
- Counters for actions
- Clear naming and minimal but useful NatSpec

## Contract
`contracts/KipuBank.sol`

Surface:
- `constructor(uint256 _bankCap, uint256 _withdrawLimitPerTx)`
- `deposit() external payable`
- `withdraw(uint256 amount) external`
- `balanceOf(address account) external view`
- `accountStats(address account) external view`

## Quick start (Hardhat example)

```bash
mkdir kipu-bank && cd kipu-bank
npm init -y
npm install --save-dev hardhat @nomicfoundation/hardhat-toolbox dotenv
npx hardhat init
mkdir -p contracts scripts
# copy KipuBank.sol into ./contracts
```

`hardhat.config.ts` (snippet):

```ts
import { HardhatUserConfig } from "hardhat/config";
import "@nomicfoundation/hardhat-toolbox";
import * as dotenv from "dotenv";
dotenv.config();

const config: HardhatUserConfig = {
  solidity: "0.8.24",
  networks: {
    sepolia: {
      url: process.env.ALCHEMY_SEPOLIA_URL || process.env.SEPOLIA_RPC || "",
      accounts: process.env.PRIVATE_KEY ? [process.env.PRIVATE_KEY] : [],
    },
  },
  etherscan: { apiKey: process.env.ETHERSCAN_API_KEY },
};
export default config;
```

`.env` (example):
```env
PRIVATE_KEY=0xabc... # don't commit
SEPOLIA_RPC=https://sepolia.infura.io/v3/<YOUR_KEY>
ALCHEMY_SEPOLIA_URL=https://eth-sepolia.g.alchemy.com/v2/<YOUR_KEY>
ETHERSCAN_API_KEY=<YOUR_KEY>
BANK_CAP_WEI=100000000000000000000
WITHDRAW_LIMIT_WEI=100000000000000000
```

`scripts/deploy.ts`:
```ts
import { ethers } from "hardhat";

async function main() {
  const bankCap = BigInt(process.env.BANK_CAP_WEI!);
  const withdrawLimit = BigInt(process.env.WITHDRAW_LIMIT_WEI!);
  const KipuBank = await ethers.getContractFactory("KipuBank");
  const kb = await KipuBank.deploy(bankCap, withdrawLimit);
  await kb.waitForDeployment();
  console.log("KipuBank deployed:", await kb.getAddress());
}
main().catch((e) => { console.error(e); process.exit(1); });
```

Run:
```bash
npx hardhat run --network sepolia scripts/deploy.ts
```

## Verify
```bash
npx hardhat verify --network sepolia <DEPLOYED_ADDRESS> $BANK_CAP_WEI $WITHDRAW_LIMIT_WEI
```

## Interact (ethers v6)
```js
const kb = await ethers.getContractAt("KipuBank", "<DEPLOYED_ADDRESS>");
await kb.connect(signer).deposit({ value: ethers.parseEther("0.05") });
await kb.connect(signer).withdraw(ethers.parseEther("0.01"));
(await kb.balanceOf(signer.address)).toString();
```

## Author & License
- Author: **Victor Maximus** (https://github.com/RiasMaximus)  
- License: **MIT © Victor Maximus (https://github.com/RiasMaximus)**
