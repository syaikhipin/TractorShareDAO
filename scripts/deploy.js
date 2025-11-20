const hre = require("hardhat");
const fs = require("fs");
const path = require("path");

async function main() {
  console.log("🚀 Starting TractorShare DAO deployment...\n");

  const [deployer] = await hre.ethers.getSigners();
  console.log("Deploying contracts with account:", deployer.address);
  console.log("Account balance:", (await hre.ethers.provider.getBalance(deployer.address)).toString());

  const deployedContracts = {};

  // 1. Deploy Domain Registry (Multi-domain support)
  console.log("\n📋 Deploying DomainRegistry...");
  const DomainRegistry = await hre.ethers.getContractFactory("DomainRegistry");
  const domainRegistry = await DomainRegistry.deploy();
  await domainRegistry.waitForDeployment();
  deployedContracts.domainRegistry = await domainRegistry.getAddress();
  console.log("✅ DomainRegistry deployed to:", deployedContracts.domainRegistry);

  // 2. Deploy Asset Tracker
  console.log("\n📦 Deploying AssetTracker...");
  const AssetTracker = await hre.ethers.getContractFactory("AssetTracker");
  const assetTracker = await AssetTracker.deploy();
  await assetTracker.waitForDeployment();
  deployedContracts.assetTracker = await assetTracker.getAddress();
  console.log("✅ AssetTracker deployed to:", deployedContracts.assetTracker);

  // 3. Deploy X402 Payment
  console.log("\n💰 Deploying X402Payment...");
  const X402Payment = await hre.ethers.getContractFactory("X402Payment");
  const x402Payment = await X402Payment.deploy(deployer.address);
  await x402Payment.waitForDeployment();
  deployedContracts.x402Payment = await x402Payment.getAddress();
  console.log("✅ X402Payment deployed to:", deployedContracts.x402Payment);

  // 4. Deploy TractorShare DAO
  console.log("\n🏛️  Deploying TractorShareDAO...");
  const TractorShareDAO = await hre.ethers.getContractFactory("TractorShareDAO");
  const dao = await TractorShareDAO.deploy(
    "TractorShare Cooperative",
    "TractorShare Token",
    "TST",
    deployedContracts.assetTracker
  );
  await dao.waitForDeployment();
  deployedContracts.dao = await dao.getAddress();
  console.log("✅ TractorShareDAO deployed to:", deployedContracts.dao);

  // Get Share Token address
  const shareTokenAddress = await dao.governanceToken();
  deployedContracts.shareToken = shareTokenAddress;
  console.log("✅ ShareToken deployed to:", shareTokenAddress);

  // 5. Deploy Billing Manager
  console.log("\n💵 Deploying BillingManager...");
  const BillingManager = await hre.ethers.getContractFactory("BillingManager");
  const billingManager = await BillingManager.deploy(
    deployedContracts.assetTracker,
    deployedContracts.x402Payment
  );
  await billingManager.waitForDeployment();
  deployedContracts.billingManager = await billingManager.getAddress();
  console.log("✅ BillingManager deployed to:", deployedContracts.billingManager);

  // 6. Setup roles and permissions
  console.log("\n🔐 Setting up roles and permissions...");

  // Grant NFC Gateway role to deployer (for testing)
  const NFC_GATEWAY_ROLE = hre.ethers.keccak256(hre.ethers.toUtf8Bytes("NFC_GATEWAY_ROLE"));
  await assetTracker.grantRole(NFC_GATEWAY_ROLE, deployer.address);
  console.log("✅ NFC Gateway role granted");

  // Grant DAO role to the DAO contract
  const DAO_ROLE = hre.ethers.keccak256(hre.ethers.toUtf8Bytes("DAO_ROLE"));
  await assetTracker.grantRole(DAO_ROLE, deployedContracts.dao);
  await billingManager.grantRole(DAO_ROLE, deployedContracts.dao);
  console.log("✅ DAO roles granted");

  // 7. Register sample asset types in Domain Registry
  console.log("\n📝 Registering sample asset types...");

  await domainRegistry.registerAssetType(
    "combine_harvester",
    0, // Agriculture
    "Combine Harvester",
    "High-performance combine harvester for grain crops",
    hre.ethers.parseEther("0.1"),
    5000
  );
  console.log("✅ Registered: Combine Harvester");

  await domainRegistry.registerAssetType(
    "excavator",
    1, // Construction
    "Excavator",
    "Heavy-duty excavator for construction projects",
    hre.ethers.parseEther("0.15"),
    10000
  );
  console.log("✅ Registered: Excavator");

  // 8. Save deployment info
  const deploymentInfo = {
    network: hre.network.name,
    chainId: (await hre.ethers.provider.getNetwork()).chainId.toString(),
    deployer: deployer.address,
    timestamp: new Date().toISOString(),
    contracts: deployedContracts,
    txHashes: {}
  };

  const deploymentPath = path.join(__dirname, "../deployments");
  if (!fs.existsSync(deploymentPath)) {
    fs.mkdirSync(deploymentPath, { recursive: true });
  }

  const fileName = `${hre.network.name}-${Date.now()}.json`;
  fs.writeFileSync(
    path.join(deploymentPath, fileName),
    JSON.stringify(deploymentInfo, null, 2)
  );

  // Also save as latest
  fs.writeFileSync(
    path.join(deploymentPath, `${hre.network.name}-latest.json`),
    JSON.stringify(deploymentInfo, null, 2)
  );

  console.log("\n📄 Deployment info saved to:", fileName);

  // 9. Save frontend config
  const frontendConfig = {
    NEXT_PUBLIC_CHAIN_ID: deploymentInfo.chainId,
    NEXT_PUBLIC_DAO_ADDRESS: deployedContracts.dao,
    NEXT_PUBLIC_ASSET_TRACKER_ADDRESS: deployedContracts.assetTracker,
    NEXT_PUBLIC_PAYMENT_ADDRESS: deployedContracts.x402Payment,
    NEXT_PUBLIC_BILLING_ADDRESS: deployedContracts.billingManager,
    NEXT_PUBLIC_SHARE_TOKEN_ADDRESS: deployedContracts.shareToken,
    NEXT_PUBLIC_DOMAIN_REGISTRY_ADDRESS: deployedContracts.domainRegistry,
  };

  fs.writeFileSync(
    path.join(__dirname, "../frontend/.env.local"),
    Object.entries(frontendConfig)
      .map(([key, value]) => `${key}=${value}`)
      .join("\n")
  );

  console.log("✅ Frontend config saved");

  // 10. Save backend config
  const backendConfig = {
    ASSET_TRACKER_ADDRESS: deployedContracts.assetTracker,
    X402_PAYMENT_ADDRESS: deployedContracts.x402Payment,
    DAO_ADDRESS: deployedContracts.dao,
    BILLING_MANAGER_ADDRESS: deployedContracts.billingManager,
    DOMAIN_REGISTRY_ADDRESS: deployedContracts.domainRegistry,
  };

  const backendEnvPath = path.join(__dirname, "../backend/.env.local");
  let existingBackendEnv = "";
  if (fs.existsSync(backendEnvPath)) {
    existingBackendEnv = fs.readFileSync(backendEnvPath, "utf8");
  }

  fs.writeFileSync(
    backendEnvPath,
    existingBackendEnv +
      "\n# Deployed Contracts\n" +
      Object.entries(backendConfig)
        .map(([key, value]) => `${key}=${value}`)
        .join("\n")
  );

  console.log("✅ Backend config saved");

  console.log("\n🎉 Deployment completed successfully!");
  console.log("\n📋 Summary:");
  console.log("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━");
  Object.entries(deployedContracts).forEach(([name, address]) => {
    console.log(`${name.padEnd(20)}: ${address}`);
  });
  console.log("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n");

  // Verification instructions
  if (hre.network.name !== "localhost" && hre.network.name !== "hardhat") {
    console.log("📌 To verify contracts on block explorer, run:");
    console.log(`npx hardhat verify --network ${hre.network.name} ${deployedContracts.dao}`);
  }
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });
