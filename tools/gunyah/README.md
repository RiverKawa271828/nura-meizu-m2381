# 魅族 20 Gunyah 临时验证

**已归档。** 用户已放弃虚拟机路线，以下仅供追溯，不再执行实机试验。

仅适用于 m2381 实验 Mu 的主项和相配的 ARM64 Linux。两个模块独立使用，不装入日用镜像。任何其他 RM 客户端存在时均不要加载。没有跨驱动的队列互斥机制。

## 资源交接与只读查询

Mu 分支 `codex/m2381-gunyah` 的 `d59639a2` 在主项从有效 HOB 创建 56 字节的 EFI 运行时配置表。布局见 [rm_protocol.h](rm_protocol.h)，小端，版本 1。Linux 通过 chosen 的 EFI 系统表指针和运行时描述符找到专用 GUID，检查长度、版本、队列及 SPI 描述。只读取配置表引用的运行时数据，不搜索 HOB。能力值不输出。

[nura_rm.c](nura_rm.c) 仅在旧版 IDENTIFY 确认 v1 后发送一次本机 GET_STATUS。原厂 gh_ctrl、gh_msgq 和 gh_rm_drv 分别核对识别、队列和查询格式。后者的 gh_rm_vm_get_status 以 4 字节请求调用 0x56000017，成功载荷为 4 字节。匹配版本、类型、序号、消息号、长度和 RM 错误码。轮询上限为 500 ms 或 256 次接收，不注册 IRQ。消息不匹配会被消费，超时后可能有迟到回包，勿与正式驱动并用。此实现不适合管理并发请求或发起会改变固件状态的操作。

动态 VMID 试验仅保留在宿主回归测试中。实机版本 `88ff7be` 取得了动态 ID，但 0x56000002 返回 0xffffffff，回收未确认。[本机固件核对](../../docs/archive/gunyah-vm-r206.md)表明此版 RM 不处理 DEALLOC 或 RESET，两者均在读取载荷前返回 0xffffffff。可用位图初始仅有 3 位，未找到成功分配后的单项回收路径。勿重新加载该版本或猜号释放。当前模块只允许 GET_STATUS。

在本目录运行宿主测试。构建时将源码复制到独立目录，KDIR 指向与设备匹配的已准备内核树。

```sh
cc -Wall -Wextra -Werror test_protocol.c -o "$work/check-protocol"
"$work/check-protocol"
cc -Wall -Wextra -Werror test_cycle.c -o "$work/check-cycle"
"$work/check-cycle"
mkdir "$work/rm"
cp Makefile nura_rm.c nura_efi.h rm_protocol.h rm_exchange.h "$work/rm/"
make -C "$KDIR" ARCH=arm64 LLVM=1 M="$work/rm" modules
```

## 仅验证 VM 对象

[三星 SM-X910 补丁](https://github.com/agcarbajo/ubuntu-galaxy-tab-s9-ultra/blob/bb521073994e17c2dbf1110e7d71d8c6d0ae5795/kernel/patches/gunyah-host-vm-manager.patch)固定到 bb521073。prepare.sh 验摘要，在新目录提取所需文件并应用本地限制。使用绝对路径，工作目录放在 Git 仓外。

```sh
vm/prepare.sh "$patchfile" "$work/vm"
make -C "$KDIR" ARCH=arm64 LLVM=1 M="$work/vm" modules
aarch64-linux-gnu-gcc -O2 -Wall -Wextra -Werror -static -s \
    -I"$work/vm/include/uapi" vm/check_fd.c -o "$work/check-fd"
```

r206 现场使用 modules_prepare，无完整 Module.symvers，确认未开 MODVERSIONS 后用 KBUILD_MODPOST_WARN=1 并逐一对照设备导出符号、vermagic 和传输摘要。不能忽略无法解析的依赖。核对 nura_vm.ko 不含 HVC/SMC，VM ioctl 一律返回 EOPNOTSUPP。

nura_vm 以 EFI 校验代替平台探测，使用参考驱动的 miscdevice 文件操作、GH_CREATE_VM、gh_vm_alloc、匿名文件与 kref 释放路径。补初始化 fn_lock。此版本无传输、IRQ、VMID 或内存借出，只有 NO_STATE 对象，最后关闭时在文件仍持有模块引用的上下文同步释放。**不能把这个释放策略直接用于运行态 VM。** 正式驱动应处理工作队列排空、RM 超时和退出通知。check-fd 验证保留参数被拒、CLOEXEC、dup、最后一次关闭，以及内核对象计数。卸载后核对设备节点消失。
