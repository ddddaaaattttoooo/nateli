/* the three libsystemd calls Epic's Easy Anti-Cheat service uses, for runit.
 * only loaded by nateli-eac-run through LD_LIBRARY_PATH, never installed system-wide. */
#include <errno.h>
#include <stddef.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/un.h>

#define SD_LISTEN_FDS_START 3

int sd_listen_fds(int unset_environment) {
	const char *p = getenv("LISTEN_PID"), *n = getenv("LISTEN_FDS");
	int r = 0;
	if (p && n && strtol(p, NULL, 10) == (long)getpid()) {
		long v = strtol(n, NULL, 10);
		r = v > 0 && v < 1024 ? (int)v : 0;
	}
	if (unset_environment) { unsetenv("LISTEN_PID"); unsetenv("LISTEN_FDS"); unsetenv("LISTEN_FDNAMES"); }
	return r;
}

int sd_is_socket_unix(int fd, int type, int listening, const char *path, size_t length) {
	struct stat st;
	struct sockaddr_un a;
	socklen_t l = sizeof a;
	int t, acc;
	socklen_t tl = sizeof t, al = sizeof acc;
	if (fd < 0) return -EBADF;
	if (fstat(fd, &st) < 0) return -errno;
	if (!S_ISSOCK(st.st_mode)) return 0;
	if (type != 0) {
		if (getsockopt(fd, SOL_SOCKET, SO_TYPE, &t, &tl) < 0) return -errno;
		if (t != type) return 0;
	}
	if (listening >= 0) {
		if (getsockopt(fd, SOL_SOCKET, SO_ACCEPTCONN, &acc, &al) < 0) return -errno;
		if (!acc != !listening) return 0;
	}
	memset(&a, 0, sizeof a);
	if (getsockname(fd, (struct sockaddr *)&a, &l) < 0) return -errno;
	if (a.sun_family != AF_UNIX) return 0;
	if (path) {
		size_t got = l - offsetof(struct sockaddr_un, sun_path);
		if (length == 0) length = strlen(path);
		if (path[0] != 0) {   /* file socket: compare up to its NUL */
			if (strncmp(a.sun_path, path, sizeof a.sun_path) != 0) return 0;
		} else if (got != length || memcmp(a.sun_path, path, length) != 0) return 0;
	}
	return 1;
}

int sd_notify(int unset_environment, const char *state) {
	(void)state;   /* runit needs no readiness message */
	if (unset_environment) unsetenv("NOTIFY_SOCKET");
	return 0;
}
