#!/bin/bash

# Android 应用数据备份脚本
# 使用方法: ./backup_android_app.sh <包名>

if [ -z "$1" ]; then
    echo "使用方法: $0 <应用包名>"
    echo "示例: $0 com.example.app"
    echo ""
    echo "查找应用包名:"
    echo "  adb shell pm list packages | grep <关键词>"
    exit 1
fi

PACKAGE_NAME="$1"
BACKUP_DIR="./backup_${PACKAGE_NAME}_$(date +%Y%m%d_%H%M%S)"
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

echo "========================================="
echo "Android 应用数据备份工具"
echo "========================================="
echo "包名: $PACKAGE_NAME"
echo "备份目录: $BACKUP_DIR"
echo "时间: $TIMESTAMP"
echo "========================================="
echo ""

# 检查 ADB 是否可用
if ! command -v adb &> /dev/null; then
    echo "错误: 未找到 adb 命令"
    echo "请安装 Android SDK Platform Tools"
    exit 1
fi

# 检查设备连接
if ! adb devices | grep -q "device$"; then
    echo "错误: 未检测到已连接的 Android 设备"
    echo "请确保:"
    echo "  1. USB 调试已开启"
    echo "  2. 已授权此电脑"
    echo "  3. 设备已通过 USB 连接"
    exit 1
fi

# 检查应用是否安装
if ! adb shell pm list packages | grep -q "^package:$PACKAGE_NAME$"; then
    echo "错误: 未找到应用 $PACKAGE_NAME"
    echo "请检查包名是否正确"
    exit 1
fi

# 创建备份目录
mkdir -p "$BACKUP_DIR"
mkdir -p "$BACKUP_DIR/data"
mkdir -p "$BACKUP_DIR/external"
mkdir -p "$BACKUP_DIR/cache"

echo "开始备份..."
echo ""

# 1. 备份应用数据
echo "[1/4] 备份应用数据目录..."
DATA_BACKUP_SUCCESS=false

# 方法1: 尝试使用 run-as (仅适用于调试版本)
if adb shell run-as "$PACKAGE_NAME" test -d /data/data/"$PACKAGE_NAME" 2>/dev/null; then
    # 尝试使用 tar 压缩备份
    if adb shell "run-as $PACKAGE_NAME tar -czf /sdcard/data_backup.tar.gz -C /data/data $PACKAGE_NAME" 2>/dev/null; then
        adb pull /sdcard/data_backup.tar.gz "$BACKUP_DIR/data/" 2>/dev/null
        adb shell rm /sdcard/data_backup.tar.gz 2>/dev/null
        if [ -f "$BACKUP_DIR/data/data_backup.tar.gz" ]; then
            echo "  ✓ 应用数据已备份 (使用 run-as)"
            DATA_BACKUP_SUCCESS=true
        fi
    fi
fi

# 方法2: 如果 run-as 失败，使用 adb backup (适用于非调试版本)
if [ "$DATA_BACKUP_SUCCESS" = false ]; then
    echo "  ⚠ run-as 方法失败（应用不是调试版本）"
    echo "  → 尝试使用 adb backup 方法..."
    echo ""
    echo "  📱 重要提示:"
    echo "     1. 请在设备上点击"备份我的数据"按钮"
    echo "     2. 如果设备有锁屏密码，需要输入密码"
    echo "     3. 某些应用可能禁用了备份功能"
    echo "     4. 按 Ctrl+C 可以取消备份"
    echo ""
    echo "  ⏳ 等待设备响应..."
    
    BACKUP_FILE="$BACKUP_DIR/data/backup.ab"
    mkdir -p "$BACKUP_DIR/data"
    
    # 执行 adb backup（会等待用户在设备上确认）
    adb backup -f "$BACKUP_FILE" -apk "$PACKAGE_NAME" 2>/dev/null
    
    if [ -f "$BACKUP_FILE" ] && [ -s "$BACKUP_FILE" ]; then
        echo "  ✓ 应用数据已备份 (使用 adb backup)"
        echo "  📦 备份文件: backup.ab"
        
        # 自动解压 backup.ab 文件
        # 查找 abe.jar 文件（优先使用脚本同目录，其次当前目录）
        SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
        ABE_JAR=""
        if [ -f "$SCRIPT_DIR/abe.jar" ]; then
            ABE_JAR="$SCRIPT_DIR/abe.jar"
        elif [ -f "./abe.jar" ]; then
            ABE_JAR="./abe.jar"
        elif [ -f "$(pwd)/abe.jar" ]; then
            ABE_JAR="$(pwd)/abe.jar"
        fi
        
        if [ -n "$ABE_JAR" ] && [ -f "$ABE_JAR" ]; then
            echo "  → 正在解压备份文件..."
            CURRENT_DIR=$(pwd)
            cd "$BACKUP_DIR/data"
            if java -jar "$ABE_JAR" unpack backup.ab backup.tar 2>/dev/null; then
                if [ -f backup.tar ]; then
                    echo "  → 正在提取文件..."
                    if tar -xf backup.tar 2>/dev/null; then
                        echo "  ✓ 备份文件已解压"
                        # 清理临时文件
                        rm -f backup.tar 2>/dev/null
                        # 保留原始 backup.ab 文件供参考
                    else
                        echo "  ⚠ 解压 tar 文件失败"
                    fi
                else
                    echo "  ⚠ 解压失败，未生成 backup.tar"
                fi
            else
                echo "  ⚠ 使用 abe.jar 解压失败，请手动解压"
                echo "  💡 手动解压命令: java -jar \"$ABE_JAR\" unpack backup.ab backup.tar && tar -xf backup.tar"
            fi
            cd "$CURRENT_DIR"
        else
            echo "  ⚠ 未找到 abe.jar，跳过自动解压"
            echo "  💡 提示: 将 abe.jar 放在脚本同目录下可自动解压"
        fi
        
        DATA_BACKUP_SUCCESS=true
    else
        echo "  ⚠ adb backup 失败或未完成"
        echo "  💡 解决方案:"
        echo "     1. 确保在设备上点击了"备份我的数据"按钮"
        echo "     2. 如果设备有密码，需要输入密码"
        echo "     3. 或者使用 root 权限: adb root"
        rm -f "$BACKUP_FILE"
    fi
fi

# 2. 备份外部存储数据
echo "[2/4] 备份外部存储数据..."
if adb shell test -d /sdcard/Android/data/"$PACKAGE_NAME" 2>/dev/null; then
    adb pull /sdcard/Android/data/"$PACKAGE_NAME" "$BACKUP_DIR/external/" 2>/dev/null
    if [ -d "$BACKUP_DIR/external/$PACKAGE_NAME" ]; then
        echo "  ✓ 外部存储数据已备份"
    else
        echo "  ⚠ 外部存储数据为空或无法访问"
    fi
else
    echo "  ℹ 未找到外部存储数据"
fi

# 3. 备份 OBB 文件
echo "[3/4] 备份 OBB 文件..."
if adb shell test -d /sdcard/Android/obb/"$PACKAGE_NAME" 2>/dev/null; then
    adb pull /sdcard/Android/obb/"$PACKAGE_NAME" "$BACKUP_DIR/obb/" 2>/dev/null
    if [ -d "$BACKUP_DIR/obb/$PACKAGE_NAME" ]; then
        echo "  ✓ OBB 文件已备份"
    else
        echo "  ℹ 未找到 OBB 文件"
    fi
else
    echo "  ℹ 未找到 OBB 文件"
fi

# 4. 获取应用信息
echo "[4/4] 获取应用信息..."
adb shell dumpsys package "$PACKAGE_NAME" > "$BACKUP_DIR/app_info.txt" 2>/dev/null
if [ -f "$BACKUP_DIR/app_info.txt" ]; then
    echo "  ✓ 应用信息已保存"
fi

# 创建备份说明文件
cat > "$BACKUP_DIR/README.txt" << EOF
Android 应用数据备份
====================

包名: $PACKAGE_NAME
备份时间: $TIMESTAMP

目录说明:
---------
data/              - 应用数据目录备份
                    - 如果使用 run-as: data_backup.tar.gz (tar.gz 格式，需手动解压)
                    - 如果使用 adb backup: backup.ab (原始备份文件) + 已解压的文件
external/          - 外部存储数据
obb/               - OBB 文件
app_info.txt       - 应用详细信息

使用方法:
---------
1. 解压 tar.gz 格式备份 (run-as 方法):
   cd data/
   tar -xzf data_backup.tar.gz

2. adb backup 格式备份 (已自动解压):
   - 如果脚本目录下有 abe.jar，备份文件会自动解压
   - 解压后的文件直接在 data/ 目录下
   - backup.ab 文件会保留作为原始备份

3. 查看数据库: 使用 SQLite 工具打开 databases/ 目录下的 .db 文件
4. 查看配置: 查看 shared_prefs/ 目录下的 XML 文件

注意事项:
---------
- run-as 方法仅适用于调试版本的应用
- adb backup 方法适用于所有应用，但需要在设备上手动确认
- 如果应用不是调试版本，脚本会自动使用 adb backup 方法
- 脚本会自动解压 backup.ab 文件（需要 abe.jar 在同目录下）
- 恢复数据需要相应的权限和工具
EOF

echo ""
echo "========================================="
echo "备份完成!"
echo "备份位置: $BACKUP_DIR"
echo "========================================="
echo ""
echo "提示:"
echo "  - 查看备份内容: ls -la $BACKUP_DIR"
if [ -f "$BACKUP_DIR/data/data_backup.tar.gz" ]; then
    echo "  - 解压数据备份: cd $BACKUP_DIR/data && tar -xzf data_backup.tar.gz"
elif [ -f "$BACKUP_DIR/data/backup.ab" ]; then
    # 检查是否已经解压
    if [ -d "$BACKUP_DIR/data/apps" ] || [ -d "$BACKUP_DIR/data/$PACKAGE_NAME" ] || [ -f "$BACKUP_DIR/data/apps/$PACKAGE_NAME/_manifest" ]; then
        echo "  - ✓ 备份文件已自动解压，可直接查看 data/ 目录"
    else
        echo "  - 备份文件未自动解压（可能缺少 abe.jar）"
        echo "  - 手动解压: cd $BACKUP_DIR/data && java -jar ../../abe.jar unpack backup.ab backup.tar && tar -xf backup.tar"
    fi
fi
echo ""

