# 桌面小宠物

macOS 桌面乐队。四个小男孩：戴眼镜和额带的鼓手、戴方框眼镜的吉他手、歪戴帽子和眼镜的键盘手，还有白衣服、背吉他、拿麦克风的主唱。平时在屏幕上闲逛，不出声。

## 运行

双击桌面上的 `桌面小宠物.app` 就能打开。

重新打包：

```bash
./Scripts/package.sh
```

开发时也可以：

```bash
./Scripts/run.sh
```

## Windows 版

推到 GitHub 后，Actions 会在 `windows-latest` 上自动打出 `桌面小宠物.exe`。下载 Actions 产物 `桌面小宠物-windows`，解压后双击 exe 就能用。

也可以在 Windows 电脑上双击 `windows/build_exe.bat`，生成 `windows/dist/桌面小宠物.exe`。

## 玩法

- 右下角有一座固定舞台
- 点中某一个人，他会跑到舞台上 solo 一段
- 右键这个人也可以选 `solo一段`
- 有人正在 solo 时，右键他可以选 `兄弟们一起来！`，全员上台一起表演
- 表演时动作更大、更快
- 菜单栏 `🎸` 可以 solo、隐藏或退出
