#!/bin/bash
# Docker 环境网络诊断脚本

echo "========================================"
echo "We-MP-RSS Docker 网络诊断"
echo "========================================"
echo ""

# 检查 DNS 解析
echo "1. 检查 DNS 解析..."
for host in www.baidu.com mmbiz.qpic.cn mp.weixin.qq.com; do
    if nslookup $host >/dev/null 2>&1; then
        echo "  ✓ $host - DNS 解析正常"
    else
        echo "  ✗ $host - DNS 解析失败"
    fi
done
echo ""

# 检查网络连通性
echo "2. 检查网络连通性..."
for host in www.baidu.com mmbiz.qpic.cn; do
    if ping -c 1 -W 2 $host >/dev/null 2>&1; then
        echo "  ✓ $host - 网络连通"
    else
        echo "  ✗ $host - 网络不通"
    fi
done
echo ""

# 检查 HTTP/HTTPS 连接
echo "3. 检查 HTTP/HTTPS 连接..."
for url in http://www.baidu.com https://mp.weixin.qq.com; do
    if curl -s -o /dev/null -w "%{http_code}" --max-time 5 $url | grep -q "200\|301\|302"; then
        echo "  ✓ $url - HTTP 连接正常"
    else
        echo "  ✗ $url - HTTP 连接失败"
    fi
done
echo ""

# 检查代理设置
echo "4. 检查代理设置..."
if [ -n "$HTTP_PROXY" ] || [ -n "$HTTPS_PROXY" ]; then
    echo "  HTTP_PROXY: ${HTTP_PROXY:-未设置}"
    echo "  HTTPS_PROXY: ${HTTPS_PROXY:-未设置}"
    echo "  NO_PROXY: ${NO_PROXY:-未设置}"
else
    echo "  ✓ 未使用代理"
fi
echo ""

# 检查 Playwright 浏览器
echo "5. 检查 Playwright 浏览器..."
if [ -d "/ms-playwright/firefox-"* ]; then
    echo "  ✓ Firefox 浏览器已安装"
else
    echo "  ✗ Firefox 浏览器未找到"
fi
echo ""

echo "========================================"
echo "诊断完成"
echo "========================================"
