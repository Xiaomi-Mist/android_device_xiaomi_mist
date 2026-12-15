// SPDX-License-Identifier: Apache-2.0

#include <android-base/file.h>
#include <android-base/logging.h>
#include <android-base/unique_fd.h>

#include <cerrno>
#include <cstdlib>
#include <string>
#include <unistd.h>

int main() {
    constexpr char kParameters[] = "/data/vendor/display/DF_Param.xml";
    constexpr char kBackup[] = "/data/vendor/display/DF_Param_Bak.xml";
    constexpr char kDefaults[] = "/vendor/etc/DF_Param.defaults.xml";

    if (access(kParameters, F_OK) == 0) {
        return 0;
    }
    if (errno != ENOENT) {
        PLOG(ERROR) << "Cannot check DisplayFeature parameters";
        return 1;
    }

    std::string parameters;
    if (!android::base::ReadFileToString(kBackup, &parameters)) {
        if (errno != ENOENT || !android::base::ReadFileToString(kDefaults, &parameters)) {
            PLOG(ERROR) << "Cannot read DisplayFeature backup or defaults";
            return 1;
        }
    }

    char temporary[] = "/data/vendor/display/.DF_Param.XXXXXX";
    android::base::unique_fd fd(mkstemp(temporary));
    if (fd.get() < 0) {
        PLOG(ERROR) << "Cannot create temporary DisplayFeature parameters";
        return 1;
    }

    // Publish the complete XML without replacing a file created concurrently.
    bool installed = android::base::WriteStringToFd(parameters, fd) && fsync(fd) == 0;
    if (installed) {
        installed = link(temporary, kParameters) == 0 || errno == EEXIST;
    }
    if (!installed) {
        PLOG(ERROR) << "Cannot initialize DisplayFeature parameters";
    }
    unlink(temporary);
    return installed ? 0 : 1;
}
