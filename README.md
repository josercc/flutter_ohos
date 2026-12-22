# FlutterPatch OHOS SDK meta（公开薄仓）

本仓库**只含版本钉与安装脚本**，不含 Flutter / Engine 源码差分。

热更引擎实现在私有仓，**请勿**向用户分发或要求 clone：

- 私有源码：`github.com/josercc/flutterpatch_flutter_ohos`（内部编译用）

用户拿到的是：**社区公开 SDK** + **本仓安装脚本拉下来的二进制 zip**。

## 你需要什么

| 项 | 说明 |
|----|------|
| 社区 Flutter-OH SDK | [CPF-Flutter/flutter_flutter](https://gitcode.com/CPF-Flutter/flutter_flutter) tag `3.41.9+ohos-1.0.4` |
| 本仓 | pin + `scripts/install_engine.sh` |
| 网络 | 能访问 `https://engine.flutterpatch.cn` |

## 安装热更引擎（覆盖 SDK cache）

```bash
# 1) 社区 SDK
git clone https://gitcode.com/CPF-Flutter/flutter_flutter.git -b 3.41.9+ohos-1.0.4
export FLUTTER_ROOT="$PWD/flutter_flutter"

# 2) 本薄仓
git clone https://github.com/josercc/flutter_ohos.git
cd flutter_ohos

# 3) 下载并解压到 SDK cache
bash scripts/install_engine.sh --flutter-root="$FLUTTER_ROOT"
# 可选：--version 3.41.9  （默认读 versions/ 下最新 pin）
```

脚本会：

1. 读 `versions/<ver>.json` 得到 `engine_rev` / `sha256`
2. `GET https://engine.flutterpatch.cn/ohos-engine/<rev>/ohos-arm64-release.zip`
3. 解压到 `$FLUTTER_ROOT/bin/cache/artifacts/engine/ohos-arm64-release/`
4. 写入 `$FLUTTER_ROOT/bin/internal/engine.ohos.version`（与 pin 一致）

## 环境变量（可选）

```bash
export FLUTTER_STORAGE_BASE_URL=https://engine.flutterpatch.cn
export FLUTTER_OHOS_STORAGE_BASE_URL=https://engine.flutterpatch.cn
```

`install_engine.sh` 默认已指向上述 CDN；若你们自建域名可传 `--proxy-base=https://…`。

## 验证

```bash
test -f "$FLUTTER_ROOT/bin/cache/artifacts/engine/ohos-arm64-release/libflutter.so"
cat "$FLUTTER_ROOT/bin/internal/engine.ohos.version"
# 应与 versions/*.json 的 engine_rev 一致
```

然后用该 `$FLUTTER_ROOT` 正常 `flutter build hap` / 业务打包。热更补丁（`hotfix.zip`）仍走对象存储或 FlutterPatch 控制面，与引擎下载无关。

## 版本文件

见 [`versions/3.41.9.json`](versions/3.41.9.json)。发布新引擎后由维护者更新该文件与 `bin/internal/engine.ohos.version`。

## 安全边界

- 本仓：**公开**，无引擎实现源码
- 引擎 zip：二进制，经 `engine.flutterpatch.cn` 分发
- 私有 fork：仅编译机 / 内部权限
