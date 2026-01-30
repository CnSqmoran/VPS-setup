#!/bin/bash

# 定义颜色，让输出更直观
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
SKYBLUE='\033[0;36m'
PLAIN='\033[0m'

echo -e "${SKYBLUE}==========================================================${PLAIN}"
echo -e "${SKYBLUE}      香港云服务器专属：S-UI 面板 + BBR + 环境初始化一键脚本      ${PLAIN}"
echo -e "${SKYBLUE}      适用于 Ubuntu 20.04 / 22.04 / 24.04 系统      ${PLAIN}"
echo -e "${SKYBLUE}==========================================================${PLAIN}"

# 1. 检查是否为 Root 用户
if [[ $EUID -ne 0 ]]; then
   echo -e "${RED}错误：请使用 root 用户运行此脚本！${PLAIN}"
   exit 1
fi

# 2. 系统更新与基础组件安装
echo -e "${YELLOW}[1/5] 正在更新系统并安装基础组件... (可能需要几分钟)${PLAIN}"
apt update -y && apt upgrade -y
apt install -y curl wget tar socat git openssl

# 3. 开启 Google BBR 加速 (防断流/提速关键)
echo -e "${YELLOW}[2/5] 正在配置 BBR 拥塞控制算法...${PLAIN}"
if ! grep -q "net.core.default_qdisc=fq" /etc/sysctl.conf; then
    echo "net.core.default_qdisc=fq" >> /etc/sysctl.conf
    echo "net.ipv4.tcp_congestion_control=bbr" >> /etc/sysctl.conf
    sysctl -p
    echo -e "${GREEN}BBR 已开启！${PLAIN}"
else
    echo -e "${GREEN}BBR 之前已开启，跳过。${PLAIN}"
fi

# 4. 时间同步 (Reality 协议对时间极其敏感)
echo -e "${YELLOW}[3/5] 正在同步服务器时间 (香港时区)...${PLAIN}"
timedatectl set-timezone Asia/Hong_Kong
timedatectl set-ntp true
echo -e "${GREEN}当前时间：$(date)${PLAIN}"

# 5. 安装 S-UI 面板
echo -e "${YELLOW}[4/5] 准备安装 S-UI 面板...${PLAIN}"
echo -e "${RED}>>> 注意：接下来的安装过程中，请根据提示输入 'y' 确认安装，并设置用户名、密码和端口！ <<<${PLAIN}"
sleep 3

# 调用官方脚本安装
bash <(curl -Ls https://raw.githubusercontent.com/alireza0/s-ui/main/install.sh)

# 6. 生成 Reality 密钥对 (利用已安装的 sing-box 核心)
echo -e "${YELLOW}[5/5] 正在为你生成 Reality 专用密钥对...${PLAIN}"
sleep 2

# 尝试寻找 sing-box 二进制文件路径 (通常在 /usr/local/s-ui/bin/sing-box)
SB_PATH="/usr/local/s-ui/bin/sing-box"
if [ -f "$SB_PATH" ]; then
    KEYS=$($SB_PATH generate reality-keypair)
    PRIVATE_KEY=$(echo "$KEYS" | grep "Private Key" | awk '{print $3}')
    PUBLIC_KEY=$(echo "$KEYS" | grep "Public Key" | awk '{print $3}')
    SHORT_ID=$(openssl rand -hex 8) # 生成一个随机 Short ID
else
    # 如果找不到，提示用户手动生成
    PRIVATE_KEY="安装后在面板点击 Generate 生成"
    PUBLIC_KEY="安装后在面板点击 Generate 生成"
    SHORT_ID="安装后在面板点击 Generate 生成"
fi

# 7. 输出最终配置建议
clear
echo -e "${SKYBLUE}==========================================================${PLAIN}"
echo -e "${GREEN}🎉 恭喜！环境初始化与 S-UI 面板安装完成！${PLAIN}"
echo -e "${SKYBLUE}==========================================================${PLAIN}"
echo ""
echo -e "${YELLOW}请保存以下重要信息，稍后填入面板：${PLAIN}"
echo -e "----------------------------------------------------------"
echo -e "🔑 [Reality 配置专用]"
echo -e "Private Key (私钥): ${RED}${PRIVATE_KEY}${PLAIN}"
echo -e "Public Key  (公钥): ${RED}${PUBLIC_KEY}${PLAIN}"
echo -e "Short ID    (简码): ${RED}${SHORT_ID}${PLAIN}"
echo -e "----------------------------------------------------------"
echo -e "🌐 [推荐配置参数]"
echo -e "1. 稳定线路 (Reality):"
echo -e "   - Port: 443"
echo -e "   - Dest: www.apple.com:443 (或 www.hkt.com:443)"
echo -e "   - SNI:  www.apple.com"
echo -e ""
echo -e "2. 极速线路 (Hysteria 2):"
echo -e "   - Port Hopping (端口跳跃): 20000-40000"
echo -e "   - Obfs (混淆): salamander"
echo -e "----------------------------------------------------------"
echo -e "👉 请立即访问面板地址登录配置：http://你的IP:你设置的端口"
echo -e "${SKYBLUE}==========================================================${PLAIN}"
