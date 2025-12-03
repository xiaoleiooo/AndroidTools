# Android 应用数据和缓存获取方法

## 方法概览

### 1. 使用 ADB (Android Debug Bridge) - 推荐方法

#### 前置条件
- 手机开启 USB 调试
- 安装 ADB 工具
- 通过 USB 连接手机或使用无线 ADB

#### 获取应用数据目录
```bash
# 查看应用包名
adb shell pm list packages | grep <应用关键词>

# 查看应用数据目录路径
adb shell pm path <包名>

# 进入应用数据目录
adb shell run-as <包名>
cd /data/data/<包名>/

# 查看目录结构
ls -la
```

#### 导出应用数据
```bash
# 方法1: 使用 adb pull (需要 root 或使用 run-as)
adb shell run-as <包名> cp -r /data/data/<包名> /sdcard/temp_backup
adb pull /sdcard/temp_backup ./app_data_backup

# 方法2: 直接 pull (需要 root 权限)
adb pull /data/data/<包名> ./app_data_backup

# 方法3: 使用 tar 压缩后导出
adb shell "run-as <包名> tar -czf /sdcard/app_backup.tar.gz /data/data/<包名>"
adb pull /sdcard/app_backup.tar.gz ./
```

#### 获取应用缓存
```bash
# 查看缓存目录
adb shell run-as <包名> ls -la /data/data/<包名>/cache

# 导出缓存
adb shell run-as <包名> cp -r /data/data/<包名>/cache /sdcard/temp_cache
adb pull /sdcard/temp_cache ./app_cache_backup
```

#### 获取外部存储数据
```bash
# Android 10+ 使用 scoped storage
adb shell ls -la /sdcard/Android/data/<包名>/

# 导出外部存储数据
adb pull /sdcard/Android/data/<包名> ./external_data_backup
```

### 2. 使用 Android Backup (ADB Backup)

```bash
# 备份应用数据（包括数据库、SharedPreferences等）
adb backup -f backup.ab -apk <包名>

# 恢复备份
adb restore backup.ab

# 查看备份内容（需要额外工具如 Android Backup Extractor）
```

### 3. 使用 Root 权限直接访问

如果手机已 root：

```bash
# 直接访问数据目录
adb shell
su
cd /data/data/<包名>/
ls -la

# 直接复制
cp -r /data/data/<包名> /sdcard/backup/
```

### 4. 使用 Android Studio Device File Explorer

1. 连接设备
2. 打开 View → Tool Windows → Device File Explorer
3. 导航到 `/data/data/<包名>/`
4. 右键下载文件或文件夹

### 5. 使用第三方工具

#### a. AppMonsta / App Inspector
- 图形化界面
- 需要 root 或 USB 调试

#### b. Helium (Carbon) Backup
- 无需 root
- 通过 ADB 备份

#### c. Titanium Backup (需要 root)
- 完整备份功能

### 6. 编程方式获取（开发调试）

#### 在应用代码中导出数据
```kotlin
// 导出 SharedPreferences
val prefs = getSharedPreferences("your_prefs", Context.MODE_PRIVATE)
val prefsFile = File(filesDir.parent, "shared_prefs/your_prefs.xml")
// 复制到外部存储

// 导出数据库
val dbFile = getDatabasePath("your_database.db")
// 复制到外部存储
```

#### 使用 ADB 命令在应用内执行
```bash
# 在应用内执行命令
adb shell run-as <包名> sh -c "cat /data/data/<包名>/databases/your_db.db" > backup.db
```

## 常见数据位置

### 应用数据目录结构
```
/data/data/<包名>/
├── databases/          # SQLite 数据库
├── shared_prefs/       # SharedPreferences XML 文件
├── cache/              # 缓存文件
├── files/              # 应用文件
├── lib/                # 本地库
└── code_cache/         # 代码缓存
```

### 外部存储位置
```
/sdcard/Android/data/<包名>/    # Android 10+ 应用专用外部存储
/sdcard/Android/obb/<包名>/     # OBB 文件
```

## 实用脚本示例

### 完整备份脚本
```bash
#!/bin/bash
PACKAGE_NAME="com.example.app"
BACKUP_DIR="./backup_$(date +%Y%m%d_%H%M%S)"

mkdir -p "$BACKUP_DIR"

# 备份应用数据
adb shell run-as "$PACKAGE_NAME" tar -czf /sdcard/data_backup.tar.gz /data/data/"$PACKAGE_NAME"
adb pull /sdcard/data_backup.tar.gz "$BACKUP_DIR/"
adb shell rm /sdcard/data_backup.tar.gz

# 备份外部存储
adb pull /sdcard/Android/data/"$PACKAGE_NAME" "$BACKUP_DIR/external_data/"

echo "备份完成: $BACKUP_DIR"
```

### 查看数据库内容
```bash
# 导出数据库
adb shell run-as <包名> cp /data/data/<包名>/databases/your_db.db /sdcard/
adb pull /sdcard/your_db.db ./

# 使用 sqlite3 查看
adb shell run-as <包名> sqlite3 /data/data/<包名>/databases/your_db.db ".tables"
```

## 注意事项

1. **权限要求**
   - 非 root: 只能访问自己开发的应用（通过 run-as）
   - Root: 可以访问所有应用数据
   - USB 调试必须开启

2. **Android 版本差异**
   - Android 10+: 使用 Scoped Storage，外部存储路径变化
   - 某些系统应用可能需要特殊权限

3. **数据格式**
   - 数据库: SQLite 格式 (.db)
   - SharedPreferences: XML 格式
   - 缓存: 可能是任意格式

4. **隐私和安全**
   - 仅用于开发调试或合法备份
   - 不要用于非法目的

## 故障排查

### 问题: run-as 失败
```bash
# 检查应用是否可调试
adb shell dumpsys package <包名> | grep debuggable

# 检查应用 UID
adb shell dumpsys package <包名> | grep userId
```

### 问题: 权限不足 / 无法访问应用数据目录

**原因**: 应用不是调试版本，无法使用 `run-as` 命令访问 `/data/data/` 目录

**解决方案**:

1. **使用 adb backup (推荐，无需 root)**
   ```bash
   # 手动备份
   adb backup -f backup.ab -apk <包名>
   # 在设备上点击"备份我的数据"按钮
   # 如果有密码，输入设备密码
   
   # 解压备份文件（需要 Android Backup Extractor）
   # 下载: https://github.com/nelenkov/android-backup-extractor
   java -jar abe.jar unpack backup.ab backup.tar
   tar -xf backup.tar
   ```

2. **使用 root 权限 (如果设备已 root)**
   ```bash
   adb root
   adb pull /data/data/<包名> ./app_data_backup
   ```

3. **使用备份脚本的自动备选方案**
   - 脚本会自动检测 `run-as` 是否可用
   - 如果失败，会自动尝试使用 `adb backup`
   - 只需在设备上确认备份操作即可

**注意事项**:
- `adb backup` 需要在设备上手动确认
- 某些应用可能禁用了备份功能
- 备份文件格式为 `.ab`，需要特殊工具解压

### 问题: 找不到文件
```bash
# 列出所有数据目录
adb shell run-as <包名> find /data/data/<包名> -type f
```

