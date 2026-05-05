#!/bin/bash
# ============================================================
#  S-UI 一键安装 / 升级脚本
#  源仓库: https://github.com/qq48674431/s-ui-web
#  用法:   bash <(curl -Ls https://raw.githubusercontent.com/qq48674431/s-ui-web/main/install.sh)
# ============================================================

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

info()  { echo -e "${GREEN}[INFO]${NC}  $*"; }
warn()  { echo -e "${YELLOW}[WARN]${NC}  $*"; }
error() { echo -e "${RED}[ERROR]${NC} $*"; exit 1; }

REPO="qq48674431/s-ui-web"
INSTALL_DIR="/usr/local/s-ui"

[[ $EUID -ne 0 ]] && error "请以 root 身份运行此脚本"

# ============================================================
#  检测系统
# ============================================================
if [[ -f /etc/os-release ]]; then
    source /etc/os-release
    release=$ID
elif [[ -f /usr/lib/os-release ]]; then
    source /usr/lib/os-release
    release=$ID
else
    error "无法识别操作系统"
fi
info "操作系统: ${release}"

# ============================================================
#  检测架构
# ============================================================
detect_arch() {
    case "$(uname -m)" in
        x86_64 | x64 | amd64) echo 'amd64' ;;
        armv8* | armv8 | arm64 | aarch64) echo 'arm64' ;;
        *) error "不支持的 CPU 架构: $(uname -m)  (仅支持 amd64 / arm64)" ;;
    esac
}
ARCH=$(detect_arch)
info "CPU 架构: ${ARCH}"

# ============================================================
#  安装基础依赖
# ============================================================
install_deps() {
    info "安装基础依赖..."
    case "${release}" in
        centos | almalinux | rocky | oracle)
            yum -y update && yum install -y -q wget curl tar ;;
        fedora)
            dnf -y update && dnf install -y -q wget curl tar ;;
        arch | manjaro | parch)
            pacman -Syu --noconfirm wget curl tar ;;
        opensuse-tumbleweed)
            zypper refresh && zypper -q install -y wget curl tar ;;
        *)
            apt-get update && apt-get install -y -q wget curl tar ;;
    esac
}

# ============================================================
#  获取最新版本号
# ============================================================
get_latest_version() {
    local version
    version=$(curl -Ls "https://api.github.com/repos/${REPO}/releases/latest" \
        | grep '"tag_name":' | sed -E 's/.*"([^"]+)".*/\1/')
    [[ -z "$version" ]] && error "获取最新版本号失败，请检查网络或稍后重试"
    echo "$version"
}

# ============================================================
#  安装后配置
# ============================================================
config_after_install() {
    ${INSTALL_DIR}/sui migrate 2>/dev/null

    echo ""
    warn "安装/升级完成！建议修改面板默认设置以提升安全性"
    read -p "是否现在修改面板配置？[y/N]: " config_confirm

    if [[ "${config_confirm}" == "y" || "${config_confirm}" == "Y" ]]; then
        echo -e "输入 ${YELLOW}面板端口${NC} (留空保持默认 2095):"
        read config_port
        echo -e "输入 ${YELLOW}面板路径${NC} (留空保持默认 /app/):"
        read config_path
        echo -e "输入 ${YELLOW}订阅端口${NC} (留空保持默认 2096):"
        read config_subPort
        echo -e "输入 ${YELLOW}订阅路径${NC} (留空保持默认 /sub/):"
        read config_subPath

        params=""
        [ -z "$config_port" ]    || params="$params -port $config_port"
        [ -z "$config_path" ]    || params="$params -path $config_path"
        [ -z "$config_subPort" ] || params="$params -subPort $config_subPort"
        [ -z "$config_subPath" ] || params="$params -subPath $config_subPath"
        ${INSTALL_DIR}/sui setting ${params}

        read -p "是否修改管理员账号密码？[y/N]: " admin_confirm
        if [[ "${admin_confirm}" == "y" || "${admin_confirm}" == "Y" ]]; then
            read -p "设置用户名: " config_account
            read -p "设置密码:   " config_password
            ${INSTALL_DIR}/sui admin -username "${config_account}" -password "${config_password}"
        else
            echo -e "${YELLOW}当前管理员凭据:${NC}"
            ${INSTALL_DIR}/sui admin -show
        fi
    else
        if [[ ! -f "${INSTALL_DIR}/db/s-ui.db" ]]; then
            local rand_user=$(head -c 6 /dev/urandom | base64)
            local rand_pass=$(head -c 6 /dev/urandom | base64)
            echo ""
            warn "首次安装，已生成随机登录凭据:"
            echo -e "  ${GREEN}用户名: ${rand_user}${NC}"
            echo -e "  ${GREEN}密  码: ${rand_pass}${NC}"
            echo -e "  ${RED}忘记凭据可运行 s-ui 命令查看${NC}"
            ${INSTALL_DIR}/sui admin -username "${rand_user}" -password "${rand_pass}"
        else
            info "升级模式，保留原有配置"
        fi
    fi
}

# ============================================================
#  主安装流程
# ============================================================
install_sui() {
    local version="${1:-}"
    local pkg_name="s-ui-linux-${ARCH}.tar"

    if [[ -z "$version" ]]; then
        version=$(get_latest_version)
    fi
    info "即将安装 S-UI ${version}"

    local url="https://github.com/${REPO}/releases/download/${version}/${pkg_name}"
    local tmp_file="/tmp/${pkg_name}"

    info "下载 ${url} ..."
    wget -N --no-check-certificate -O "${tmp_file}" "${url}" || \
        error "下载失败，请检查网络连接或版本号是否正确"

    if systemctl is-active --quiet s-ui 2>/dev/null; then
        info "停止旧版 s-ui 服务..."
        systemctl stop s-ui
    fi

    info "解压安装包..."
    cd /tmp
    tar xvf "${pkg_name}"
    rm -f "${tmp_file}"

    chmod +x s-ui/sui s-ui/s-ui.sh 2>/dev/null

    if [[ -f s-ui/s-ui.sh ]]; then
        cp s-ui/s-ui.sh /usr/bin/s-ui
    fi
    cp -rf s-ui/ ${INSTALL_DIR}/
    cp -f s-ui/*.service /etc/systemd/system/ 2>/dev/null

    rm -rf /tmp/s-ui

    config_after_install

    if [[ -f /etc/systemd/system/sing-box.service ]]; then
        systemctl stop sing-box 2>/dev/null
        rm -f ${INSTALL_DIR}/bin/sing-box ${INSTALL_DIR}/bin/runSingbox.sh ${INSTALL_DIR}/bin/signal 2>/dev/null
    fi

    systemctl daemon-reload
    systemctl enable s-ui --now

    echo ""
    echo -e "${GREEN}========================================${NC}"
    echo -e "${GREEN}  S-UI ${version} 安装完成！${NC}"
    echo -e "${GREEN}========================================${NC}"
    echo ""
    echo -e "  面板地址:"
    ${INSTALL_DIR}/sui uri 2>/dev/null || echo "  http://<服务器IP>:2095/app/"
    echo ""
    echo "  管理命令:  s-ui"
    echo "  查看状态:  systemctl status s-ui"
    echo "  查看日志:  journalctl -u s-ui -f"
    echo "  重启服务:  systemctl restart s-ui"
    echo ""
}

# ============================================================
#  执行
# ============================================================
install_deps
install_sui "$1"
