// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "./ERC4907A.sol";
import "./interfaces/IRentalNFT.sol";
import "./libs/Errors.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract RentalNFT is ERC4907A, IRentalNFT, ReentrancyGuard, Ownable {
    event ListForRent(
        uint256 indexed tokenId,
        uint256 pricePerDay,
        uint256 maxDurationDays
    );
    event CancelListing(uint256 indexed tokenId);
    event Rent(
        uint256 indexed tokenId,
        address indexed tenant,
        uint256 daysToRent
    );
    event ReturnRental(uint256 indexed tokenId);

    struct Listing {
        uint256 pricePerDay;
        uint256 maxDurationDays;
    }

    /// @dev 仅存挂单信息；租赁状态以 ERC4907 的 user/userExpires 为准
    mapping(uint256 => Listing) private _listings;

    /// @dev 盲盒合约地址，仅其可调用 mint / setStyle
    address public minter;

    /// @dev tokenId => 款式 id（由盲盒 setStyle 写入，用于元数据/前端）
    mapping(uint256 => uint256) private _style;

    constructor(
        string memory name_,
        string memory symbol_,
        address initialOwner_
    ) ERC4907A(name_, symbol_) Ownable(initialOwner_) {}

    /// @notice 设置盲盒合约为 minter（仅 owner，部署 BlindBox 后调用一次）
    function setMinter(address _minter) external onlyOwner {
        minter = _minter;
    }

    /// @notice 铸造一枚 NFT 给 to（仅 minter 可调，供 BlindBox 开盒使用）
    function mint(address to) external returns (uint256 tokenId) {
        if (msg.sender != minter) revert Errors.NotMinter(msg.sender);
        tokenId = _nextTokenId();
        _mint(to, 1); // 这里的1是数量
        return tokenId;
    }

    /// @notice 设置 token 的款式 id（仅 minter）
    function setStyle(uint256 tokenId, uint256 styleId) external {
        if (msg.sender != minter) revert Errors.NotMinter(msg.sender);
        _style[tokenId] = styleId;
    }

    /// @notice 查询 token 的款式 id
    function styleOf(uint256 tokenId) external view returns (uint256) {
        return _style[tokenId];
    }

    /**
     * @notice 所有者挂单出租
     */
    function listForRent(
        uint256 tokenId,
        uint256 pricePerDay,
        uint256 maxDurationDays
    ) external override {
        if (!_exists(tokenId)) revert Errors.NFTNotExist(tokenId);
        if (ownerOf(tokenId) != msg.sender) revert Errors.NotOwner(msg.sender);
        if (userOf(tokenId) != address(0)) revert Errors.AlreadyRented(tokenId);

        _listings[tokenId] = Listing({
            pricePerDay: pricePerDay,
            maxDurationDays: maxDurationDays
        });
        approve(address(this), tokenId);
        emit ListForRent(tokenId, pricePerDay, maxDurationDays);
    }

    /**
     * @notice 取消挂单（仅在未在租时允许）
     */
    function cancelListing(uint256 tokenId) external override {
        if (!_exists(tokenId)) revert Errors.NFTNotExist(tokenId);
        if (ownerOf(tokenId) != msg.sender) revert Errors.NotOwner(msg.sender);
        if (userOf(tokenId) != address(0)) revert Errors.AlreadyRented(tokenId);
        if (_listings[tokenId].pricePerDay == 0)
            revert Errors.NotListed(tokenId);

        delete _listings[tokenId];
        emit CancelListing(tokenId);
    }

    /**
     * @notice 租户支付租金，租用 tokenId
     * @dev 先更新 setUser 再转账，符合 CEI；nonReentrant 防止重入
     */
    function rent(
        uint256 tokenId,
        uint256 daysToRent
    ) external payable override nonReentrant {
        if (!_exists(tokenId)) revert Errors.NFTNotExist(tokenId);
        Listing storage list = _listings[tokenId];
        if (list.pricePerDay == 0) revert Errors.NotListed(tokenId);
        if (userOf(tokenId) != address(0)) revert Errors.AlreadyRented(tokenId);
        if (daysToRent == 0 || daysToRent > list.maxDurationDays)
            revert Errors.ExceedsMaxDuration(tokenId);

        uint256 totalRent = list.pricePerDay * daysToRent;
        if (msg.value < totalRent) revert Errors.InsufficientPayment(tokenId);

        address owner = ownerOf(tokenId);
        uint64 expiresAt = uint64(block.timestamp + daysToRent * 1 days);

        _setUser(tokenId, msg.sender, expiresAt);
        (bool ok, ) = owner.call{value: totalRent}("");
        if (!ok) revert Errors.TransferFailed();

        emit Rent(tokenId, msg.sender, daysToRent);
    }

    /**
     * @notice 租赁到期后，任何人可调用以清空 user 存储
     */
    function returnRental(uint256 tokenId) external override nonReentrant {
        if (block.timestamp < userExpires(tokenId)) return;
        _setUser(tokenId, address(0), 0);
        emit ReturnRental(tokenId);
    }

    function getRentalInfo(
        uint256 tokenId
    ) external view override returns (RentalInfo memory) {
        address tenant = userOf(tokenId);
        uint256 expires = userExpires(tokenId);
        Listing storage list = _listings[tokenId];
        return
            RentalInfo({
                isRented: tenant != address(0),
                tenant: tenant,
                expiresAt: uint64(expires),
                pricePerDay: list.pricePerDay,
                maxDurationDays: list.maxDurationDays
            });
    }

    function currentUserOf(
        uint256 tokenId
    ) external view override returns (address) {
        address u = userOf(tokenId);
        return u != address(0) ? u : ownerOf(tokenId);
    }
}
