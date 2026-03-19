#!/bin/bash

# ================= 配置区域 =================
NETWORK_NAME="hhbank-network"
HOST_DATA_PATH="/trs/volumn/cpr/file"
CONTAINER_DATA_PATH="/file"

# 后端配置
BACKEND_NAME="hhbank-cpr-ai"
BACKEND_IMAGE="cpr-ai:hhyh"
BACKEND_HOST_CONFIG_PATH="/trs/cpr-ai/server"

# 前端配置
FRONTEND_NAME="hhbank-cpr-ai-web"
FRONTEND_IMAGE="cpr-ai-web:hhyh"
FRONTEND_HOST_CONFIG_PATH="/trs/cpr-ai/web"

# ===========================================

echo "🚀 开始部署 CPR-AI 服务..."

# 1. 确保宿主机数据目录存在
echo "📂 检查宿主机数据目录: $HOST_DATA_PATH"
mkdir -p "$HOST_DATA_PATH"

# 2. 确保 Docker 网络存在
echo "🌐 检查网络: $NETWORK_NAME"
if ! docker network inspect "$NETWORK_NAME" >/dev/null 2>&1; then
    echo "   网络不存在，正在创建..."
    docker network create "$NETWORK_NAME"
else
    echo "   网络已存在。"
fi

# -------------------------------------------
# 3. 启动后端服务 (hhbank-cpr-ai)
# -------------------------------------------
echo "🔧 准备启动后端服务: $BACKEND_NAME"

# 清理旧容器
docker stop "$BACKEND_NAME" >/dev/null 2>&1 && echo "   已停止旧后端容器"
docker rm "$BACKEND_NAME" >/dev/null 2>&1 && echo "   已删除旧后端容器"

# 启动新容器
docker run -itd \
    --name "$BACKEND_NAME" \
    --network "$NETWORK_NAME" \
    -p 8081:8081 \
    -v "$BACKEND_HOST_CONFIG_PATH/application-dev.yml:/config/application-dev.yml" \
    -v "$BACKEND_HOST_CONFIG_PATH/application.yml:/config/application.yml" \
    -v "$HOST_DATA_PATH:$CONTAINER_DATA_PATH" \
    --restart unless-stopped \
    "$BACKEND_IMAGE"

if [ $? -eq 0 ]; then
    echo "✅ 后端服务启动成功!"
else
    echo "❌ 后端服务启动失败，请检查日志!"
    exit 1
fi

# -------------------------------------------
# 4. 启动前端服务 (hhbank-cpr-ai-web)
# -------------------------------------------
echo "🎨 准备启动前端服务: $FRONTEND_NAME"

# 清理旧容器
docker stop "$FRONTEND_NAME" >/dev/null 2>&1 && echo "   已停止旧前端容器"
docker rm "$FRONTEND_NAME" >/dev/null 2>&1 && echo "   已删除旧前端容器"

# 启动新容器
docker run -d \
    --name "$FRONTEND_NAME" \
    --network "$NETWORK_NAME" \
    -p 8089:80 \
    -v "$FRONTEND_HOST_CONFIG_PATH/default.conf:/etc/nginx/conf.d/default.conf" \
    -v "$HOST_DATA_PATH:$CONTAINER_DATA_PATH" \
    --restart unless-stopped \
    "$FRONTEND_IMAGE"

if [ $? -eq 0 ]; then
    echo "✅ 前端服务启动成功!"
else
    echo "❌ 前端服务启动失败，请检查日志!"
    exit 1
fi

echo "🎉 所有服务部署完成!"
echo "📊 状态检查:"
docker ps -f name="$BACKEND_NAME" -f name="$FRONTEND_NAME" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"