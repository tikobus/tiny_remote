# Tiny Remote（LAN-only TailRemote 裁剪版）

本项目基于 [TailRemote](https://github.com/LewisOrton/tailremote) 裁剪而来，**只保留局域网 / VPN 直连（Direct Network）**，移除了 Tailscale、Tailnet、DERP、relay 中继、节点发现以及反向控制/切换方向等远程中继能力。

## 当前保留的功能

- macOS 原生 Host（AppKit Hub、屏幕采集、VideoToolbox 编码、Opus 音频、输入/剪贴板/文件传输、虚拟显示器、Wake-on-LAN）
- **Direct Network**：本机 IPv4 网卡自动枚举、端口配置（默认 `7444`，排除本地控制端口 `17581`）、访问令牌 / 浏览器 cookie 鉴权、二维码与分享链接
- Web 客户端（任何现代浏览器直接访问 `http://<本机 IP>:<Direct 端口>/?token=<token>`）
- 纯 C11 WebRTC Host 引擎 `tailrtc`（已移除 Tailscale 地址过滤相关的配置与 API）
- 本地控制接口仅监听 `127.0.0.1:17581`，拒绝未知 Host 与带 `X-Forwarded-For` 的请求

## 目录结构

- `macos/` — macOS Host Swift 源码、打包脚本与测试
- `web/` — 浏览器端查看器与界面资源
- `tailrtc/` — 纯 C11 WebRTC 引擎（含最小化 Mbed TLS 依赖缓存 `.deps/`）
- `shared/` — 通用 C 头文件/实现（MiniQr、TailOpus、传输限速）
- `scripts/minify-web.py` — Release 构建时压缩 Web 资源

## 构建（macOS）

要求 macOS 13+、Swift 6 / Command Line Tools（或完整 Xcode）。

```bash
# Debug 构建
./macos/build.sh --debug

# Release 构建
./macos/build.sh --release

# 安装到 ~/Applications 并软链 CLI
./macos/install.sh
```

WebRTC 二进制依赖默认通过 SwiftPM 从 `stasel/WebRTC` 158.0.0 下载；如果离线或网络受限，可指定本地 `WebRTC.xcframework`：

```bash
TAILREMOTE_WEBRTC_LOCAL_PATH=/path/to/WebRTC.xcframework ./macos/build.sh --release
```

`macos/build.sh` 已固定使用 `--build-system native`，以规避当前工具链下默认 SwiftPM 构建系统在部分系统上的 plist 解析错误。

## CLI 与本地控制

```bash
tailremote start                  # 后台启动 Host
tailremote status                 # 查看状态与 Direct Network 地址
tailremote direct on [--port N]   # 开启 Direct Network
tailremote direct off             # 关闭
tailremote direct rotate-token    # 重置访问令牌
tailremote url                    # 打印分享链接
```

## 测试

- `tailrtc/` C 测试：

```bash
cmake -S tailrtc -B /tmp/tailrtc-tests -DCMAKE_BUILD_TYPE=Debug
cmake --build /tmp/tailrtc-tests -j
ctest --test-dir /tmp/tailrtc-tests --output-on-failure
```

- Swift 测试位于 `macos/Tests/`；由于依赖 `XCTest`，需要完整 Xcode 环境运行 `swift test --package-path macos --build-system native`，仅安装 Command Line Tools 时无法运行。

## 许可

AGPL-3.0，详见 `LICENSE` 与 `THIRD_PARTY_LICENSES.md`。
