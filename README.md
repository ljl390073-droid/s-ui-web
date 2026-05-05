# s-ui-web

基于 [S-UI](https://github.com/alireza0/s-ui) 转存的安装包，支持 amd64 / arm64 架构。

## 一键安装

```bash
bash <(curl -Ls https://raw.githubusercontent.com/qq48674431/s-ui-web/main/install.sh)
```

## 安装指定版本

```bash
bash <(curl -Ls https://raw.githubusercontent.com/qq48674431/s-ui-web/main/install.sh) v1.4.1
```

## 默认信息

| 项目 | 默认值 |
|------|--------|
| 面板端口 | 2095 |
| 面板路径 | /app/ |
| 订阅端口 | 2096 |
| 订阅路径 | /sub/ |
| 用户名/密码 | admin (首次安装会生成随机凭据) |

## 常用命令

```bash
s-ui                          # 管理菜单
systemctl status s-ui         # 查看状态
systemctl restart s-ui        # 重启服务
journalctl -u s-ui -f         # 实时日志
```

## 卸载

```bash
systemctl disable s-ui --now
rm -f /etc/systemd/system/s-ui.service /etc/systemd/system/sing-box.service
systemctl daemon-reload
rm -rf /usr/local/s-ui
rm -f /usr/bin/s-ui
```
