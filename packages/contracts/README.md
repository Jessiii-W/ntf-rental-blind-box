# NFT 盲盒租赁 — 合约层

基于 **ERC721A** 与 **EIP-4907** 的 NFT 盲盒 + 租赁合约：用户支付开盲盒获得随机款式 NFT，持有者可挂单出租，租户支付租金获得有时间限制的使用权（owner 不变）。

## 合约结构

| 合约 / 接口 | 说明 |
|-------------|------|
| **IERC4907** | EIP-4907 接口：`setUser` / `userOf` / `userExpires`，双角色（owner + user）与过期时间。 |
| **ERC4907A** | ERC721A + 4907 扩展：内部维护 user/expires，transfer 时清空 user。 |
| **RentalNFT** | 可租赁 NFT：继承 ERC4907A，实现挂单、租用、归还、查询；支持由 BlindBox 作为 minter 铸造并设置款式。 |
| **BlindBox** | 盲盒：用户付 `price` 开盒，按配置概率随机得到一款 NFT（由 RentalNFT.mint + setStyle 完成）。 |

租赁状态由 EIP-4907 的 `user` / `userExpires` 表达，到期后 `userOf` 自动为 0，无需额外“归还”交易（可选调用 `returnRental` 清存储）。

## 依赖

- Node.js 18+
- pnpm（推荐，或 npm / yarn）

在仓库根目录执行：

```bash
pnpm install
```

## 脚本

```bash
# 编译
pnpm run build

# 测试（含 gas 报告）
pnpm run test

# 本地部署（Hardhat 内存网络）
pnpm run deploy
```

部署到本地节点或测试网：

```bash
npx hardhat run scripts/deploy.js --network localhost
# 或 --network <配置中的网络名>
```

## 部署顺序

1. 部署 **RentalNFT**：`(name, symbol, initialOwner)`。
2. 部署 **BlindBox**：`(rentalNFTAddress, price, styleIds[], probabilityBps[])`，其中 `probabilityBps` 为万分之一，总和 10000。
3. 调用 **RentalNFT.setMinter(blindBoxAddress)**（仅 owner 一次）。

示例见 `scripts/deploy.js`。

## 环境变量（可选）

部署到 zkSync Sepolia 等网络时，在 `packages/contracts` 下配置 `.env`（勿提交）：

- `ZKSYNC_SEPOLIA_RPC_URL`
- `PRIVATE_KEY`（64 或 66 字符 hex）
- `CHAIN_ID`（可选）

## 目录说明

```
contracts/
├── interfaces/     # IERC4907, IRentalNFT
├── libs/           # Errors
├── ERC4907A.sol    # ERC721A + 4907
├── RentalNFT.sol   # 可租赁 NFT + minter/mint/setStyle
└── BlindBox.sol    # 盲盒
scripts/
└── deploy.js       # 部署脚本
test/
└── BlindBox.test.js
```

## License

MIT
