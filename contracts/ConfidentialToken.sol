// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/**
 * ConfidentialToken (demo/wrapper)
 *
 * Purpose:
 * - Store encrypted balances as opaque bytes on-chain.
 * - Allow an authorized minter to "mint" ciphertext (bytes) to an address.
 * - Allow holders to submit an "encrypted transfer" (ciphertext) that moves
 *   encrypted value between accounts. The contract does NOT decrypt or
 *   interpret values; it only stores and routes ciphertexts and emits events.
 *
 * Notes:
 * - This is a demo wrapper suitable for fhEVM integration or for a reference
 *   example in the bounty track. The real homomorphic math happens off-chain
 *   in coprocessors or inside an fhEVM runtime that understands ciphertext types.
 */

contract ConfidentialToken {
    address public owner;
    string public name = "ConfidentialToken (demo)";
    string public symbol = "cTOKEN";

    // Encrypted representation per account (opaque bytes). For a real fhEVM
    // deployment these would be `euint64` or the specific encrypted type.
    mapping(address => bytes) public encryptedBalance;

    // Allowances for encrypted transfers (optional; not used in this demo)
    mapping(address => mapping(address => bytes)) public encryptedAllowance;

    // Events: only ciphertexts are emitted (no plaintext).
    event EncryptedMint(address indexed to, bytes ciphertext);
    event EncryptedTransfer(address indexed from, address indexed to, bytes ciphertext);
    event EncryptedBalanceUpdated(address indexed account, bytes newCiphertext);

    modifier onlyOwner() {
        require(msg.sender == owner, "only owner");
        _;
    }

    constructor() {
        owner = msg.sender;
    }

    /**
     * encryptedMint
     * - Called by contract owner (or a trusted minter)
     * - Stores the ciphertext for the recipient; if recipient already has a ciphertext,
     *   the contract stores a simple concatenation placeholder so tests can observe change.
     *
     * Note: In real fhEVM flows, the encrypted addition would be performed by the FHE engine,
     * and the contract would receive a new ciphertext representing oldBalance + amount.
     */
    function encryptedMint(address to, bytes calldata ciphertext) external onlyOwner {
        require(to != address(0), "invalid to");
        // naive aggregation for demo: concatenate with a separator (not real crypto)
        if (encryptedBalance[to].length == 0) {
            encryptedBalance[to] = ciphertext;
        } else {
            encryptedBalance[to] = abi.encodePacked(encryptedBalance[to], hex"3a", ciphertext);
        }
        emit EncryptedMint(to, ciphertext);
        emit EncryptedBalanceUpdated(to, encryptedBalance[to]);
    }

    /**
     * encryptedTransfer
     * - Called by a sender to transfer an encrypted amount to `to`.
     * - The contract does not check plain amounts; it only appends/records ciphertexts
     *   and emits an event which off-chain or fhEVM coprocessors can use to verify and update state.
     *
     * Inputs:
     * - to: recipient address
     * - ciphertext: opaque ciphertext blob representing the transfer amount or a proof.
     *
     * In a real fhEVM deployment, validators/coprocessors would verify the encrypted transfer
     * and produce a new encrypted balance for both parties; then a proof or updated ciphertext
     * would be submitted. This demo shows the on-chain interface.
     */
    function encryptedTransfer(address to, bytes calldata ciphertext) external {
        require(to != address(0), "invalid to");
        // store or append ciphertext as a record of an incoming transfer
        if (encryptedBalance[to].length == 0) {
            encryptedBalance[to] = ciphertext;
        } else {
            encryptedBalance[to] = abi.encodePacked(encryptedBalance[to], hex"3a", ciphertext);
        }
        // For sender, we append a "spent" marker so historical state is visible.
        bytes memory spentMarker = abi.encodePacked(hex"5350494E54", ciphertext); // "SPINT" + ciphertext
        if (encryptedBalance[msg.sender].length == 0) {
            encryptedBalance[msg.sender] = spentMarker;
        } else {
            encryptedBalance[msg.sender] = abi.encodePacked(encryptedBalance[msg.sender], hex"3a", spentMarker);
        }

        emit EncryptedTransfer(msg.sender, to, ciphertext);
        emit EncryptedBalanceUpdated(to, encryptedBalance[to]);
        emit EncryptedBalanceUpdated(msg.sender, encryptedBalance[msg.sender]);
    }

    /**
     * helper to read entire ciphertext for an account (view)
     * - Returns opaque bytes; public on-chain (as required), but unreadable without keys.
     */
    function getEncryptedBalance(address who) external view returns (bytes memory) {
        return encryptedBalance[who];
    }
}
