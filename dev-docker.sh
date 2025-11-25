#!/bin/bash

# We-MP-RSS 本地 Docker 开发启动脚本

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 打印带颜色的消息
print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# 检查 Docker 是否安装
check_docker() {
    if ! command -v docker &> /dev/null; then
        print_error "Docker 未安装，请先安装 Docker"
        exit 1
    fi
    
    if ! command -v docker-compose &> /dev/null; then
        print_error "docker-compose 未安装，请先安装 docker-compose"
        exit 1
    fi
    
    print_success "Docker 环境检查通过"
}

# 检查端口是否被占用
check_port() {
    if lsof -Pi :8001 -sTCP:LISTEN -t >/dev/null 2>&1 ; then
        print_warning "端口 8001 已被占用"
        read -p "是否要查看占用进程？(y/n) " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            lsof -i :8001
        fi
        read -p "是否继续？(y/n) " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            exit 1
        fi
    fi
}

# 创建必要的目录
create_dirs() {
    print_info "创建必要的目录..."
    mkdir -p data/cache data/files data/pdf data/markdown
    print_success "目录创建完成"
}

# 显示菜单
show_menu() {
    echo ""
    echo "======================================"
    echo "  We-MP-RSS 本地 Docker 开发工具"
    echo "======================================"
    echo ""
    echo "请选择操作："
    echo "  1) 构建并启动容器（前台运行，显示日志）"
    echo "  2) 构建并启动容器（后台运行）"
    echo "  3) 停止容器"
    echo "  4) 重启容器"
    echo "  5) 查看日志"
    echo "  6) 查看容器状态"
    echo "  7) 进入容器 Shell"
    echo "  8) 运行网络诊断"
    echo "  9) 重新构建镜像（清除缓存）"
    echo "  10) 完全清理（删除容器和镜像）"
    echo "  11) 清理数据并重新开始"
    echo "  0) 退出"
    echo ""
}

# 启动容器（前台）
start_foreground() {
    print_info "构建并启动容器（前台运行）..."
    docker-compose -f docker-compose.dev.yaml up --build
}

# 启动容器（后台）
start_background() {
    print_info "构建并启动容器（后台运行）..."
    docker-compose -f docker-compose.dev.yaml up -d --build
    print_success "容器已启动"
    echo ""
    print_info "访问地址: http://localhost:8001"
    print_info "默认账号: admin / admin@123"
    echo ""
    print_info "查看日志: docker-compose -f docker-compose.dev.yaml logs -f"
}

# 停止容器
stop_container() {
    print_info "停止容器..."
    docker-compose -f docker-compose.dev.yaml down
    print_success "容器已停止"
}

# 重启容器
restart_container() {
    print_info "重启容器..."
    docker-compose -f docker-compose.dev.yaml restart
    print_success "容器已重启"
}

# 查看日志
show_logs() {
    print_info "显示实时日志（按 Ctrl+C 退出）..."
    docker-compose -f docker-compose.dev.yaml logs -f
}

# 查看状态
show_status() {
    print_info "容器状态："
    docker-compose -f docker-compose.dev.yaml ps
}

# 进入容器
enter_container() {
    print_info "进入容器 Shell..."
    docker-compose -f docker-compose.dev.yaml exec we-mp-rss-dev /bin/bash
}

# 网络诊断
network_check() {
    print_info "运行网络诊断..."
    docker exec we-mp-rss-dev /app/docker-network-check.sh
}

# 重新构建
rebuild() {
    print_info "重新构建镜像（清除缓存）..."
    docker-compose -f docker-compose.dev.yaml build --no-cache
    print_success "镜像重建完成"
    read -p "是否立即启动？(y/n) " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        start_background
    fi
}

# 完全清理
clean_all() {
    print_warning "这将删除所有容器、镜像和卷（数据会保留在 ./data 目录）"
    read -p "确定要继续吗？(y/n) " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        print_info "清理中..."
        docker-compose -f docker-compose.dev.yaml down -v
        docker rmi we-mp-rss-we-mp-rss-dev 2>/dev/null || true
        print_success "清理完成"
    fi
}

# 清理数据
clean_data() {
    print_error "警告：这将删除所有数据（包括数据库和缓存）"
    read -p "确定要继续吗？输入 YES 确认: " -r
    echo
    if [[ $REPLY == "YES" ]]; then
        print_info "停止容器..."
        docker-compose -f docker-compose.dev.yaml down
        print_info "删除数据..."
        rm -rf data/
        print_success "数据已清理"
        read -p "是否重新启动？(y/n) " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            create_dirs
            start_background
        fi
    else
        print_info "操作已取消"
    fi
}

# 主程序
main() {
    # 检查环境
    check_docker
    check_port
    create_dirs
    
    # 如果有命令行参数
    if [ $# -gt 0 ]; then
        case $1 in
            start)
                start_background
                ;;
            stop)
                stop_container
                ;;
            restart)
                restart_container
                ;;
            logs)
                show_logs
                ;;
            build)
                rebuild
                ;;
            *)
                print_error "未知命令: $1"
                echo "可用命令: start, stop, restart, logs, build"
                exit 1
                ;;
        esac
        exit 0
    fi
    
    # 交互模式
    while true; do
        show_menu
        read -p "请输入选项 [0-11]: " choice
        echo ""
        
        case $choice in
            1)
                start_foreground
                ;;
            2)
                start_background
                ;;
            3)
                stop_container
                ;;
            4)
                restart_container
                ;;
            5)
                show_logs
                ;;
            6)
                show_status
                ;;
            7)
                enter_container
                ;;
            8)
                network_check
                ;;
            9)
                rebuild
                ;;
            10)
                clean_all
                ;;
            11)
                clean_data
                ;;
            0)
                print_info "退出"
                exit 0
                ;;
            *)
                print_error "无效选项，请重新输入"
                ;;
        esac
        
        echo ""
        read -p "按回车键继续..." 
    done
}

# 运行主程序
main "$@"
