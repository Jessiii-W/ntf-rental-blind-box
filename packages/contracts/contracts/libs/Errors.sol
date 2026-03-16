// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

library Errors {
    error NFTNotExist(uint256 tokenId);
    error NotOwnerOrApproved(address sender);
    error NotOwner(address sender);
    error NotMinter(address sender);
    error NotListed(uint256 tokenId);
    error AlreadyRented(uint256 tokenId);
    error InsufficientPayment(uint256 tokenId);
    error ExceedsMaxDuration(uint256 tokenId);
    error TransferFailed();
    error InvalidProbabilityConfig();
}
