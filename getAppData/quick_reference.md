# Android 应用数据获取 - 快速参考

## 最常用方法

### 1. 查找应用包名
```bash
adb shell pm list packages | grep <关键词>
```

### 2. 查看应用数据目录
```bash
adb shell run-as <包名> ls -la /data/data/<包名>/
```

### 3. 导出数据库
```bash
# 方法1: 直接复制
adb shell run-as <包名> cp /data/data/<包名>/databases/your_db.db /sdcard/
adb pull /sdcard/your_db.db ./

# 方法2: 使用 cat
adb shell run-as <包名> cat /data/data/<包名>/databases/your_db.db > backup.db
```

### 4. 导出 SharedPreferences
```bash
adb shell run-as <包名> cat /data/data/<包名>/shared_prefs/*.xml > prefs.xml
```

### 5. 导出整个应用数据
```bash
# 使用备份脚本
./backup_android_app.sh <包名>

# 或手动操作
adb shell run-as <包名> tar -czf /sdcard/backup.tar.gz /data/data/<包名>
adb pull /sdcard/backup.tar.gz ./
```

## 常用目录路径

| 数据类型 | 路径 |
|---------|------|
| 应用数据 | `/data/data/<包名>/` |
| 数据库 | `/data/data/<包名>/databases/` |
| SharedPreferences | `/data/data/<包名>/shared_prefs/` |
| 缓存 | `/data/data/<包名>/cache/` |
| 外部存储 | `/sdcard/Android/data/<包名>/` |
| OBB文件 | `/sdcard/Android/obb/<包名>/` |

## 快速命令组合

### 完整备份
```bash
PACKAGE="com.example.app"
BACKUP_DIR="./backup_$(date +%Y%m%d)"

mkdir -p "$BACKUP_DIR"
adb shell run-as "$PACKAGE" tar -czf /sdcard/data.tar.gz /data/data/"$PACKAGE"
adb pull /sdcard/data.tar.gz "$BACKUP_DIR/"
adb pull /sdcard/Android/data/"$PACKAGE" "$BACKUP_DIR/external/"
```

### 查看数据库表
```bash
adb shell run-as <包名> sqlite3 /data/data/<包名>/databases/your_db.db ".tables"
```

### 导出所有文件列表
```bash
adb shell run-as <包名> find /data/data/<包名> -type f > file_list.txt
```

## 常见问题

**Q: run-as 失败怎么办？**
- 应用必须是可调试版本（debuggable=true）
- 或者需要 root 权限

**Q: 如何获取系统应用数据？**
- 需要 root 权限
- 使用 `su` 命令切换用户

**Q: Android 10+ 外部存储在哪里？**
- `/sdcard/Android/data/<包名>/` (应用专用)
- 使用 `adb pull` 直接导出

## 工具推荐

- **ADB**: Android SDK Platform Tools
- **Android Studio**: Device File Explorer (图形界面)
- **SQLite Browser**: 查看数据库内容
- **Android Backup Extractor**: 解析 .ab 备份文件
### 下载工具: https://github.com/nelenkov/android-backup-extractor
java -jar abe.jar unpack backup.ab backup.tar
tar -xf backup.tar
