# CI 云构建坑册（nura AGENTS 工程规则 10 全文迁入，2026-12-14）

> 适用 = GitHub Actions 云构建 / Release 轮。全部属「本地永远复现不了、只有全新 clone +
> 冷仓才撞」的坑，首发于 r156 轮四跑（2026-11-29），r184 轮（12-09，CI run
> `48343888300` 六跑通关）补齐至五条。**r184 已发布上线（12-10）；后续发布轮开跑前
> 先过一遍本清单。** 判 CI 类问题一律 pristine worktree + 索引 blob 模拟，勿信本地文件字节。

## r207 ZIP 时间戳

固定输入包解出的 Mu 可能带 Unix 纪元时间。ZIP 年份从 1980 年开始。写归档时关闭 strict_timestamps，只在 ZIP 内限制时间范围，保持原件及内容摘要不变。测试用 1970 年样本逐字节验解压结果。

## r207 固件依赖

pmbootstrap 3.13.1 的 pmaports.get_with_path 用 pkgver 检查源码约束，单独的 1 无法满足 `firmware-meizu-meizu20>=1-r6`。先为 aarch64 构建固件，确认 APK 非空且本地 APKINDEX 有完整版本，再构建设备包。旧索引和空包必须阻断，回归测试见 `tests/packaging/test-firmware-order.sh`。

## r200 冷仓检查

校验和须与 source 顺序一致，callaudiod 的两个补丁曾因顺序颠倒导致源码包校验失败。按完整包名和版本预编，实际版本由 rootfs 内 apk 数据库确认。NearDevil 由 Plasma 和设备包共同选入，Iris 由 gst-plugins-good 与设备包共同选入。每份 rootfs 单独生成 ESP，校验 UUID、DTB、EFI 和 initramfs。

## ① 新增 arch="all" 依赖 = 必炸

pmbootstrap 依赖排队不传 arch ⇒ arch=all 被 autodetect 成宿主原生 → native 求
`gcc-<native arch>`（x86_64 仓无此包）→ `unable to select packages` rc=2。
**新增 arch=all 本地依赖必须在 `script/build-device.sh` 显式 `--arch aarch64` 预编**
（r184 时的四处：hexagonrpcd / iio-sensor-proxy / libcamera / modemmanager；libcamera 是
device r89 加依赖时漏的，modemmanager r2 是 12-07 AFW 轮加依赖时漏的，12-09 run
`48305564348` 三连实锤 = 同族第 4 例）。

## ② aport 符号链接 + `**/src/` gitignore = 漏入库

source= 用 basename 链接指向 src/*.c 时，新 src 文件忘记 `git add -f` → 本地能编、
clone 里悬空 → `cp -rL: cannot stat` 整轮报废（r11 加 dice/sensor 时两件漏了）。
守卫 = `build-device.sh [0/4]` 悬空链接检查（1 秒判死）。

## ③ clone 步必须带重试

GitHub 侧偶发挂死（同一 commit 上轮 4 min 通、本轮 480 s 卡满 exit 124）。
现 = 3×300s + 20s 间隔 + 失败清目标目录。

## ④ pmbootstrap 上游「改名」双漂移

CI 拉最新 master 撞两件（12-09 run `48302667634` + `48304114659` 两连实锤）：
- (a) 3.13.0 要 work_version 9（旧 seed=8）→ 交互问句 EOFError。修 = seed 数字跟随
  CI 警告目标值。**12-14 注：本地 work dir 已迁 version 9，pmbootstrap 3.13.0 已是现行**。
- (b) 3.13.0 按新官方域 `gitlab.nura.eco/nura/pmaports.git` 解析 pmaports remote 名，
  旧域 postmarketos.org 匹配不上 → RuntimeError。修 = workflow pmos remote 与
  pmbootstrap clone URL 全换新域（两 URL 实测在线）+ 本地 pmaports 补 `nura` remote
  （新域）供未来本机升级免疫。
凡官方改名升级，先想到 work_version + remote URL 清单双漂移。
**12-14 注**：nura 官方包树已抓取至 `4f98e6c`；与 meizu20 分支全树合并 = 210 个冲突
路径，现行构建继续用 meizu20 分支。

## ⑤ 补丁文件 CRLF 被文本规范化吃掉

（12-09 run `48320962896` 实锤）`.gitattributes` 的 `text=auto` 把 Mu_Basecore 构建期
补丁 blob 规范成 LF，EDK2 CRLF 源上下文失配 → 冷 checkout `git apply` 双败；本地
worktree 陈旧 CRLF 字节掩护正打路径（假绿）。修 = `*.patch -text` + 补丁原始字节重入库
（须 `git add --renormalize`）+ 补丁循环 `--ignore-whitespace` 兜底 + 败时显形 git 态。

## 发布轮附加口径（源自 PIPELINE / MANIFEST，此处归拢）

- 大件上传验收 = 本地 `gzip -t` + 资产字节数逐件对拍；发布真值 = SHA256SUMS。
- 大件哈希只对前缀不算对拍完成：须拉真件对拍（r184 轮教训：fw tarball 当时只对了
  哈希前缀未拉真件，事后才实锤 97d7b489/507b6119 = 同件双算法哈希）。
- 新发布/打包脚本一律先 `--dry-run`（见 AGENTS 工程规则 14 与 meizu20-tools release.sh 惯例）。

## 内核归档的压缩差异

相同内核提交可产生不同的 gzip 字节。r203 本地两份归档解压后的 tar SHA-256 一致，压缩文件的 SHA-512 不同。云端先用 `script/prepare-ci-kernel.sh` 校验两仓提交，解包后以独立 Git 索引核对完整树对象，覆盖文件名、内容、可执行位和符号链接。只有树完全一致才在临时检出中更新归档这一行 SHA-512，再以 `build-kernel.sh --no-tarball` 逐项验归档、补丁和配置。不得对整份内核配方重新生成校验和。
