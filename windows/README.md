# 桌面小宠物 Windows 版

和 Mac 版同一套乐队：鼓手、吉他手、键盘手、主唱。平时在屏幕上闲逛，不出声。右下角有固定舞台。

## 直接使用

1. 打开 https://github.com/c1120999164/desktop-pet/releases/latest
2. 下载 `DesktopPet.exe`
3. 放到任意文件夹，双击运行
4. 如果出现「Windows 已保护你的电脑」，点 **更多信息**，再点 **仍要运行**
5. 程序不进任务栏。看屏幕右下角托盘里的 `🎸`

## 玩法

- 点中某一个人，他会跑到舞台上 solo 一段
- 右键这个人也可以选 `solo一段`
- 有人正在 solo 时，右键他可以选 `兄弟们一起来！`
- 托盘菜单可以显示 / 隐藏、solo、退出
- 平时不出声，只有表演时才出声

## 在 Windows 上自己打包

电脑需要先安装 Python 3.10 或更新版本，安装时勾选 Add python.exe to PATH。

双击 `build_exe.bat`。打好后，程序在：

```text
dist\桌面小宠物.exe
```

## 开发时直接运行

```bat
py -3 -m pip install -r requirements.txt
py -3 run_pet.py
```
