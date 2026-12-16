# Foldlet 2.0

本地编译的菜单栏工具，已在 macOS 27.3 的 Apple Silicon Mac 上运行。应用无网络连接或屏幕录制功能，无须开启登录启动。

## 安装

在 [Releases](https://github.com/YoyoLin008/Foldlet/releases/latest) 下载 `Foldlet.zip`。解压后把唯一的 `Foldlet.app` 移到「应用程序」，从那里打开。升级时先正常退出并替换旧版本，避免留下多份可被系统搜索到的 App。已安装同一版本时无需重复下载。

安装包面向 Apple Silicon，使用本地签名，未经 Apple 公证。如系统拦截下载的安装包，可按下方步骤从源码构建。

## 使用

- 点菜单栏的单箭头，或按 Control + Option + M，打开或收起横向小栏。图标栏显示已选且正在运行的 App，每个 App 一个图标。退出的 App 不会占位置。
- 点右侧齿轮、右键点单箭头，或再次打开 Foldlet，可以管理 App。打开「收起」开关会隐藏该 App 在系统菜单栏的图标。系统项目请在系统设置里调整。
- 默认情况下，点普通 App 会打开它。点菜单栏工具会让它的原图标在顶部显示 15 秒，方便点开原菜单。右键点小栏图标还可以选择打开 App、临时显示或移回菜单栏。
- 可选的辅助功能权限可让 Foldlet 尝试通过 AXPress 调用原菜单。实际表现取决于 App 和系统授权。macOS 27.3 将此权限归入「系统与 App 保护覆盖」，可能显示访问提示。无需授予全机控制权即可使用默认功能。
- 点击外部或按 Esc 收起小栏。关闭设置窗口后应用继续运行。正常退出 Foldlet 时恢复图标，再次启动后按上次选择收起。

## 文件和恢复

首次使用时仅选择文件 `~/Library/Group Containers/group.com.apple.controlcenter/Library/Preferences/group.com.apple.controlcenter.plist`。若文件选择器没有定位到它，按 Shift + Command + G 并粘贴该路径。

Foldlet 通过系统文件选择器记住单文件访问授权，读取控制中心设置 trackedApplications 中的 isAllowed 并用 defaults import 写回合并后的偏好。写入前检查格式和并发变化，之后回读修改的开关。此内部格式可能随系统更新变化，避免同时在系统设置和本应用中修改同一开关。强制退出、应用更新或授权失效后，如需手动恢复图标，可在「系统设置 → 菜单栏 → 菜单栏控制」重新允许对应 App 显示。要卸载，正常退出后将 Foldlet 移到废纸篓。

## 构建

在已安装 Xcode Command Line Tools 的 Mac 上，从仓库根目录运行以下命令。

```sh
./build.sh
```

脚本先运行设置读写和图标栏布局测试，再使用 Objective-C、AppKit 和 Carbon 编译应用。所有中间文件和测试副本都在临时目录中，完成后自动清理。仓库中仅生成 `Foldlet.zip`，不会替换当前安装。新构建可能需要重新选择设置文件。
