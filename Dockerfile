
FROM ghcr.io/rachelos/base-mini:latest as werss-base

# 设置环境变量
ENV PIP_INDEX_URL=https://pypi.tuna.tsinghua.edu.cn/simple
# ENV PIP_INDEX_URL=https://mirrors.huaweicloud.com/repository/pypi/simple

# 优化网络和 DNS 配置
ENV PYTHONUNBUFFERED=1
ENV PLAYWRIGHT_BROWSERS_PATH=/ms-playwright

# 复制 Python 依赖文件
COPY requirements.txt .

# 升级 pip 并安装依赖（合并 RUN 命令减少层数）
RUN pip3 install --upgrade pip && \
    pip3 install --no-cache-dir -r requirements.txt && \
    playwright install firefox --with-deps

FROM werss-base

# 设置工作目录
WORKDIR /app

# 复制应用代码
COPY ./config.example.yaml ./config.yaml
COPY . .

# 设置执行权限
RUN chmod +x ./start.sh

# 创建必要的目录
RUN mkdir -p /app/data/cache /app/data/files /app/data/pdf /app/data/markdown && \
    chmod -R 755 /app/data

# 健康检查
HEALTHCHECK --interval=30s --timeout=10s --start-period=40s --retries=3 \
    CMD python3 -c "import requests; requests.get('http://localhost:8001/api/v1/wx/sys/info', timeout=5)" || exit 1

# 暴露端口
EXPOSE 8001

# 使用 exec 形式的 CMD 以便正确处理信号
CMD ["/bin/bash", "./start.sh"]