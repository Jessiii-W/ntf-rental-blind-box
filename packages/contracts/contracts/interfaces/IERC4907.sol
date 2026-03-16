// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

/**
 * @title IERC4907
 * @notice EIP-4907: 租赁 NFT 扩展 — 为 ERC-721 增加「使用者」角色与过期时间
 * @dev 见 https://eips.ethereum.org/EIPS/eip-4907
 */
interface IERC4907 {
    /// @notice 当某 NFT 的 user 或 expires 变更时发出
    event UpdateUser(
        uint256 indexed tokenId,
        address indexed user,
        uint64 expires
    );

    /// @notice 设置 NFT 的「使用者」与过期时间（仅 owner 或 approved 可调用）
    /// @param tokenId  token ID
    /// @param user     使用者地址，0 表示无使用者
    /// @param expires  UNIX 时间戳，在此时间之前 user 有效
    function setUser(uint256 tokenId, address user, uint64 expires) external;

    /// @notice 当前有效使用者；已过期或未设置时返回 address(0)
    function userOf(uint256 tokenId) external view returns (address);

    /// @notice 使用者权限的过期时间戳；无使用者时返回 0
    function userExpires(uint256 tokenId) external view returns (uint256);
}
