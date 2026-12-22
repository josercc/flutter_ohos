# FlutterPatch 鸿蒙热更引擎

给鸿蒙 Flutter 工程安装 **支持热更新的引擎**（覆盖 SDK 缓存里的 `libflutter` 等产物）。

## 目前支持的 Flutter 版本

| Flutter-OH 版本 | 热更状态 | 说明 |
|-----------------|----------|------|
| **3.41.9+ohos-1.0.4** | **可用** | 主线：纯 Dart / Flutter widget 业务改动可热更 |
| 3.35.x | 迁移中 | 暂不可用 |
| 3.44 / 3.27 / 3.22 | 未适配 | 暂不可用 |

**3.41.9 能力摘要（用户侧）**

- 可热更：纯 Dart 业务逻辑、路由、文案、状态、成员方法体等
- 须发新安装包：ArkTS / C++ / 插件 native、资源 assets、权限、更换引擎版本

热更补丁（`hotfix.zip`）与引擎安装是两条线：先装本引擎打基础包，再按你们的热更流程下发补丁。

## 安装（约 3 步）

```bash
# 1. 社区 Flutter-OH SDK（与上表版本对齐）
git clone https://gitcode.com/CPF-Flutter/flutter_flutter.git -b 3.41.9+ohos-1.0.4
export FLUTTER_ROOT="$PWD/flutter_flutter"

# 2. 本仓库
git clone https://github.com/josercc/flutter_ohos.git
cd flutter_ohos

# 3. 下载热更引擎并写入 SDK cache
bash scripts/install_engine.sh --flutter-root="$FLUTTER_ROOT"
```

完成后可直接用 `$FLUTTER_ROOT` 打包（`flutter build hap` 等）。

## 验证是否装好

```bash
test -f "$FLUTTER_ROOT/bin/cache/artifacts/engine/ohos-arm64-release/libflutter.so" && echo OK
cat "$FLUTTER_ROOT/bin/internal/engine.ohos.version"
```

## 可选参数

```bash
# 指定 pin（默认 3.41.9）
bash scripts/install_engine.sh --flutter-root="$FLUTTER_ROOT" --version=3.41.9

# 覆盖已安装的引擎
bash scripts/install_engine.sh --flutter-root="$FLUTTER_ROOT" --force
```

默认从 `https://engine.flutterpatch.cn` 下载；一般无需改环境变量。

## 版本钉

具体引擎 revision 见 [`versions/3.41.9.json`](versions/3.41.9.json)。换引擎版本时更新该文件后，重新执行安装脚本即可。
