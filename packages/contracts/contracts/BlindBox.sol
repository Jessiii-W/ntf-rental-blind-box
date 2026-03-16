// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "./RentalNFT.sol";
import "./libs/Errors.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/**
 * @title BlindBox
 * @notice 盲盒：用户支付 price，按概率随机获得一款 RentalNFT
 */
contract BlindBox is ReentrancyGuard {
    event OpenBox(
        address indexed user,
        uint256 indexed tokenId,
        uint256 styleId
    );

    RentalNFT public immutable rentalNFT;
    uint256 public immutable price;

    /// @dev 款式 id 列表，与 _probabilityBps 一一对应
    uint256[] private _styleIds;
    /// @dev 各款式概率（万分之一），总和应为 10000
    uint256[] private _probabilityBps;

    constructor(
        address rentalNFT_,
        uint256 price_,
        uint256[] memory styleIds_,
        uint256[] memory probabilityBps_
    ) {
        if (styleIds_.length != probabilityBps_.length)
            revert Errors.InvalidProbabilityConfig();
        uint256 sum;
        for (uint256 i = 0; i < probabilityBps_.length; i++) {
            sum += probabilityBps_[i];
        }
        if (sum != 10_000) revert Errors.InvalidProbabilityConfig();

        rentalNFT = RentalNFT(rentalNFT_);
        price = price_;
        _styleIds = styleIds_;
        _probabilityBps = probabilityBps_;
    }

    /**
     * @notice 开一次盲盒：付 price，随机获得一枚 NFT
     */
    function openBox() external payable nonReentrant {
        if (msg.value < price) revert Errors.InsufficientPayment(0);

        uint256 styleId = _pickStyle();
        uint256 tokenId = rentalNFT.mint(msg.sender);
        rentalNFT.setStyle(tokenId, styleId);

        emit OpenBox(msg.sender, tokenId, styleId);
    }

    /// @dev 按概率随机选一个款式
    function _pickStyle() internal view returns (uint256) {
        uint256 seed = uint256(
            keccak256(
                abi.encodePacked(block.prevrandao, block.timestamp, msg.sender)
            )
        );
        uint256 r = seed % 10_000;
        uint256 cumulative;
        for (uint256 i = 0; i < _probabilityBps.length; i++) {
            cumulative += _probabilityBps[i];
            if (r < cumulative) return _styleIds[i];
        }
        return _styleIds[_styleIds.length - 1];
    }

    /// @notice 查询款式与概率配置（只读）
    function getConfig()
        external
        view
        returns (uint256[] memory styleIds, uint256[] memory probabilityBps)
    {
        return (_styleIds, _probabilityBps);
    }
}
