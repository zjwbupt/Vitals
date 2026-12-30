<img src="docs/icon.png" width="64" alt="">

# Vitals

[English](README.md) | **简体中文**

在 Mac 菜单栏显示 CPU 占用和内存压力。点开可以看历史曲线、每个核心的负载、内存构成和占用最高的 App。

<img src="docs/classic.zh-CN.png" width="300" alt="经典外观：亚麻布底纹上的镀铬表盘"> <img src="docs/modern.zh-CN.png" width="300" alt="现代外观：简洁的图表和数字">

*“经典”和“现代”两种外观，图中为示例数据。*

## 安装

需要 macOS 26 和 Xcode 26 或更高版本。

```sh
git clone https://github.com/zjwbupt/Vitals.git
cd Vitals
./build.sh --install
```

脚本会编译 Vitals，把它装到“应用程序”并打开。

## 使用

- **点击菜单栏图标**：打开面板。
- **点击齿轮**：更换外观、菜单栏样式和刷新间隔，或设置登录时打开。
- **点击电源按钮**：退出。

App 的 CPU 百分比以整机为 100%，所以会比“活动监视器”里的数字小。
