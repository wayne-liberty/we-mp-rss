from fastapi import APIRouter, Request, HTTPException
import httpx
from fastapi.responses import Response
import os
import hashlib
import time
import json
from core.config import cfg
CACHE_DIR = cfg.get("cache.dir","data/cache")
CACHE_TTL = 3600  # 缓存过期时间1小时

if not os.path.exists(CACHE_DIR):
    os.makedirs(CACHE_DIR)

router = APIRouter(prefix="/res", tags=["资源反向代理"])
@router.api_route("/logo/{path:path}", methods=["GET", "POST", "PUT", "DELETE", "PATCH"], operation_id="reverse_proxy_logo")
async def reverse_proxy(request: Request, path: str):
    hosts=["mmbiz.qpic.cn","mmbiz.qlogo.cn","mmecoa.qpic.cn"]
    path=path.replace("https://", "http://")
    from urllib.parse import urlparse
    parsed_url = urlparse(path)
    host = parsed_url.netloc
    if  host not  in hosts:
        return Response(
        content="只允许访问微信公众号图标，请使用正确的域名。",
        status_code=301,
        headers={"Location":path},
    )
    
    # 生成缓存文件名
    cache_key = f"{request.method}_{path}".encode('utf-8')
    cache_filename = os.path.join(CACHE_DIR, hashlib.sha256(cache_key).hexdigest())
    
    # 检查缓存是否存在且有效
    if os.path.exists(cache_filename):
        file_mtime = os.path.getmtime(cache_filename)
        if time.time() - file_mtime < CACHE_TTL:
            with open(cache_filename, 'rb') as f:
                content = f.read()
            
            # 读取缓存的状态码和响应头
            headers_filename = cache_filename + ".headers"
            if os.path.exists(headers_filename):
                with open(headers_filename, 'r', encoding='utf-8') as f:
                    headers = json.load(f)
            else:
                headers = {}
            
            media_type = headers.get("Content-Type")
            status_code = 200  # 默认状态码
            
            return Response(
                content=content,
                status_code=status_code,
                headers=headers,
                media_type=media_type
            )
    
    target_url = path
    
    # 配置超时和重试，适应 Docker 网络环境
    timeout = httpx.Timeout(
        connect=30.0,  # 连接超时 30秒（Docker 环境可能较慢）
        read=60.0,     # 读取超时 60秒
        write=30.0,    # 写入超时 30秒
        pool=10.0      # 连接池超时 10秒
    )
    
    client = httpx.AsyncClient(
        timeout=timeout,
        follow_redirects=True,  # 自动跟随重定向
        limits=httpx.Limits(max_connections=100, max_keepalive_connections=20)
    )
    
    try:
        request_data = await request.body()
        headers = dict(request.headers)
        headers.pop("host", host)
        headers.pop("referer", None)
        print(headers)
        resp = await client.request(
            method=request.method,
            url=target_url,
            # headers=headers,
            content=request_data
        )
    except httpx.ConnectTimeout:
        # 连接超时时返回占位图片或错误信息
        return Response(
            content=b"",
            status_code=504,
            headers={"X-Error": "Connect Timeout"},
            media_type="image/png"
        )
    except httpx.ReadTimeout:
        # 读取超时
        return Response(
            content=b"",
            status_code=504,
            headers={"X-Error": "Read Timeout"},
            media_type="image/png"
        )
    except Exception as e:
        print(f"请求失败: {str(e)}")
        return Response(
            content=b"",
            status_code=500,
            headers={"X-Error": str(e)},
            media_type="image/png"
        )
    finally:
        await client.aclose()  # 确保关闭客户端
    
    content = resp.content
    status_code = resp.status_code
    headers = dict(resp.headers)
    media_type = resp.headers.get("Content-Type")
    try:
        # 缓存响应
        with open(cache_filename, 'wb') as f:
            f.write(content)
        
        # 缓存响应头
        headers_filename = cache_filename + ".headers"
        with open(headers_filename, 'w', encoding='utf-8') as f:
            json.dump(headers, f)
    except Exception as e:
        print(f"缓存响应失败: {str(e)}")    
    return Response(
        content=content,
        status_code=status_code,
        headers=headers,
        media_type=media_type
    )