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
