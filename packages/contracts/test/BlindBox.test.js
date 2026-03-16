/**
 * 测试：部署、开盲盒、租赁流程
 */
const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("BlindBox + RentalNFT", function () {
  let rentalNFT, blindBox;
  let owner, user1, user2;
  const name = "Rental NFT";
  const symbol = "RNFT";
  const price = ethers.parseEther("0.01");
  const styleIds = [0, 1, 2];
  const probabilityBps = [6000, 3000, 1000];

  before(async function () {
    [owner, user1, user2] = await ethers.getSigners();

    const RentalNFT = await ethers.getContractFactory("RentalNFT");
    rentalNFT = await RentalNFT.deploy(name, symbol, owner.address);
    await rentalNFT.waitForDeployment();

    const BlindBox = await ethers.getContractFactory("BlindBox");
    blindBox = await BlindBox.deploy(
      await rentalNFT.getAddress(),
      price,
      styleIds,
      probabilityBps,
    );
    await blindBox.waitForDeployment();

    await rentalNFT.setMinter(await blindBox.getAddress());
  });

  describe("Deploy", function () {
    it("RentalNFT owner is deployer", async function () {
      expect(await rentalNFT.owner()).to.equal(owner.address);
    });
    it("RentalNFT minter is BlindBox", async function () {
      expect(await rentalNFT.minter()).to.equal(await blindBox.getAddress());
    });
    it("BlindBox price is set", async function () {
      expect(await blindBox.price()).to.equal(price);
    });
    it("BlindBox config matches", async function () {
      const [ids, bps] = await blindBox.getConfig();
      expect(ids.map((n) => Number(n))).to.deep.equal(styleIds);
      expect(bps.map((n) => Number(n))).to.deep.equal(probabilityBps);
    });
  });

  describe("OpenBox", function () {
    it("user1 opens box with enough ETH, receives NFT", async function () {
      const tx = blindBox.connect(user1).openBox({ value: price });
      await expect(tx).to.emit(blindBox, "OpenBox");

      expect(await rentalNFT.ownerOf(0)).to.equal(user1.address);
      const style = Number(await rentalNFT.styleOf(0));
      expect(style).to.be.at.least(0).and.at.most(2);
    });
    it("reverts when payment is less than price", async function () {
      await expect(
        blindBox.connect(user2).openBox({ value: ethers.parseEther("0.001") }),
      ).to.be.revertedWithCustomError(blindBox, "InsufficientPayment");
    });
    it("user2 opens box with exact price", async function () {
      await blindBox.connect(user2).openBox({ value: price });
      expect(await rentalNFT.ownerOf(1)).to.equal(user2.address);
    });
  });

  describe("Rental flow", function () {
    const pricePerDay = ethers.parseEther("0.001");
    const maxDurationDays = 30;
    const daysToRent = 7;

    it("user1 lists tokenId 0 for rent", async function () {
      await rentalNFT
        .connect(user1)
        .listForRent(0, pricePerDay, maxDurationDays);
      const info = await rentalNFT.getRentalInfo(0);
      expect(info.pricePerDay).to.equal(pricePerDay);
      expect(info.maxDurationDays).to.equal(maxDurationDays);
      expect(info.isRented).to.equal(false);
    });
    it("user2 rents tokenId 0", async function () {
      const totalRent = pricePerDay * BigInt(daysToRent);
      await rentalNFT.connect(user2).rent(0, daysToRent, { value: totalRent });
      expect(await rentalNFT.userOf(0)).to.equal(user2.address);
      expect(await rentalNFT.currentUserOf(0)).to.equal(user2.address);
    });
    it("owner of tokenId 0 is still user1", async function () {
      expect(await rentalNFT.ownerOf(0)).to.equal(user1.address);
    });
  });
});
