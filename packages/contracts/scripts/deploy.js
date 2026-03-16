const hre = require("hardhat");

async function main() {
  const [deployer] = await hre.ethers.getSigners();
  const deployerAddress = await deployer.getAddress();
  console.log("Deploying with account:", deployerAddress);

  const name = "Rental NFT";
  const symbol = "RNFT";
  const price = hre.ethers.parseEther("0.01");
  const styleIds = [0, 1, 2];
  const probabilityBps = [6000, 3000, 1000]; // 60%, 30%, 10%

  // 1. 部署 RentalNFT
  const RentalNFT = await hre.ethers.getContractFactory("RentalNFT");
  const rentalNFT = await RentalNFT.deploy(name, symbol, deployerAddress);
  await rentalNFT.waitForDeployment();
  const rentalNFTAddress = await rentalNFT.getAddress();
  console.log("RentalNFT deployed to:", rentalNFTAddress);

  // 2. 部署 BlindBox
  const BlindBox = await hre.ethers.getContractFactory("BlindBox");
  const blindBox = await BlindBox.deploy(
    rentalNFTAddress,
    price,
    styleIds,
    probabilityBps,
  );
  await blindBox.waitForDeployment();
  const blindBoxAddress = await blindBox.getAddress();
  console.log("BlindBox deployed to:", blindBoxAddress);

  // 3. 将 BlindBox 设为 RentalNFT 的 minter
  const tx = await rentalNFT.setMinter(blindBoxAddress);
  await tx.wait();
  console.log("setMinter(BlindBox) done");

  console.log("\n--- Summary ---");
  console.log("RentalNFT:", rentalNFTAddress);
  console.log("BlindBox:", blindBoxAddress);
  console.log("Price per box:", hre.ethers.formatEther(price), "ETH");
}

main().catch((err) => {
  console.error(err);
  process.exitCode = 1;
});
