// wl-idle-watch: prints "idle <ms>" / "resumed <ms>" (epoch ms) using ext-idle-notify-v1.
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <wayland-client.h>
#include "ext-idle-notify-v1.h"

static struct wl_seat *seat;
static struct ext_idle_notifier_v1 *notifier;
static uint32_t notifier_ver;

static long long now_ms(void) { struct timespec t; clock_gettime(CLOCK_REALTIME, &t); return t.tv_sec * 1000LL + t.tv_nsec / 1000000; }
static void on_idled(void *d, struct ext_idle_notification_v1 *n) { printf("idle %lld\n", now_ms()); fflush(stdout); }
static void on_resumed(void *d, struct ext_idle_notification_v1 *n) { printf("resumed %lld\n", now_ms()); fflush(stdout); }
static const struct ext_idle_notification_v1_listener nl = { on_idled, on_resumed };

static void reg_global(void *d, struct wl_registry *r, uint32_t name, const char *iface, uint32_t ver) {
    if (!strcmp(iface, wl_seat_interface.name) && !seat)
        seat = wl_registry_bind(r, name, &wl_seat_interface, 1);
    else if (!strcmp(iface, ext_idle_notifier_v1_interface.name)) {
        notifier_ver = ver < 2 ? ver : 2;
        notifier = wl_registry_bind(r, name, &ext_idle_notifier_v1_interface, notifier_ver);
    }
}
static void reg_remove(void *d, struct wl_registry *r, uint32_t name) {}
static const struct wl_registry_listener rl = { reg_global, reg_remove };

int main(int argc, char **argv) {
    uint32_t timeout = argc > 1 ? (uint32_t)atoi(argv[1]) : 1000;
    struct wl_display *dpy = wl_display_connect(NULL);
    if (!dpy) { fprintf(stderr, "cannot connect to wayland display\n"); return 1; }
    struct wl_registry *reg = wl_display_get_registry(dpy);
    wl_registry_add_listener(reg, &rl, NULL);
    wl_display_roundtrip(dpy);
    if (!seat || !notifier) { fprintf(stderr, "ext_idle_notifier_v1 or wl_seat missing\n"); return 2; }
    struct ext_idle_notification_v1 *n = notifier_ver >= 2
        ? ext_idle_notifier_v1_get_input_idle_notification(notifier, timeout, seat)
        : ext_idle_notifier_v1_get_idle_notification(notifier, timeout, seat);
    ext_idle_notification_v1_add_listener(n, &nl, NULL);
    printf("ready v%u timeout %u %lld\n", notifier_ver, timeout, now_ms()); fflush(stdout);
    while (wl_display_dispatch(dpy) != -1) {}
    return 0;
}
