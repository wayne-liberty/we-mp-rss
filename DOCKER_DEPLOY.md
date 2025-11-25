# Docker 部署指南

## 快速开始

### 使用 Docker Compose（推荐）

```bash
# 1. 克隆项目
git clone https://github.com/wayne-liberty/we-mp-rss.git
cd we-mp-rss

# 2. 启动服务
docker-compose -f compose/docker-compose.yaml up -d

# 3. 访问服务
# http://localhost:8001
# 默认账号：admin / admin@123
```

### 单独使用 Docker

```bash
docker run -d \
  --name we-mp-rss \
  -p 8001:8001 \
  -v $(pwd)/data:/app/data \
  -e TZ=Asia/Shanghai \
  --dns 8.8.8.8 \
  --dns 1.1.1.1 \
  ghcr.io/rachelos/we-mp-rss:latest
```

## 优化配置

### 网络问题排查

如果遇到网络超时或连接问题：

1. **运行网络诊断**
```bash
docker exec we-mp-rss /app/docker-network-check.sh
```

2. **配置代理（如需要）**
```yaml
environment:
  - HTTP_PROXY=http://proxy.example.com:8080
  - HTTPS_PROXY=http://proxy.example.com:8080
  - NO_PROXY=localhost,127.0.0.1,db-mp
```

3. **使用自定义 DNS**
```yaml
dns:
  - 8.8.8.8      # Google DNS
  - 1.1.1.1      # Cloudflare DNS
  - 223.5.5.5    # 阿里云 DNS
```

### 性能优化

#### 资源限制
```yaml
deploy:
  resources:
    limits:
      cpus: '2'
      memory: 2G
    reservations:
      cpus: '0.5'
      memory: 512M
```

#### 网络模式
```yaml
# 方案1：桥接模式（推荐，隔离性好）
networks:
  - we-mp-rss-net

# 方案2：主机模式（性能最佳，但安全性较低）
network_mode: "host"
```

## 常见问题

### 1. httpx.ConnectTimeout 错误

**问题**：访问微信图片服务器超时

**解决方案**：
- 已在代码中增加超时时间至 30-60 秒
- 配置 DNS 为公共 DNS
- 检查网络连接和防火墙设置

### 2. Playwright 浏览器问题

**问题**：浏览器启动失败或线程错误

**解决方案**：
- 已优化线程管理，每个任务使用独立的 Playwright 实例
- 确保 Docker 容器有足够的资源（至少 512MB 内存）

### 3. 数据持久化

确保挂载数据目录：
```bash
-v $(pwd)/data:/app/data
```

数据目录结构：
```
data/
├── db.db           # SQLite 数据库
├── key.lic         # 授权文件
├── cache/          # 缓存目录
├── files/          # 文件目录
├── pdf/            # PDF 导出
└── markdown/       # Markdown 导出
```

## 监控和维护

### 查看日志
```bash
# 实时查看日志
docker logs -f we-mp-rss

# 查看最近 100 行
docker logs --tail 100 we-mp-rss
```

### 健康检查
```bash
# 检查容器状态
docker ps | grep we-mp-rss

# 检查健康状态
docker inspect --format='{{.State.Health.Status}}' we-mp-rss
```

### 重启服务
```bash
docker restart we-mp-rss
```

## 环境变量

| 变量名 | 默认值 | 说明 |
|--------|--------|------|
| `DB` | `sqlite:///data/db.db` | 数据库连接字符串 |
| `PORT` | `8001` | API 服务端口 |
| `USERNAME` | `admin` | 默认用户名 |
| `PASSWORD` | `admin@123` | 默认密码 |
| `TZ` | `UTC` | 时区设置 |
| `DEBUG` | `False` | 调试模式 |
| `ENABLE_JOB` | `True` | 启用定时任务 |
| `HTTP_PROXY` | - | HTTP 代理地址 |
| `HTTPS_PROXY` | - | HTTPS 代理地址 |

## 数据库配置

### 使用 MySQL
```yaml
environment:
  - DB=mysql+pymysql://user:password@mysql-host/database?charset=utf8mb4
```

### 使用 PostgreSQL
```yaml
environment:
  - DB=postgresql://user:password@postgres-host/database
```

## 升级指南

```bash
# 1. 停止并删除旧容器
docker stop we-mp-rss
docker rm we-mp-rss

# 2. 拉取最新镜像
docker pull ghcr.io/rachelos/we-mp-rss:latest

# 3. 重新启动（使用相同的配置）
docker-compose -f compose/docker-compose.yaml up -d
```

## 构建自定义镜像

```bash
# 构建镜像
docker build -t my-we-mp-rss:latest .

# 运行自定义镜像
docker run -d --name we-mp-rss -p 8001:8001 my-we-mp-rss:latest
```

## 安全建议

1. **修改默认密码**
2. **使用强密码**
3. **限制网络访问**（使用防火墙或反向代理）
4. **定期备份数据**
5. **及时更新镜像**

## 技术支持

- GitHub Issues: https://github.com/rachelos/we-mp-rss/issues
- 文档: https://deepwiki.com/rachelos/we-mp-rss/
