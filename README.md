# 轻览

<p align="center">
  <img src="Resources/AppIcon/AppIconTransparent.png" width="112" alt="轻览 Logo">
</p>

<p align="center">
  一款轻量、克制、原生的 macOS 菜单栏状态工具。<br>
  网速与系统状态随时可见，所有数据仅在本机处理。
</p>

<p align="center">
  <a href="https://github.com/LiguanyaoAguan/QingLan/releases/latest"><strong>下载最新版</strong></a>
  ·
  <a href="https://github.com/LiguanyaoAguan/QingLan/releases/tag/v1.0.1">v1.0.1</a>
</p>

## 界面预览

### 菜单栏

![轻览菜单栏实时网速与内存信息](展示/轻览_菜单栏.png)

<table>
  <tr>
    <td width="46%" align="center"><strong>状态浮窗</strong></td>
    <td width="54%" align="center"><strong>设置界面</strong></td>
  </tr>
  <tr>
    <td valign="top"><img src="展示/轻览_浮窗.png" alt="轻览状态浮窗"></td>
    <td valign="top"><img src="展示/轻览_设置.png" alt="轻览设置界面"></td>
  </tr>
</table>

## 功能

- 菜单栏实时显示上传、下载及选定的系统指标。
- 点击菜单栏即可查看 CPU、内存、磁盘、电池与本次流量统计。
- 可分别启用实时网速、CPU、内存、磁盘和电池模块。
- 支持 1 秒、2 秒或 5 秒刷新频率，设置后立即生效。
- 使用 macOS 原生材质与状态栏交互，无 Dock 图标。
- 支持使用 macOS 官方机制设置登录时自动启动。
- 支持单实例运行，并提供明确的本机隐私说明。

## 下载与安装

1. 前往 [GitHub Releases](https://github.com/LiguanyaoAguan/QingLan/releases/latest) 下载最新的 DMG。
2. 打开 DMG，把“轻览”拖入“Applications”文件夹。
3. 启动轻览后，在菜单栏查看实时状态；点击数据区域打开浮窗。

当前公开构建使用临时签名，尚未经过 Apple 公证。其他 Mac 首次打开时，如果系统显示安全提示，请在 Finder 中右键“轻览”并选择“打开”。

## 系统要求

- Apple Silicon Mac（M1、M2、M3、M4 及后续芯片）
- macOS 14 Sonoma 或更高版本
- 当前版本暂不支持 Intel Mac

## 构建

```bash
git clone https://github.com/LiguanyaoAguan/QingLan.git
cd QingLan
./build.sh
```

构建产物为 `./轻览.app`。生成 DMG 安装包：

```bash
./package_release.sh
```

## 隐私与权限

- 所有数据仅在本机内存中计算。
- 不发起网络请求，也不上传系统数据。
- 不写入历史监控数据。
- 不读取用户文件内容。
- 不使用 `sudo` 或高权限 Helper。

## 技术栈

- Swift 6
- SwiftUI + AppKit
- `NSStatusItem` + `NSPopover`
- Mach Host Statistics
- BSD `getifaddrs`
- IOKit Power Sources

## 开源说明

- 项目代码采用 MIT License。
- 应用仅使用 Apple 系统框架，没有第三方运行时依赖。
- Logo 为项目原创资产。

## 后续候选

- 最近 60 秒网速曲线。
- 菜单栏项目拖动排序。
- 今日累计流量。
- CPU/内存阈值通知。
