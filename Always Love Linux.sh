# 添加执行权限
#!/bin/bash

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# 设备类型包定义
PC_PACKAGES=(
    "gcc" "g++" "make" "cmake" "git" "curl" "wget" "vim" "htop" "tree"
    "unzip" "build-essential" "pkg-config" "autoconf" "automake" "libtool"
    "python3" "python3-pip" "nodejs" "npm" "code" "vlc" "chromium-browser"
    "filezilla" "gimp" "inkscape" "ffmpeg" "vlc"
)

SERVER_PACKAGES=(
    "gcc" "g++" "make" "cmake" "git" "curl" "wget" "vim" "htop" "tree"
    "unzip" "build-essential" "pkg-config" "autoconf" "automake" "libtool"
    "python3" "python3-pip" "nodejs" "npm" "nginx" "mysql-server" "postgresql"
    "redis-server" "docker.io" "docker-compose" "fail2ban" "ufw" "htop" "iotop"
    "nethogs" "sysstat" "logrotate"
)

# 国内镜像源配置
MIRROR_SOURCES=(
    "阿里云镜像源|aliyun"
    "腾讯云镜像源|tencent" 
    "华为云镜像源|huawei"
    "清华镜像源|tuna"
    "中科大镜像源|ustc"
    "官方源|official"
)

# 全局变量
DISTRO=""
UPDATE_CMD=""
INSTALL_CMD=""
CHECK_CMD=""
DEVICE_TYPE=""
SELECTED_PACKAGES=()
MIRROR_CHOICE=""

# 检测发行版
detect_distro() {
    if [ -f /etc/os-release ]; then
        . /etc/os-release
        DISTRO=$ID
    elif type lsb_release >/dev/null 2>&1; then
        DISTRO=$(lsb_release -si | tr '[:upper:]' '[:lower:]')
    else
        echo -e "${RED}无法检测Linux发行版${NC}"
        exit 1
    fi
    
    echo -e "${GREEN}检测到发行版: $DISTRO${NC}"
}

# 设置包管理器命令
setup_package_manager() {
    case $DISTRO in
        ubuntu|debian)
            UPDATE_CMD="sudo apt update"
            INSTALL_CMD="sudo apt install -y"
            CHECK_CMD="dpkg -l"
            ;;
        centos|rhel|fedora|rocky)
            if [ "$DISTRO" = "fedora" ]; then
                UPDATE_CMD="sudo dnf update -y"
                INSTALL_CMD="sudo dnf install -y"
            else
                UPDATE_CMD="sudo yum update -y"
                INSTALL_CMD="sudo yum install -y"
            fi
            CHECK_CMD="rpm -q"
            ;;
        arch|manjaro)
            UPDATE_CMD="sudo pacman -Sy"
            INSTALL_CMD="sudo pacman -S --noconfirm"
            CHECK_CMD="pacman -Q"
            ;;
        opensuse*)
            UPDATE_CMD="sudo zypper refresh"
            INSTALL_CMD="sudo zypper install -y"
            CHECK_CMD="rpm -q"
            ;;
        *)
            echo -e "${RED}不支持的发行版: $DISTRO${NC}"
            exit 1
            ;;
    esac
}

# 检查包是否已安装
is_package_installed() {
    local package=$1
    
    case $DISTRO in
        ubuntu|debian)
            $CHECK_CMD | grep -q "^ii  $package "
            return $?
            ;;
        centos|rhel|fedora|rocky|opensuse*)
            $CHECK_CMD $package >/dev/null 2>&1
            return $?
            ;;
        arch|manjaro)
            $CHECK_CMD $package >/dev/null 2>&1
            return $?
            ;;
    esac
}

# 更换镜像源
change_mirror() {
    echo -e "${CYAN}请选择镜像源:${NC}"
    for i in "${!MIRROR_SOURCES[@]}"; do
        echo "$((i+1)). ${MIRROR_SOURCES[$i]%%|*}"
    done
    
    read -p "请输入选择 (1-${#MIRROR_SOURCES[@]}): " mirror_choice
    case $mirror_choice in
        [1-${#MIRROR_SOURCES[@]}])
            MIRROR_CHOICE="${MIRROR_SOURCES[$((mirror_choice-1))]#*|}"
            apply_mirror
            ;;
        *)
            echo -e "${YELLOW}使用默认源${NC}"
            MIRROR_CHOICE="official"
            ;;
    esac
}

# 应用镜像源
apply_mirror() {
    echo -e "${BLUE}正在配置 $MIRROR_CHOICE 镜像源...${NC}"
    
    case $DISTRO in
        ubuntu|debian)
            apply_ubuntu_mirror
            ;;
        centos|fedora|rocky)
            apply_centos_mirror
            ;;
        arch|manjaro)
            apply_arch_mirror
            ;;
        opensuse*)
            apply_opensuse_mirror
            ;;
    esac
}

apply_ubuntu_mirror() {
    local mirror_url=""
    case $MIRROR_CHOICE in
        aliyun) mirror_url="http://mirrors.aliyun.com/ubuntu/" ;;
        tencent) mirror_url="http://mirrors.cloud.tencent.com/ubuntu/" ;;
        huawei) mirror_url="http://mirrors.huaweicloud.com/ubuntu/" ;;
        tuna) mirror_url="https://mirrors.tuna.tsinghua.edu.cn/ubuntu/" ;;
        ustc) mirror_url="https://mirrors.ustc.edu.cn/ubuntu/" ;;
        official) return ;;
    esac
    
    sudo cp /etc/apt/sources.list /etc/apt/sources.list.backup
    sudo sed -i "s|http://.*.ubuntu.com/ubuntu/|$mirror_url|g" /etc/apt/sources.list
    echo -e "${GREEN}Ubuntu 镜像源已更换为 $MIRROR_CHOICE${NC}"
}

apply_centos_mirror() {
    local mirror_url=""
    case $MIRROR_CHOICE in
        aliyun) 
            if [ "$DISTRO" = "centos" ]; then
                mirror_url="http://mirrors.aliyun.com/centos/"
            else
                mirror_url="http://mirrors.aliyun.com/fedora/"
            fi
            ;;
        tencent) mirror_url="http://mirrors.cloud.tencent.com/centos/" ;;
        huawei) mirror_url="http://mirrors.huaweicloud.com/centos/" ;;
        tuna) 
            if [ "$DISTRO" = "centos" ]; then
                mirror_url="https://mirrors.tuna.tsinghua.edu.cn/centos/"
            else
                mirror_url="https://mirrors.tuna.tsinghua.edu.cn/fedora/"
            fi
            ;;
        ustc) 
            if [ "$DISTRO" = "centos" ]; then
                mirror_url="https://mirrors.ustc.edu.cn/centos/"
            else
                mirror_url="https://mirrors.ustc.edu.cn/fedora/"
            fi
            ;;
        official) return ;;
    esac
    
    if [ "$DISTRO" = "centos" ]; then
        sudo sed -i "s|^mirrorlist=|#mirrorlist=|g" /etc/yum.repos.d/CentOS-*.repo
        sudo sed -i "s|^#baseurl=|baseurl=|g" /etc/yum.repos.d/CentOS-*.repo
        sudo sed -i "s|http://mirror.centos.org/centos/|$mirror_url|g" /etc/yum.repos.d/CentOS-*.repo
    fi
    echo -e "${GREEN}$DISTRO 镜像源已更换为 $MIRROR_CHOICE${NC}"
}

apply_arch_mirror() {
    local mirror_url=""
    case $MIRROR_CHOICE in
        aliyun) mirror_url="Server = http://mirrors.aliyun.com/archlinux/" ;;
        tencent) mirror_url="Server = http://mirrors.cloud.tencent.com/archlinux/" ;;
        tuna) mirror_url="Server = https://mirrors.tuna.tsinghua.edu.cn/archlinux/" ;;
        ustc) mirror_url="Server = https://mirrors.ustc.edu.cn/archlinux/" ;;
        official) return ;;
    esac
    
    sudo cp /etc/pacman.d/mirrorlist /etc/pacman.d/mirrorlist.backup
    echo "$mirror_url" | sudo tee /etc/pacman.d/mirrorlist > /dev/null
    echo -e "${GREEN}Arch Linux 镜像源已更换为 $MIRROR_CHOICE${NC}"
}

apply_opensuse_mirror() {
    echo -e "${YELLOW}openSUSE 镜像源更换需要手动配置，请参考对应镜像站文档${NC}"
}

# 选择设备类型
select_device_type() {
    echo -e "${CYAN}请选择设备类型:${NC}"
    echo "1. PC (桌面版)"
    echo "2. Server (服务器版)"
    
    read -p "请输入选择 (1-2): " device_choice
    case $device_choice in
        1) 
            DEVICE_TYPE="pc"
            echo -e "${GREEN}已选择: PC${NC}"
            ;;
        2) 
            DEVICE_TYPE="server" 
            echo -e "${GREEN}已选择: Server${NC}"
            ;;
        *) 
            echo -e "${RED}无效选择，默认使用 PC${NC}"
            DEVICE_TYPE="pc"
            ;;
    esac
}

# 包选择菜单
package_selection_menu() {
    local packages=()
    if [ "$DEVICE_TYPE" = "pc" ]; then
        packages=("${PC_PACKAGES[@]}")
        echo -e "${CYAN}PC 常用包选择 (空格选择/取消，回车确认):${NC}"
    else
        packages=("${SERVER_PACKAGES[@]}")
        echo -e "${CYAN}Server 常用包选择 (空格选择/取消，回车确认):${NC}"
    fi
    
    selected=()
    for i in "${!packages[@]}"; do
        selected[$i]="false"
    done
    
    while true; do
        clear
        echo -e "${CYAN}选择要安装的包 (空格选择/取消，a全选，c确认):${NC}"
        echo "========================================"
        
        for i in "${!packages[@]}"; do
            if [ "${selected[$i]}" = "true" ]; then
                echo -e "${GREEN}[✓] $((i+1)). ${packages[$i]}${NC}"
            else
                echo -e "${YELLOW}[ ] $((i+1)). ${packages[$i]}${NC}"
            fi
        done
        
        echo "========================================"
        echo -e "操作: 空格-选择/取消  a-全选  c-确认选择"
        read -rsn1 key
        
        case $key in
            ' ') 
                read -rsn1 -t 0.1 num
                if [[ $num =~ [0-9] ]]; then
                    index=$((num-1))
                    if [ $index -ge 0 ] && [ $index -lt ${#packages[@]} ]; then
                        if [ "${selected[$index]}" = "true" ]; then
                            selected[$index]="false"
                        else
                            selected[$index]="true"
                        fi
                    fi
                fi
                ;;
            'a'|'A')
                for i in "${!selected[@]}"; do
                    selected[$i]="true"
                done
                ;;
            'c'|'C')
                break
                ;;
        esac
    done
    
    # 收集选择的包
    SELECTED_PACKAGES=()
    for i in "${!packages[@]}"; do
        if [ "${selected[$i]}" = "true" ]; then
            SELECTED_PACKAGES+=("${packages[$i]}")
        fi
    done
    
    echo -e "${GREEN}已选择 ${#SELECTED_PACKAGES[@]} 个包${NC}"
}

# 安装选择的包
install_selected_packages() {
    if [ ${#SELECTED_PACKAGES[@]} -eq 0 ]; then
        echo -e "${YELLOW}没有选择要安装的包${NC}"
        return
    fi
    
    echo -e "${BLUE}开始安装选择的包...${NC}"
    
    # 更新包列表
    echo -e "${CYAN}更新包列表...${NC}"
    $UPDATE_CMD
    
    # 安装包
    for package in "${SELECTED_PACKAGES[@]}"; do
        if is_package_installed $package; then
            echo -e "${GREEN}$package 已安装 -- 跳过${NC}"
        else
            echo -e "${YELLOW}正在安装 $package...${NC}"
            if $INSTALL_CMD $package; then
                echo -e "${GREEN}$package 安装成功${NC}"
            else
                echo -e "${RED}$package 安装失败${NC}"
            fi
        fi
    done
}

# 安装面板
install_control_panel() {
    if [ "$DEVICE_TYPE" != "server" ]; then
        return
    fi
    
    echo
    echo -e "${CYAN}是否安装服务器管理面板?${NC}"
    echo "1. 1Panel (现代化面板)"
    echo "2. 宝塔面板 (传统面板)"
    echo "3. 跳过"
    
    read -p "请输入选择 (1-3): " panel_choice
    case $panel_choice in
        1)
            install_1panel
            ;;
        2)
            install_baota
            ;;
        *)
            echo -e "${YELLOW}跳过面板安装${NC}"
            ;;
    esac
}

install_1panel() {
    echo -e "${BLUE}开始安装 1Panel...${NC}"
    curl -sSL https://resource.fit2cloud.com/1panel/package/quick_start.sh -o quick_start.sh
    sudo bash quick_start.sh
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}1Panel 安装完成${NC}"
    else
        echo -e "${RED}1Panel 安装失败${NC}"
    fi
}

install_baota() {
    echo -e "${BLUE}开始安装宝塔面板...${NC}"
    if [ "$DISTRO" = "ubuntu" ] || [ "$DISTRO" = "debian" ]; then
        wget -O install.sh http://download.bt.cn/install/install-ubuntu_6.0.sh
    else
        wget -O install.sh http://download.bt.cn/install/install_6.0.sh
    fi
    sudo bash install.sh
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}宝塔面板安装完成${NC}"
    else
        echo -e "${RED}宝塔面板安装失败${NC}"
    fi
}

# 显示菜单
show_menu() {
    echo
    echo -e "${PURPLE}Always-Love-Linux${NC}"
    echo -e "${CYAN}设备类型: $DEVICE_TYPE${NC}"
    echo -e "${CYAN}发行版: $DISTRO${NC}"
    echo "1. 更换镜像源"
    echo "2. 选择并安装软件包"
    if [ "$DEVICE_TYPE" = "server" ]; then
        echo "3. 安装服务器面板"
    fi
    echo "0. 退出"
    echo
}

# 主函数
main() {
    # 检测系统信息
    detect_distro
    setup_package_manager
    
    # 选择设备类型
    select_device_type
    
    while true; do
        show_menu
        read -p "请选择操作: " choice
        
        case $choice in
            1)
                change_mirror
                ;;
            2)
                package_selection_menu
                install_selected_packages
                ;;
            3)
                if [ "$DEVICE_TYPE" = "server" ]; then
                    install_control_panel
                else
                    echo -e "${RED}此功能仅适用于服务器${NC}"
                fi
                ;;
            0)
                echo -e "${GREEN}再见！${NC}"
                exit 0
                ;;
            *)
                echo -e "${RED}无效选择${NC}"
                ;;
        esac
        
        echo
        read -p "按回车键继续..."
    done
}

# 运行主函数
main "$@"
