#!/bin/bash

# 下載Docker
# 下載（拉取）Nginx 映像
# docker pull nginx
# 確認是否下載成功
# docker images
# 執行一個 Nginx 容器
# docker run -d -p 8080:80 --name my-nginx nginx
# 測試網站
# http://localhost:8080
# 查看容器狀態
# docker ps
# 或查看日誌
# docker logs my-nginx
# 停止與刪除容器（如果需要）
# docker stop my-nginx
# docker rm my-nginx

# ===========================
# Flutter Web → Docker 一鍵部署腳本
# 自動偵測內網 IP 並顯示 LAN 可用網址
# ===========================
APP_NAME="funday_media_flutter_web"
PORT=8080

# 1️⃣ 偵測內網 IP
IP_ADDR=""
if [[ "$OSTYPE" == "linux-gnu"* ]]; then
    # Linux
    IP_ADDR=$(hostname -I | awk '{print $1}')
elif [[ "$OSTYPE" == "darwin"* ]]; then
    # macOS
    IP_ADDR=$(ipconfig getifaddr en0) # Wi-Fi 介面
elif [[ "$OSTYPE" == "msys"* || "$OSTYPE" == "cygwin"* || "$OSTYPE" == "win32" ]]; then
    # Windows
    IP_ADDR=$(ipconfig | grep -E "IPv4.*" | awk -F: '{gsub(/ /,"",$2); print $2}' | head -n 1)
fi

# 如果沒抓到就 fallback
if [[ -z "$IP_ADDR" ]]; then
    IP_ADDR="localhost"
fi

echo "🌐 本機內網 IP：$IP_ADDR"

# 2️⃣ 建置 Flutter Web
echo "🚀 建置 Flutter Web..."
flutter build web --release
if [ $? -ne 0 ]; then
  echo "❌ Flutter build 失敗！"
  exit 1
fi

# 3️⃣ 建立 Docker 映像
echo "🐳 建立 Docker 映像..."
docker build -t $APP_NAME .
if [ $? -ne 0 ]; then
  echo "❌ Docker build 失敗！"
  exit 1
fi

# 4️⃣ 偵測 port 是否被佔用
IN_USE_CONTAINER=$(docker ps --format '{{.Names}} {{.Ports}}' | grep ":${PORT}->" | awk '{print $1}')
if [ ! -z "$IN_USE_CONTAINER" ]; then
  echo "⚠️ Port ${PORT} 已被容器 '${IN_USE_CONTAINER}' 佔用，準備釋放..."
  docker stop "$IN_USE_CONTAINER" >/dev/null 2>&1
  docker rm "$IN_USE_CONTAINER" >/dev/null 2>&1
  echo "✅ 已停止並刪除容器：$IN_USE_CONTAINER"
fi

# 5️⃣ 刪除舊容器（如果存在）
docker stop $APP_NAME >/dev/null 2>&1
docker rm $APP_NAME >/dev/null 2>&1

# 6️⃣ 啟動新容器
echo "🚀 啟動新容器..."
docker run -d -p ${PORT}:80 --name $APP_NAME $APP_NAME
if [ $? -ne 0 ]; then
  echo "❌ 容器啟動失敗！請檢查 Docker 日誌。"
  exit 1
fi

# 7️⃣ 顯示 LAN 可用網址
echo "✅ 容器已啟動成功！"
echo "🌐 內網可訪問網址：http://${IP_ADDR}:${PORT}"
echo "📦 容器狀態："
docker ps | grep $APP_NAME
