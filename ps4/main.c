// PS4 bootstrap for Project Dodo. It checks the data folder and reports; it does NOT run the game yet (see PORTING.md).
#include <stdio.h>
#include <stdint.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>
#include <orbis/libkernel.h>
#include <orbis/SystemService.h>

#define DATA "/data/ProjectDodo"

static void notify(const char* text) {
    OrbisNotificationRequest r;
    memset(&r, 0, sizeof r);
    r.type = NotificationRequest;
    r.targetId = -1;
    snprintf(r.message, sizeof r.message, "%s", text);
    sceKernelSendNotificationRequest(0, &r, sizeof r, 0);
}

static int exists(const char* p) {
    struct stat st;
    return stat(p, &st) == 0;
}

int main(void) {
    static const char* need[] = {DATA "/exefs/main", DATA "/exefs/sdk", DATA "/exefs/subsdk0", DATA "/romfs"};
    char msg[512] = "";
    sceSystemServiceHideSplashScreen();
    mkdir(DATA, 0777);
    for (unsigned i = 0; i < sizeof need / sizeof *need; i++)
        if (!exists(need[i])) {
            strncat(msg, "\nMissing: ", sizeof msg - strlen(msg) - 1);
            strncat(msg, need[i], sizeof msg - strlen(msg) - 1);
        }
    FILE* f = fopen(DATA "/boot.log", "w");
    if (f) {
        fprintf(f, "Project Dodo PS4 bootstrap%s\n", msg[0] ? msg : "\nAll game files found");
        fclose(f);
    }
    notify(msg[0] ? msg + 1 : "Project Dodo: game files found. The game runtime is not ported yet.");
    for (;;) usleep(1000000);
}
