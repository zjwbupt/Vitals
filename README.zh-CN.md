<img src="docs/icon.png" width="64" alt="">

# Vitals

[English](README.md) | **简体中文**

在 Mac 菜单栏显示 CPU 占用、内存压力和网速。点开可以看历史曲线、每个核心的负载、内存构成和占用最高的 App。

<img src="docs/menubar.zh-CN.png" width="610" alt="Vitals 在菜单栏上的三种样式：数值、量表、图表">

*三种菜单栏样式。*

<img src="docs/classic.zh-CN.png" width="300" alt="经典外观：亚麻布底纹上的镀铬表盘"> <img src="docs/modern.zh-CN.png" width="300" alt="现代外观：简洁的图表和数字">

*两种面板外观：“经典”和“现代”。图中均为示例数据。*

## 安装

需要 macOS 26 或更高版本，支持 Apple 芯片和 Intel。

1. **[下载 Vitals.dmg](https://github.com/zjwbupt/Vitals/releases/latest/download/Vitals.dmg)**，打开后把 Vitals 拖到“应用程序”。
2. 打开 Vitals。它没有经过 Apple 公证，所以第一次会被 macOS 拦下，点“完成”。
3. 打开“系统设置 → 隐私与安全性”，往下滚动，点“仍要打开”。只需操作一次。

## 使用

- **点击菜单栏图标**：打开面板。
- **点击齿轮**：更换外观、菜单栏样式和刷新间隔，或设置登录时打开。
- **点击电源按钮**：退出。

App 的 CPU 百分比以整机为 100%，所以会比“活动监视器”里的数字小。

## 从源码编译

需要 Xcode 26 或更高版本。以下命令会编译 Vitals，把它装到“应用程序”并打开：

```sh
git clone https://github.com/zjwbupt/Vitals.git
cd Vitals
./build.sh --install
```
