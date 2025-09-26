# 使用一個穩定且明確的基礎映像
FROM ubuntu:22.04

# 設定參數以避免在 apt 安裝過程中出現互動式提示
ARG DEBIAN_FRONTEND=noninteractive

# 合併指令以減少映像層數、新增配置修復並建立非 root 使用者
RUN apt-get update && \
    apt-get install -y --no-install-recommends apt-cacher-ng && \
    \
    # --- 修正與優化 ---
    # 1. 修正 503 Host not found 問題：讓服務監聽所有網路介面
    # 這會讓 apt-cacher-ng 的網頁介面能正確回應來自 localhost、127.0.0.1 或 Docker 網路的請求
    sed -i 's/^#BindAddress: .*/BindAddress: 0.0.0.0/' /etc/apt-cacher-ng/acng.conf && \
    \
    # 2. 最佳實踐：建立一個專用的非 root 使用者來運行服務
    groupadd --system --gid 1000 acng && \
    useradd --system --gid acng --uid 1000 --shell /usr/sbin/nologin --comment "apt-cacher-ng user" acng && \
    \
    # 3. 為快取和日誌建立目錄，並設定正確的權限
    mkdir -p /var/cache/apt-cacher-ng /var/log/apt-cacher-ng && \
    chown -R acng:acng /var/cache/apt-cacher-ng /var/log/apt-cacher-ng && \
    \
    # --- 清理 ---
    # 在同一層中清理 apt 快取以減小最終映像大小
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

# 最佳實踐：將快取目錄定義為一個 Volume
# 這樣可以輕鬆地將主機目錄掛載到此處，以持久化快取資料
VOLUME /var/cache/apt-cacher-ng

# 以非 root 使用者身份運行
USER acng

# 暴露服務連接埠
EXPOSE 3142

# 設定容器的啟動指令
CMD ["/usr/sbin/apt-cacher-ng", "foreground=1"]