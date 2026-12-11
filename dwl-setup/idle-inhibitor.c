/* Minimal Wayland idle inhibitor.
 * Holds a zwp_idle_inhibit_v1 inhibitor on a 1x1 transparent surface
 * until killed. Writes its pid to ~/.local/state/idle-inhibitor.pid
 * so the toggle script and dwl-status can tell whether it is running.
 * Build: see install-dwl.sh in this directory.
 */
#define _GNU_SOURCE
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <signal.h>
#include <sys/mman.h>
#include <unistd.h>
#include <wayland-client.h>
#include "idle-inhibit-v1-protocol.h"

static struct wl_compositor *compositor;
static struct wl_shm *shm;
static struct zwp_idle_inhibit_manager_v1 *idle_manager;
static char pidpath[512];

static void
registry_global(void *data, struct wl_registry *registry,
		uint32_t name, const char *interface, uint32_t version)
{
	if (strcmp(interface, wl_compositor_interface.name) == 0)
		compositor = wl_registry_bind(registry, name,
				&wl_compositor_interface,
				version < 4 ? version : 4);
	else if (strcmp(interface, wl_shm_interface.name) == 0)
		shm = wl_registry_bind(registry, name, &wl_shm_interface, 1);
	else if (strcmp(interface, zwp_idle_inhibit_manager_v1_interface.name) == 0)
		idle_manager = wl_registry_bind(registry, name,
				&zwp_idle_inhibit_manager_v1_interface, 1);
}

static void
registry_remove(void *data, struct wl_registry *registry, uint32_t name)
{
}

static const struct wl_registry_listener registry_listener = {
	.global = registry_global,
	.global_remove = registry_remove,
};

static void
handle_term(int sig)
{
	if (pidpath[0])
		unlink(pidpath);
	_exit(0);
}

int
main(void)
{
	struct wl_display *display = wl_display_connect(NULL);
	if (!display) {
		fprintf(stderr, "idle-inhibitor: failed to connect to Wayland\n");
		return 1;
	}

	struct wl_registry *registry = wl_display_get_registry(display);
	wl_registry_add_listener(registry, &registry_listener, NULL);
	wl_display_roundtrip(display);

	if (!compositor || !shm || !idle_manager) {
		fprintf(stderr, "idle-inhibitor: compositor, shm, or idle manager missing\n");
		return 1;
	}

	const char *home = getenv("HOME");
	if (home)
		snprintf(pidpath, sizeof pidpath, "%s/.local/state/idle-inhibitor.pid", home);
	signal(SIGTERM, handle_term);
	signal(SIGINT, handle_term);

	int fd = memfd_create("idle-inhibitor", 0);
	if (fd < 0)
		return 1;
	if (ftruncate(fd, 4) < 0)
		return 1;
	void *data = mmap(NULL, 4, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
	if (data == MAP_FAILED)
		return 1;
	memset(data, 0, 4);

	struct wl_shm_pool *pool = wl_shm_create_pool(shm, fd, 4);
	struct wl_buffer *buffer = wl_shm_pool_create_buffer(pool, 0, 1, 1, 4,
			WL_SHM_FORMAT_ARGB8888);
	wl_shm_pool_destroy(pool);
	close(fd);

	struct wl_surface *surface = wl_compositor_create_surface(compositor);
	wl_surface_attach(surface, buffer, 0, 0);
	wl_surface_damage(surface, 0, 0, 1, 1);
	wl_surface_commit(surface);

	zwp_idle_inhibit_manager_v1_create_inhibitor(idle_manager, surface);

	if (pidpath[0]) {
		FILE *f = fopen(pidpath, "w");
		if (f) {
			fprintf(f, "%ld\n", (long)getpid());
			fclose(f);
		}
	}

	while (wl_display_dispatch(display) != -1) {
	}

	return 0;
}
