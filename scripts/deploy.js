const hre = require("hardhat");

async function main() {
  console.log("Deploying SportsBetting contract...");

  const SportsBetting = await hre.ethers.getContractFactory("SportsBetting");
  
  // Deploy with betting parameters
  const houseEdge = 500; // 5%
  const minBetAmount = hre.ethers.utils.parseEther("0.001"); // 0.001 ETH
  const maxBetAmount = hre.ethers.utils.parseEther("10"); // 10 ETH
  
  const sportsBetting = await SportsBetting.deploy(
    houseEdge,
    minBetAmount,
    maxBetAmount
  );

  await sportsBetting.deployed();

  console.log("SportsBetting deployed to:", sportsBetting.address);
  console.log("House Edge:", houseEdge / 100, "%");
  console.log("Min Bet:", hre.ethers.utils.formatEther(minBetAmount), "ETH");
  console.log("Max Bet:", hre.ethers.utils.formatEther(maxBetAmount), "ETH");
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });
