# 本地 Docker 开发指南

## 快速开始

### 1. 构建并启动本地 Docker 容器

```bash
# 在项目根目录执行
cd /Users/wayneliberty/Documents/we-mp-rss

# 构建并启动容器
docker-compose -f docker-compose.dev.yaml up --build
```

### 2. 后台运行

```bash
# 后台启动
docker-compose -f docker-compose.dev.yaml up -d --build

# 查看日志
docker-compose -f docker-compose.dev.yaml logs -f
```

### 3. 访问应用

打开浏览器访问：http://localhost:8001

- 默认用户名：`admin`
- 默认密码：`admin@123`

## 常用命令

### 容器管理

```bash
# 启动容器
docker-compose -f docker-compose.dev.yaml up -d

# 停止容器
docker-compose -f docker-compose.dev.yaml down

# 重启容器
docker-compose -f docker-compose.dev.yaml restart

# 查看容器状态
docker-compose -f docker-compose.dev.yaml ps

# 查看实时日志
docker-compose -f docker-compose.dev.yaml logs -f we-mp-rss-dev
```

### 进入容器调试

```bash
# 进入容器 shell
docker-compose -f docker-compose.dev.yaml exec we-mp-rss-dev /bin/bash

# 或者使用 docker 命令
docker exec -it we-mp-rss-dev /bin/bash
```

### 网络诊断

```bash
# 运行网络诊断脚本
docker exec we-mp-rss-dev /app/docker-network-check.sh

# 测试 DNS 解析
docker exec we-mp-rss-dev nslookup mmbiz.qpic.cn

# 测试网络连接
docker exec we-mp-rss-dev ping -c 3 www.baidu.com
```

### 重新构建镜像

```bash
# 重新构建（不使用缓存）
docker-compose -f docker-compose.dev.yaml build --no-cache

# 重新构建并启动
docker-compose -f docker-compose.dev.yaml up --build --force-recreate
```

## 本地开发模式特性

### ✅ 代码实时同步
本配置将当前目录挂载到容器的 `/app`，代码修改后：
- Python 代码：需要重启容器生效
- 配置文件：可能需要重启

```bash
# 修改代码后重启
docker-compose -f docker-compose.dev.yaml restart
```

### ✅ 数据持久化
数据保存在本地 `./data` 目录：
```
data/
├── db.db           # SQLite 数据库
├── key.lic         # 授权文件
├── wx.lic          # 微信授权
└── cache/          # 缓存文件
```

### ✅ 调试模式
环境变量 `DEBUG=True` 已启用，提供更详细的错误信息

## 问题排查

### 问题 1：端口被占用

```bash
# 检查端口占用
lsof -i :8001

# 修改端口（编辑 docker-compose.dev.yaml）
ports:
  - "8002:8001"  # 改为 8002
```

### 问题 2：数据库初始化失败

```bash
# 删除旧数据并重新初始化
rm -rf data/db.db
docker-compose -f docker-compose.dev.yaml down
docker-compose -f docker-compose.dev.yaml up -d
```

### 问题 3：Playwright 浏览器问题

```bash
# 进入容器手动安装
docker exec -it we-mp-rss-dev bash
playwright install firefox --with-deps
```

### 问题 4：网络连接超时

```bash
# 检查 DNS 配置
docker exec we-mp-rss-dev cat /etc/resolv.conf

# 运行完整诊断
docker exec we-mp-rss-dev /app/docker-network-check.sh
```

### 问题 5：容器启动失败

```bash
# 查看详细日志
docker-compose -f docker-compose.dev.yaml logs --tail=100

# 检查容器状态
docker inspect we-mp-rss-dev
```

## 清理和重置

### 完全清理

```bash
# 停止并删除容器
docker-compose -f docker-compose.dev.yaml down -v

# 删除镜像
docker rmi we-mp-rss-we-mp-rss-dev

# 清理数据（谨慎操作！）
rm -rf data/
```

### 保留数据的清理

```bash
# 只删除容器，保留数据
docker-compose -f docker-compose.dev.yaml down

# 重新构建并启动
docker-compose -f docker-compose.dev.yaml up --build
```

## 性能优化

### 加快构建速度

```bash
# 使用国内镜像源
# 已在 Dockerfile 中配置：
# ENV PIP_INDEX_URL=https://pypi.tuna.tsinghua.edu.cn/simple
```

### 减少内存占用

编辑 `docker-compose.dev.yaml`：
```yaml
deploy:
  resources:
    limits:
      memory: 1G  # 降低内存限制
```

## 切换到生产模式

使用 MySQL 数据库的生产配置：

```bash
# 使用生产配置启动
docker-compose -f compose/docker-compose.yaml up -d
```

## 本地开发 vs 生产环境对比

| 特性 | 本地开发 | 生产环境 |
|------|---------|---------|
| 配置文件 | `docker-compose.dev.yaml` | `compose/docker-compose.yaml` |
| 数据库 | SQLite | MySQL |
| 代码同步 | 实时挂载 | 构建时复制 |
| 调试模式 | 开启 | 关闭 |
| 端口 | 8001 | 8001 |
| 资源限制 | 较宽松 | 严格限制 |

## 常见开发场景

### 场景 1：测试新功能

```bash
# 1. 修改代码
vim apis/your_new_feature.py

# 2. 重启容器
docker-compose -f docker-compose.dev.yaml restart

# 3. 查看日志
docker-compose -f docker-compose.dev.yaml logs -f
```

### 场景 2：调试错误

```bash
# 1. 进入容器
docker exec -it we-mp-rss-dev bash

# 2. 运行 Python 脚本
python debug_script.py

# 3. 查看详细日志
tail -f /app/data/*.log
```

### 场景 3：更新依赖

```bash
# 1. 修改 requirements.txt
vim requirements.txt

# 2. 重新构建镜像
docker-compose -f docker-compose.dev.yaml build --no-cache

# 3. 重启容器
docker-compose -f docker-compose.dev.yaml up -d
```

## 环境变量配置

可以创建 `.env` 文件来覆盖默认配置：

```bash
# 创建 .env 文件
cat > .env << EOF
DB=sqlite:///data/db.db
USERNAME=myuser
PASSWORD=mypassword
DEBUG=True
PORT=8001
EOF

# 使用 .env 文件启动
docker-compose -f docker-compose.dev.yaml up -d
```

## 技术支持

- 项目文档：[DOCKER_DEPLOY.md](./DOCKER_DEPLOY.md)
- GitHub Issues: https://github.com/rachelos/we-mp-rss/issues
- 在线文档: https://deepwiki.com/rachelos/we-mp-rss/
