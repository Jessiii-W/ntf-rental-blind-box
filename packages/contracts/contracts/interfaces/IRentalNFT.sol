// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

/**
 * @title IRentalNFT
 * @notice 可租赁 NFT 的接口（配合 ERC4907）：挂单、租用、归还、查询
 * @dev 「租赁中」与「租户/到期」由 ERC4907 的 user、userExpires 表达；本接口只增加挂单与支付逻辑
 */
interface IRentalNFT {
    /// @notice 某 token 的租赁/挂单信息（isRented/tenant/expiresAt 与 ERC4907 的 user、userExpires 一致）
    struct RentalInfo {
        bool isRented;       // 当前是否在租（即 userOf(tokenId) != address(0)）
        address tenant;     // 租户（即 userOf(tokenId)）
        uint64 expiresAt;   // 租赁到期时间（即 userExpires(tokenId)）
        uint256 pricePerDay; // 挂单时的每日租金（wei）
        uint256 maxDurationDays; // 挂单时单次最长可租天数
    }

    /// @notice 所有者将 tokenId 挂单出租
    function listForRent(uint256 tokenId, uint256 pricePerDay, uint256 maxDurationDays) external;

    /// @notice 取消挂单（仅所有者；若在租中则不可取消）
    function cancelListing(uint256 tokenId) external;

    /// @notice 租户支付租金，租用 tokenId；合约内部会调用 setUser(tokenId, msg.sender, expires)
    /// @param daysToRent 租用天数；msg.value 须等于 pricePerDay * daysToRent
    function rent(uint256 tokenId, uint256 daysToRent) external payable;

    /// @notice 租赁到期后，任何人可调用以清空 user 存储（可选，节省后续读成本）
    function returnRental(uint256 tokenId) external;

    /// @notice 查询挂单与租赁信息（可基于 userOf/userExpires 与挂单 mapping 组装）
    function getRentalInfo(uint256 tokenId) external view returns (RentalInfo memory);

    /// @notice 当前「使用方」：租期内为租户（userOf），否则为 owner（ownerOf）
    function currentUserOf(uint256 tokenId) external view returns (address);
}
