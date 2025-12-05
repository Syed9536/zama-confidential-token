// test/confidentialToken.test.js
import { expect } from "chai";
import hardhat from "hardhat";
const { ethers } = hardhat;
import { mockEncrypt, mockDecrypt } from "../lib/fhevmMock.js";

describe("ConfidentialToken (demo wrapper)", function () {
  let ConfidentialToken, token, owner, alice, bob;

  beforeEach(async function () {
    [owner, alice, bob] = await ethers.getSigners();
    ConfidentialToken = await ethers.getContractFactory("ConfidentialToken");
    token = await ConfidentialToken.deploy();
    await token.deployed();
  });

  it("owner can encryptedMint and store ciphertext for a recipient", async function () {
    const ciphertext = mockEncrypt("100"); // mock ciphertext
    const tx = await token.connect(owner).encryptedMint(alice.address, ethers.utils.toUtf8Bytes(ciphertext));
    await tx.wait();

    const stored = await token.getEncryptedBalance(alice.address);
    expect(stored.length).to.be.greaterThan(0);

    const storedString = ethers.utils.toUtf8String(stored);
    expect(storedString).to.contain(ciphertext);
  });

  it("alice can encryptedTransfer to bob and only ciphertexts visible on-chain", async function () {
    const mintCt = mockEncrypt("500");
    await token.connect(owner).encryptedMint(alice.address, ethers.utils.toUtf8Bytes(mintCt));

    const transferCt = mockEncrypt("42");
    await token.connect(alice).encryptedTransfer(bob.address, ethers.utils.toUtf8Bytes(transferCt));

    const aliceStored = await token.getEncryptedBalance(alice.address);
    const bobStored = await token.getEncryptedBalance(bob.address);

    expect(aliceStored.length).to.be.greaterThan(0);
    expect(bobStored.length).to.be.greaterThan(0);

    const aliceStr = ethers.utils.toUtf8String(aliceStored);
    const bobStr = ethers.utils.toUtf8String(bobStored);
    expect(aliceStr).to.not.contain("42");
    expect(bobStr).to.not.contain("42");

    // decode with mock decrypt (off-chain check)
    const decodedAlice = mockDecrypt(ethers.utils.toUtf8String(aliceStored));
    const decodedBob = mockDecrypt(ethers.utils.toUtf8String(bobStored));
    expect(decodedAlice).to.contain("500");
    expect(decodedBob).to.contain("42");
  });
});
