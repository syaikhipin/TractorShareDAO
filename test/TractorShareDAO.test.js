const { expect } = require("chai");
const { ethers } = require("hardhat");
const { time } = require("@nomicfoundation/hardhat-network-helpers");

describe("TractorShare DAO", function () {
  let dao;
  let assetTracker;
  let shareToken;
  let x402Payment;
  let billingManager;
  let owner;
  let member1;
  let member2;
  let member3;

  const INITIAL_SHARES = ethers.parseEther("1000");
  const HOURLY_RATE = ethers.parseEther("0.1");

  beforeEach(async function () {
    [owner, member1, member2, member3] = await ethers.getSigners();

    // Deploy Asset Tracker
    const AssetTracker = await ethers.getContractFactory("AssetTracker");
    assetTracker = await AssetTracker.deploy();
    await assetTracker.waitForDeployment();

    // Deploy DAO
    const TractorShareDAO = await ethers.getContractFactory("TractorShareDAO");
    dao = await TractorShareDAO.deploy(
      "Test Cooperative",
      "Test Token",
      "TST",
      await assetTracker.getAddress()
    );
    await dao.waitForDeployment();

    // Get Share Token
    const shareTokenAddress = await dao.governanceToken();
    shareToken = await ethers.getContractAt("ShareToken", shareTokenAddress);

    // Deploy X402 Payment
    const X402Payment = await ethers.getContractFactory("X402Payment");
    x402Payment = await X402Payment.deploy(owner.address);
    await x402Payment.waitForDeployment();

    // Deploy Billing Manager
    const BillingManager = await ethers.getContractFactory("BillingManager");
    billingManager = await BillingManager.deploy(
      await assetTracker.getAddress(),
      await x402Payment.getAddress()
    );
    await billingManager.waitForDeployment();

    // Setup roles
    const NFC_GATEWAY_ROLE = ethers.keccak256(ethers.toUtf8Bytes("NFC_GATEWAY_ROLE"));
    await assetTracker.grantRole(NFC_GATEWAY_ROLE, owner.address);
  });

  describe("DAO Initialization", function () {
    it("Should deploy with correct parameters", async function () {
      expect(await dao.daoName()).to.equal("Test Cooperative");
      expect(await shareToken.name()).to.equal("Test Token");
      expect(await shareToken.symbol()).to.equal("TST");
    });

    it("Should have correct initial settings", async function () {
      expect(await dao.votingPeriod()).to.equal(7 * 24 * 60 * 60); // 7 days
      expect(await dao.proposalThreshold()).to.equal(ethers.parseEther("1000"));
      expect(await dao.quorumPercentage()).to.equal(20);
    });
  });

  describe("Member Management", function () {
    it("Should add a member", async function () {
      await dao.addMember(member1.address, INITIAL_SHARES);

      const member = await dao.getMember(member1.address);
      expect(member.active).to.be.true;
      expect(member.shares).to.equal(INITIAL_SHARES);
      expect(await shareToken.balanceOf(member1.address)).to.equal(INITIAL_SHARES);
    });

    it("Should not allow duplicate members", async function () {
      await dao.addMember(member1.address, INITIAL_SHARES);
      await expect(
        dao.addMember(member1.address, INITIAL_SHARES)
      ).to.be.revertedWith("Already a member");
    });

    it("Should remove a member", async function () {
      await dao.addMember(member1.address, INITIAL_SHARES);
      await dao.removeMember(member1.address);

      const member = await dao.getMember(member1.address);
      expect(member.active).to.be.false;
    });

    it("Should track total shares correctly", async function () {
      await dao.addMember(member1.address, INITIAL_SHARES);
      await dao.addMember(member2.address, INITIAL_SHARES);

      expect(await dao.totalShares()).to.equal(INITIAL_SHARES * 2n);
    });
  });

  describe("Asset Management", function () {
    beforeEach(async function () {
      await dao.addMember(member1.address, INITIAL_SHARES);
    });

    it("Should register an asset", async function () {
      const tx = await assetTracker.registerAsset(
        "Test Tractor",
        0, // Agriculture
        ethers.parseEther("100"),
        HOURLY_RATE
      );

      const receipt = await tx.wait();
      expect(receipt).to.not.be.undefined;

      const asset = await assetTracker.getAsset(0);
      expect(asset.name).to.equal("Test Tractor");
      expect(asset.hourlyRate).to.equal(HOURLY_RATE);
    });

    it("Should check out an asset", async function () {
      await assetTracker.registerAsset(
        "Test Tractor",
        0,
        ethers.parseEther("100"),
        HOURLY_RATE
      );

      await assetTracker.checkOutAsset(0, member1.address);

      const asset = await assetTracker.getAsset(0);
      expect(asset.status).to.equal(1); // InUse
      expect(asset.currentUser).to.equal(member1.address);
    });

    it("Should check in an asset and calculate duration", async function () {
      await assetTracker.registerAsset(
        "Test Tractor",
        0,
        ethers.parseEther("100"),
        HOURLY_RATE
      );

      await assetTracker.checkOutAsset(0, member1.address);

      // Wait 2 hours
      await time.increase(2 * 60 * 60);

      const tx = await assetTracker.checkInAsset(0);
      const receipt = await tx.wait();

      const asset = await assetTracker.getAsset(0);
      expect(asset.status).to.equal(0); // Available
      expect(asset.currentUser).to.equal(ethers.ZeroAddress);
    });

    it("Should not allow checking out unavailable asset", async function () {
      await assetTracker.registerAsset(
        "Test Tractor",
        0,
        ethers.parseEther("100"),
        HOURLY_RATE
      );

      await assetTracker.checkOutAsset(0, member1.address);

      await expect(
        assetTracker.checkOutAsset(0, member2.address)
      ).to.be.revertedWith("Asset not available");
    });
  });

  describe("Governance", function () {
    beforeEach(async function () {
      await dao.addMember(member1.address, INITIAL_SHARES);
      await dao.addMember(member2.address, INITIAL_SHARES);
      await dao.addMember(member3.address, INITIAL_SHARES);
    });

    it("Should create a proposal", async function () {
      const description = "Change hourly rate";
      const executionData = ethers.AbiCoder.defaultAbiCoder().encode(
        ["uint256", "uint256"],
        [0, ethers.parseEther("0.15")]
      );

      await dao.connect(member1).propose(
        description,
        0, // ChangeHourlyRate
        executionData
      );

      const proposal = await dao.getProposal(0);
      expect(proposal.proposer).to.equal(member1.address);
      expect(proposal.description).to.equal(description);
      expect(proposal.status).to.equal(1); // Active
    });

    it("Should not allow proposal below threshold", async function () {
      const newMember = await ethers.getSigner();
      await dao.addMember(newMember.address, ethers.parseEther("500")); // Below threshold

      await expect(
        dao.connect(newMember).propose("Test", 0, "0x")
      ).to.be.revertedWith("Below proposal threshold");
    });

    it("Should allow voting on proposal", async function () {
      const executionData = ethers.AbiCoder.defaultAbiCoder().encode(
        ["uint256", "uint256"],
        [0, ethers.parseEther("0.15")]
      );

      await dao.connect(member1).propose("Test", 0, executionData);

      await dao.connect(member1).castVote(0, 1); // Vote for
      await dao.connect(member2).castVote(0, 1); // Vote for

      const proposal = await dao.getProposal(0);
      expect(proposal.forVotes).to.equal(INITIAL_SHARES * 2n);
    });

    it("Should not allow double voting", async function () {
      await dao.connect(member1).propose("Test", 0, "0x");
      await dao.connect(member1).castVote(0, 1);

      await expect(
        dao.connect(member1).castVote(0, 1)
      ).to.be.revertedWith("Already voted");
    });

    it("Should execute successful proposal", async function () {
      const executionData = ethers.AbiCoder.defaultAbiCoder().encode(
        ["address", "uint256"],
        [member1.address, INITIAL_SHARES]
      );

      await dao.connect(member1).propose("Add member", 2, executionData); // AddMember

      // Vote for
      await dao.connect(member1).castVote(0, 1);
      await dao.connect(member2).castVote(0, 1);
      await dao.connect(member3).castVote(0, 1);

      // Wait for voting period
      await time.increase(8 * 24 * 60 * 60);

      // Execute
      await dao.executeProposal(0);

      const proposal = await dao.getProposal(0);
      expect(proposal.status).to.equal(4); // Executed
    });
  });

  describe("X402 Payment", function () {
    it("Should create payment stream", async function () {
      const ratePerSecond = ethers.parseEther("0.001");
      const depositAmount = ethers.parseEther("1");

      await x402Payment.connect(member1).createPaymentStream(
        member2.address,
        ratePerSecond,
        { value: depositAmount }
      );

      const stream = await x402Payment.getStream(0);
      expect(stream.payer).to.equal(member1.address);
      expect(stream.payee).to.equal(member2.address);
      expect(stream.active).to.be.true;
    });

    it("Should claim from payment stream", async function () {
      const ratePerSecond = ethers.parseEther("0.001");
      const depositAmount = ethers.parseEther("1");

      await x402Payment.connect(member1).createPaymentStream(
        member2.address,
        ratePerSecond,
        { value: depositAmount }
      );

      // Wait 10 seconds
      await time.increase(10);

      const balanceBefore = await ethers.provider.getBalance(member2.address);
      await x402Payment.connect(member2).claimStream(0);
      const balanceAfter = await ethers.provider.getBalance(member2.address);

      expect(balanceAfter).to.be.gt(balanceBefore);
    });

    it("Should make instant payment", async function () {
      const amount = ethers.parseEther("0.5");
      const balanceBefore = await ethers.provider.getBalance(member2.address);

      await x402Payment.connect(member1).instantPayment(
        member2.address,
        "Test payment",
        { value: amount }
      );

      const balanceAfter = await ethers.provider.getBalance(member2.address);
      expect(balanceAfter).to.be.gt(balanceBefore);
    });
  });

  describe("Integration Tests", function () {
    it("Should handle complete usage cycle", async function () {
      // Setup
      await dao.addMember(member1.address, INITIAL_SHARES);
      await assetTracker.registerAsset(
        "Test Tractor",
        0,
        ethers.parseEther("100"),
        HOURLY_RATE
      );

      // Check out
      await assetTracker.checkOutAsset(0, member1.address);
      let asset = await assetTracker.getAsset(0);
      expect(asset.status).to.equal(1); // InUse

      // Use for 5 hours
      await time.increase(5 * 60 * 60);

      // Check in
      await assetTracker.checkInAsset(0);
      asset = await assetTracker.getAsset(0);
      expect(asset.status).to.equal(0); // Available

      // Verify usage hours
      const sessions = await assetTracker.getUserSessions(member1.address);
      expect(sessions.length).to.equal(1);
      expect(sessions[0].durationHours).to.be.gte(4); // At least 4 hours
    });
  });
});
