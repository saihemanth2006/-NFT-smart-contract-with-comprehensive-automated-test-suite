const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("NftCollection", function () {
  const NAME = "MyNFT";
  const SYMBOL = "MNFT";
  const MAX_SUPPLY = 5;
  const BASE_URI = "https://example.com/metadata/";

  async function deployFixture() {
    const [owner, alice, bob, operator] = await ethers.getSigners();
    const collection = await ethers.deployContract("NftCollection", [NAME, SYMBOL, MAX_SUPPLY, BASE_URI]);
    await collection.waitForDeployment();
    return { collection, owner, alice, bob, operator };
  }

  describe("initialization", function () {
    it("sets name, symbol, maxSupply, and zero totalSupply", async function () {
      const { collection } = await deployFixture();
      expect(await collection.name()).to.equal(NAME);
      expect(await collection.symbol()).to.equal(SYMBOL);
      expect(await collection.maxSupply()).to.equal(MAX_SUPPLY);
      expect(await collection.totalSupply()).to.equal(0);
    });
  });

  describe("minting", function () {
    it("allows only owner to mint", async function () {
      const { collection, alice } = await deployFixture();
      await expect(collection.connect(alice).safeMint(alice.address, 1)).to.be.revertedWith(
        "Not contract owner"
      );
    });

    it("mints successfully, increments supply and balance", async function () {
      const { collection, owner, alice } = await deployFixture();
      const tx = await collection.safeMint(alice.address, 1);
      await expect(tx).to.emit(collection, "Transfer").withArgs(ethers.ZeroAddress, alice.address, 1);
      expect(await collection.totalSupply()).to.equal(1);
      expect(await collection.balanceOf(alice.address)).to.equal(1);
      expect(await collection.ownerOf(1)).to.equal(alice.address);
    });

    it("reverts when paused", async function () {
      const { collection, owner, alice } = await deployFixture();
      await collection.pauseMinting();
      await expect(collection.safeMint(alice.address, 1)).to.be.revertedWith("Minting is paused");
      // unpause then mint works
      await collection.unpauseMinting();
      await collection.safeMint(alice.address, 1);
      expect(await collection.totalSupply()).to.equal(1);
    });

    it("reverts when exceeding max supply", async function () {
      const { collection, alice } = await deployFixture();
      for (let i = 1; i <= MAX_SUPPLY; i++) {
        await collection.safeMint(alice.address, i);
      }
      await expect(collection.safeMint(alice.address, MAX_SUPPLY + 1)).to.be.revertedWithCustomError(
        collection,
        "MaxSupplyReached"
      );
    });
  });

  describe("transfers", function () {
    it("updates balances and owner on transfer", async function () {
      const { collection, owner, alice, bob } = await deployFixture();
      await collection.safeMint(alice.address, 1);
      await collection.connect(alice).transferFrom(alice.address, bob.address, 1);
      expect(await collection.balanceOf(alice.address)).to.equal(0);
      expect(await collection.balanceOf(bob.address)).to.equal(1);
      expect(await collection.ownerOf(1)).to.equal(bob.address);
    });

    it("reverts transferring non-existent token", async function () {
      const { collection, owner, alice } = await deployFixture();
      await expect(collection.transferFrom(owner.address, alice.address, 9999)).to.be.revertedWithCustomError(
        collection,
        "NonexistentToken"
      );
    });

    it("reverts transfer when caller not approved", async function () {
      const { collection, owner, alice, bob } = await deployFixture();
      await collection.safeMint(alice.address, 1);
      await expect(
        collection.connect(bob).transferFrom(alice.address, bob.address, 1)
      ).to.be.revertedWithCustomError(collection, "NotTokenOwnerOrApproved");
    });
  });

  describe("approvals", function () {
    it("approved address can transfer the token", async function () {
      const { collection, owner, alice, bob } = await deployFixture();
      await collection.safeMint(owner.address, 1);
      await collection.approve(alice.address, 1);
      await collection.connect(alice).transferFrom(owner.address, bob.address, 1);
      expect(await collection.ownerOf(1)).to.equal(bob.address);
    });

    it("operator approval allows operator to move multiple tokens", async function () {
      const { collection, owner, alice, operator } = await deployFixture();
      await collection.safeMint(owner.address, 1);
      await collection.safeMint(owner.address, 2);
      await collection.setApprovalForAll(operator.address, true);

      await collection.connect(operator).transferFrom(owner.address, alice.address, 1);
      await collection.connect(operator).transferFrom(owner.address, alice.address, 2);

      expect(await collection.balanceOf(alice.address)).to.equal(2);
      expect(await collection.ownerOf(1)).to.equal(alice.address);
      expect(await collection.ownerOf(2)).to.equal(alice.address);
    });

    it("emits Approval and ApprovalForAll events", async function () {
      const { collection, owner, alice, operator } = await deployFixture();
      await collection.safeMint(owner.address, 1);

      await expect(collection.approve(alice.address, 1))
        .to.emit(collection, "Approval")
        .withArgs(owner.address, alice.address, 1);

      await expect(collection.setApprovalForAll(operator.address, true))
        .to.emit(collection, "ApprovalForAll")
        .withArgs(owner.address, operator.address, true);
    });
  });
});
