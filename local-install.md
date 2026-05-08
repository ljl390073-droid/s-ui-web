# S-UI 本地上传安装指南

适用于无法访问 GitHub 的环境，通过手动上传 tar 包完成安装。

---

## 前置说明

- `s-ui-linux-amd64.tar` 是压缩包文件，不是目录，不能 cd 进去
- 解压后会在当前目录生成 `s-ui/` 文件夹

---

## 安装步骤

### 1. 上传文件

使用 Xftp / SCP 将 `s-ui-linux-amd64.tar` 上传到服务器 `/root` 目录。

### 2. 解压

```bash
cd ~
tar -xvf s-ui-linux-amd64.tar
```

### 3. 复制到安装路径

```bash
mkdir -p /usr/local/s-ui
cp -r ~/s-ui/* /usr/local/s-ui/
chmod +x /usr/local/s-ui/sui
chmod +x /usr/local/s-ui/s-ui.sh
```

### 4. 注册 systemd 服务

```bash
cp ~/s-ui/s-ui.service /etc/systemd/system/
systemctl daemon-reload
systemctl enable --now s-ui
```

### 5. 注册命令到 PATH

```bash
ln -sf /usr/local/s-ui/s-ui.sh /usr/bin/s-ui
```

---

## 验证安装

```bash
systemctl status s-ui
```

浏览器访问：

```
http://服务器IP:2095/app/
```

| 项目 | 默认值 |
|------|--------|
| 用户名 | admin |
| 密码 | admin |

---

## 日常管理

```bash
s-ui                          # 管理菜单
systemctl status s-ui         # 查看状态
systemctl restart s-ui        # 重启服务
systemctl stop s-ui           # 停止服务
journalctl -u s-ui -f         # 实时日志
```
