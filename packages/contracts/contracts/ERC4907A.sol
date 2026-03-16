// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "erc721a/contracts/ERC721A.sol";
import "./interfaces/IERC4907.sol";
import "./libs/Errors.sol";

/**
 * @title ERC4907A
 * @notice ERC721A + EIP-4907：在 ERC721A 上增加「使用者」角色与过期时间
 */
abstract contract ERC4907A is ERC721A, IERC4907 {
    struct UserInfo {
        address user;
        uint64 expires;
    }

    /// @dev tokenId => (user, expires)
    mapping(uint256 => UserInfo) private _users;

    constructor(
        string memory name_,
        string memory symbol_
    ) ERC721A(name_, symbol_) {}

    /// @notice 设置某 NFT 的使用者与过期时间（仅 owner 或 approved 可调用）
    function setUser(
        uint256 tokenId,
        address user,
        uint64 expires
    ) public virtual override {
        if (!_exists(tokenId)) {
            revert Errors.NFTNotExist(tokenId);
        }
        if (
            msg.sender != ownerOf(tokenId) &&
            msg.sender != getApproved(tokenId) &&
            !isApprovedForAll(ownerOf(tokenId), msg.sender)
        ) {
            revert Errors.NotOwnerOrApproved(msg.sender);
        }
        _setUser(tokenId, user, expires);
    }

    /// @dev 内部设置 user/expires（供子合约在 rent 等流程中调用，无需 owner 校验）
    function _setUser(
        uint256 tokenId,
        address user,
        uint64 expires
    ) internal virtual {
        _users[tokenId] = UserInfo({user: user, expires: expires});
        emit UpdateUser(tokenId, user, expires);
    }

    /// @notice 当前有效使用者；已过期或未设置时返回 address(0)
    function userOf(
        uint256 tokenId
    ) public view virtual override returns (address) {
        if (block.timestamp < _users[tokenId].expires) {
            return _users[tokenId].user;
        }
        return address(0);
    }

    /// @notice 使用者权限的过期时间戳
    function userExpires(
        uint256 tokenId
    ) public view virtual override returns (uint256) {
        return _users[tokenId].expires;
    }

    /// @dev transfer 时清空该 token 的 user，符合 EIP-4907 语义
    function _beforeTokenTransfers(
        address from,
        address to,
        uint256 startTokenId,
        uint256 quantity
    ) internal virtual override {
        // 调用父合约 ERC721A 的钩子（该钩子在 ERC721A 内为空实现，保留以便子合约扩展）
        super._beforeTokenTransfers(from, to, startTokenId, quantity);
        // 当 from != to 时，清空这批 token 的 user，符合 EIP-4907：转移后使用权失效
        if (from != to) {
            for (uint256 i = 0; i < quantity; i++) {
                uint256 tokenId = startTokenId + i;
                _users[tokenId].user = address(0);
                _users[tokenId].expires = 0;
                emit UpdateUser(tokenId, address(0), 0);
            }
        }
    }

    /// @dev 支持 IERC4907 的 interface id
    function supportsInterface(
        bytes4 interfaceId
    ) public view virtual override returns (bool) {
        return
            super.supportsInterface(interfaceId) ||
            interfaceId == type(IERC4907).interfaceId;
    }
}
