# NinebotDash 项目技能

以下技能安装在项目级 `.agents/skills/`，来源固定到 GitHub commit，供后续处理本仓库时按需调用。上游内容按原样保留；更新前先审阅变更。

| 技能 | 固定来源 | 用途 |
|---|---|---|
| `ios-xcode-build` | [iamgreatwk/ios-xcode-build](https://github.com/iamgreatwk/ios-xcode-build/tree/09e88a5486ac7ab1a5084df15701822e79134d78) @ `09e88a5486ac7ab1a5084df15701822e79134d78` | GitHub Actions、XCTest、未签名 IPA 与构建排障 |
| `core-bluetooth` | [dpearson2699/swift-ios-skills](https://github.com/dpearson2699/swift-ios-skills/tree/8d90fd121a263355a4fb44fd082af1416a5c1c2a/skills/core-bluetooth) @ `8d90fd121a263355a4fb44fd082af1416a5c1c2a` | CoreBluetooth 生命周期和 GATT 模式参考 |
| `ios-networking` | [dpearson2699/swift-ios-skills](https://github.com/dpearson2699/swift-ios-skills/tree/8d90fd121a263355a4fb44fd082af1416a5c1c2a/skills/ios-networking) @ `8d90fd121a263355a4fb44fd082af1416a5c1c2a` | URLSession、Network.framework、NWConnection 和路径监测 |
| `ios-swiftui-architect` | [Xopoko/build-swift-apps](https://github.com/Xopoko/build-swift-apps/tree/c9cb2c9a5f08335e0fac9a6fce4d485680093023/skills/ios-swiftui-architect) @ `c9cb2c9a5f08335e0fac9a6fce4d485680093023` | SwiftUI 状态归属、导航、弹层和布局 |

## 本项目适配约束

- 项目 iOS 最低部署目标为 **16.0**（见 [`NinebotDash.xcodeproj/project.pbxproj`](../../NinebotDash.xcodeproj/project.pbxproj)）。采用示例前先核对 API 可用版本；较新 API 必须有合适的 `#available` 分支和旧系统实现，不能直接抬高部署目标。
- `ios-xcode-build` 上游偏向 GitHub Release 发布；NinebotDash 当前交付使用 Actions artifact，并支持 IPA-only。不要仅因上游示例而更改发布方式、打开 APK job 或触发 Release。
- `core-bluetooth` 是通用 CoreBluetooth/GATT 参考，不包含任何车辆或控制器的私有协议定义。
- SwiftUI 改动优先沿用本仓库既有架构；技能中的示例是参考，不自动替换现有实现。

`ios-swiftui-architect` 所引用的共享异步状态文档也已放在 `.agents/shared/swiftui/async-state.md`，以保持其相对链接有效。
