// SPDX-License-Identifier: GPL-2.0-only
// Use only with nura_vm's restricted object test build.
#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/stat.h>
#include <unistd.h>
#include <linux/gunyah.h>

static void require(int ok, const char *what)
{
	if (!ok) {
		fprintf(stderr, "FAIL %s (errno=%d)\n", what, errno);
		exit(EXIT_FAILURE);
	}
}

static void live(int expected)
{
	FILE *fp = fopen("/sys/module/nura_vm/parameters/live", "r");
	int value;

	require(fp && fscanf(fp, "%d", &value) == 1, "read live count");
	fclose(fp);
	require(value == expected, "live VM count");
	printf("live=%d\n", value);
}

int main(void)
{
	struct stat st;
	char path[64], name[96] = {0};
	int vm, copy, ctl = open("/dev/gunyah", O_RDWR | O_CLOEXEC | O_NOFOLLOW);

	require(ctl >= 0 && !fstat(ctl, &st), "open manager");
	require(S_ISCHR(st.st_mode) && st.st_uid == 0 &&
		(st.st_mode & 0777) == 0600, "root-only character device");
	live(0);
	require(ioctl(ctl, GH_CREATE_VM, 1UL) == -1 && errno == EINVAL,
		"reserved argument rejection");
	live(0);
	vm = ioctl(ctl, GH_CREATE_VM, 0UL);
	require(vm >= 0, "GH_CREATE_VM");
	require(fcntl(vm, F_GETFD) == FD_CLOEXEC, "FD_CLOEXEC");
	snprintf(path, sizeof(path), "/proc/self/fd/%d", vm);
	require(readlink(path, name, sizeof(name)-1) > 0 &&
		!strcmp(name, "anon_inode:gunyah-vm"), "VM anonymous inode");
	printf("VM fd %s CLOEXEC\n", name);
	live(1);
	copy = dup(vm);
	require(copy >= 0 && close(ctl) == 0 && close(vm) == 0, "drop original fds");
	live(1);
	require(!close(copy), "last close");
	live(0);
	puts("PASS");
	return 0;
}
